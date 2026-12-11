// Architecture: EventDrivenState
// Layer: Infrastructure
import Foundation

struct QTAIProviderConfig: Sendable {
    let qtProvider: String
    let qtAPIKey: String
    let qtModel: String
}

struct QTAIChatMessage: Codable, Equatable, Sendable {
    let role: String
    let content: String
}

enum QTAIStreamEvent: Sendable {
    case qtReasoning(String)
    case qtContent(String)
    case qtFinished(String?)
}

actor QTAIConfigStore {
    private let qtSession: URLSession
    private var qtCached: QTAIProviderConfig?
    private var qtCacheDate = Date.distantPast

    init(qtSession: URLSession) {
        self.qtSession = qtSession
    }

    func qtConfig(qtForce: Bool = false) async throws -> QTAIProviderConfig {
        if !qtForce, let qtCached, Date().timeIntervalSince(qtCacheDate) < 300 {
            return qtCached
        }
        let qtGuid = QTKeychain.qtDeviceIdentifier()
        let qtTs = Int(Date().timeIntervalSince1970)
        let qtSign = QTCrypto.qtMD5(qtGuid + "\(qtTs)")
        var qtComponents = URLComponents()
        qtComponents.scheme = "http"
        qtComponents.host = QTAppConfig.qtApiHost
        qtComponents.port = QTAppConfig.qtApiPort
        qtComponents.path = "/common/security/third-party/config/deepseek"
        guard let qtURL = qtComponents.url else { throw QTNetworkError.qtBadURL }
        var qtRequest = URLRequest(url: qtURL)
        qtRequest.httpMethod = "POST"
        qtRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        qtRequest.httpBody = try JSONSerialization.data(
            withJSONObject: ["guid": qtGuid, "ts": "\(qtTs)", "sign": qtSign]
        )
        qtRequest.timeoutInterval = 20
        let (qtData, qtResponse) = try await qtSession.data(for: qtRequest)
        guard let qtHTTP = qtResponse as? HTTPURLResponse,
              (200..<300).contains(qtHTTP.statusCode) else {
            throw QTNetworkError.qtBadStatus((qtResponse as? HTTPURLResponse)?.statusCode ?? -1)
        }
        let qtPlain = try QTCrypto.qtDecryptGatewayPayload(qtData)
        guard let qtJSON = try JSONSerialization.jsonObject(with: qtPlain) as? [String: Any],
              let qtCode = qtJSON["code"] as? Int else {
            throw QTNetworkError.qtDecryptFailed
        }
        guard qtCode == 0,
              let qtPayload = qtJSON["data"] as? [String: Any],
              let qtProvider = qtPayload["thirty_party_provider"] as? String,
              let qtKey = qtPayload["thirty_party_api_key"] as? String,
              let qtModel = qtPayload["thirty_party_default_model"] as? String,
              !qtProvider.isEmpty, !qtKey.isEmpty, !qtModel.isEmpty else {
            let qtMessage = (qtJSON["msg"] as? String) ?? "AI 服务配置获取失败"
            throw QTNetworkError.qtServer(qtMessage)
        }
        let qtConfig = QTAIProviderConfig(qtProvider: qtProvider, qtAPIKey: qtKey, qtModel: qtModel)
        qtCached = qtConfig
        qtCacheDate = Date()
        return qtConfig
    }
}

struct QTAIClient: Sendable {
    let qtSession: URLSession
    let qtConfigStore: QTAIConfigStore

    init(qtSession: URLSession? = nil) {
        let qtConfiguration = URLSessionConfiguration.ephemeral
        qtConfiguration.timeoutIntervalForRequest = 60
        qtConfiguration.timeoutIntervalForResource = 120
        let qtResolved = qtSession ?? URLSession(configuration: qtConfiguration)
        self.qtSession = qtResolved
        self.qtConfigStore = QTAIConfigStore(qtSession: qtResolved)
    }

    func qtStream(
        qtMessages: [QTAIChatMessage],
        qtDeepThinking: Bool = false,
        qtTemperature: Double = 0.7,
        qtMaxTokens: Int = 1600
    ) async throws -> AsyncThrowingStream<QTAIStreamEvent, Error> {
        let qtConfig = try await qtConfigStore.qtConfig()
        guard let qtURL = URL(string: qtConfig.qtProvider) else {
            throw QTNetworkError.qtBadURL
        }
        var qtRequest = URLRequest(url: qtURL)
        qtRequest.httpMethod = "POST"
        qtRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        qtRequest.setValue("Bearer \(qtConfig.qtAPIKey)", forHTTPHeaderField: "Authorization")
        let qtBody: [String: Any] = [
            "model": qtConfig.qtModel,
            "stream": true,
            "temperature": qtTemperature,
            "max_tokens": qtMaxTokens,
            "messages": qtMessages.map { ["role": $0.role, "content": $0.content] }
        ]
        qtRequest.httpBody = try JSONSerialization.data(withJSONObject: qtBody)
        qtRequest.timeoutInterval = 90
        let qtFinalRequest = qtRequest

        return AsyncThrowingStream { qtContinuation in
            let qtTask = Task {
                do {
                    let (qtBytes, qtResponse) = try await qtSession.bytes(for: qtFinalRequest)
                    guard let qtHTTP = qtResponse as? HTTPURLResponse else {
                        throw QTNetworkError.qtEmptyResponse
                    }
                    guard (200..<300).contains(qtHTTP.statusCode) else {
                        throw QTNetworkError.qtServer("AI 服务请求失败（\(qtHTTP.statusCode)）")
                    }
                    var qtDataLines: [String] = []
                    var qtReceivedDone = false
                    for try await qtLine in qtBytes.lines {
                        try Task.checkCancellation()
                        if qtLine.isEmpty {
                            if qtDataLines.isEmpty { continue }
                            try qtHandle(
                                qtData: qtDataLines.joined(separator: "\n"),
                                qtContinuation: qtContinuation,
                                qtDone: &qtReceivedDone
                            )
                            qtDataLines.removeAll(keepingCapacity: true)
                            if qtReceivedDone { break }
                            continue
                        }
                        if qtLine.hasPrefix(":") { continue }
                        if qtLine.hasPrefix("data:") {
                            qtDataLines.append(String(qtLine.dropFirst(5)).trimmingCharacters(in: .whitespaces))
                        }
                    }
                    if !qtDataLines.isEmpty, !qtReceivedDone {
                        try qtHandle(
                            qtData: qtDataLines.joined(separator: "\n"),
                            qtContinuation: qtContinuation,
                            qtDone: &qtReceivedDone
                        )
                    }
                    qtContinuation.finish()
                } catch is CancellationError {
                    qtContinuation.finish()
                } catch {
                    qtContinuation.finish(throwing: error)
                }
            }
            qtContinuation.onTermination = { _ in
                qtTask.cancel()
            }
        }
    }

    private func qtHandle(
        qtData: String,
        qtContinuation: AsyncThrowingStream<QTAIStreamEvent, Error>.Continuation,
        qtDone: inout Bool
    ) throws {
        if qtData == "[DONE]" {
            qtDone = true
            return
        }
        guard let qtJSONData = qtData.data(using: .utf8),
              let qtObject = try JSONSerialization.jsonObject(with: qtJSONData) as? [String: Any],
              let qtChoices = qtObject["choices"] as? [[String: Any]] else {
            return
        }
        for qtChoice in qtChoices {
            if let qtDelta = qtChoice["delta"] as? [String: Any] {
                if let qtReasoning = qtDelta["reasoning_content"] as? String, !qtReasoning.isEmpty {
                    qtContinuation.yield(.qtReasoning(qtReasoning))
                }
                if let qtContent = qtDelta["content"] as? String, !qtContent.isEmpty {
                    qtContinuation.yield(.qtContent(qtContent))
                }
            }
            if let qtFinish = qtChoice["finish_reason"] as? String, !qtFinish.isEmpty {
                qtContinuation.yield(.qtFinished(qtFinish))
            }
        }
    }

    func qtComplete(
        qtSystem: String,
        qtUser: String,
        qtMaxTokens: Int = 1200,
        qtTemperature: Double = 0.7
    ) async throws -> String {
        let qtStream = try await qtStream(
            qtMessages: [
                QTAIChatMessage(role: "system", content: qtSystem),
                QTAIChatMessage(role: "user", content: qtUser)
            ],
            qtTemperature: qtTemperature,
            qtMaxTokens: qtMaxTokens
        )
        var qtText = ""
        for try await qtEvent in qtStream {
            if case .qtContent(let qtDelta) = qtEvent {
                qtText += qtDelta
            }
        }
        let qtTrimmed = qtText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtTrimmed.isEmpty else { throw QTNetworkError.qtEmptyResponse }
        return qtTrimmed
    }

    func qtChat(
        qtMessages: [QTAIChatMessage],
        qtDeepThinking: Bool
    ) async throws -> AsyncThrowingStream<QTAIStreamEvent, Error> {
        var qtTotal = qtMessages
        if qtDeepThinking {
            qtTotal.insert(
                QTAIChatMessage(
                    role: "system",
                    content: "你是一个严谨的语言助手。请先分析问题，再给出准确、简洁、可执行的回答。全部使用简体中文。"
                ),
                at: 0
            )
        }
        return try await qtStream(qtMessages: qtTotal, qtDeepThinking: qtDeepThinking, qtMaxTokens: 2000)
    }
}
