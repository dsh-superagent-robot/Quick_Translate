// Architecture: EventDrivenState
// Layer: Infrastructure
import Foundation

struct QTGrammarClient: Sendable {
    let qtSession: URLSession

    init(qtSession: URLSession? = nil) {
        let qtConfiguration = URLSessionConfiguration.ephemeral
        qtConfiguration.timeoutIntervalForRequest = 20
        self.qtSession = qtSession ?? URLSession(configuration: qtConfiguration)
    }

    func qtCorrect(_ qtText: String) async throws -> String {
        let qtQuestionID = try await qtSubmit(qtText)
        var qtAttempts = 0
        while qtAttempts < 30 {
            try Task.checkCancellation()
            let qtResult = try await qtAnswer(qtQuestionID)
            if qtResult.qtStatus == 1, !qtResult.qtAnswer.isEmpty {
                return qtResult.qtAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if qtResult.qtStatus == 2 {
                throw QTNetworkError.qtServer("语法纠错服务处理失败")
            }
            qtAttempts += 1
            try await Task.sleep(nanoseconds: 1_500_000_000)
        }
        throw QTNetworkError.qtServer("语法纠错超时，请重试")
    }

    private func qtSubmit(_ qtText: String) async throws -> Int {
        var qtComponents = URLComponents()
        qtComponents.scheme = "http"
        qtComponents.host = QTAppConfig.qtApiHost
        qtComponents.port = QTAppConfig.qtGrammarPort
        qtComponents.path = "/ai/question"
        guard let qtURL = qtComponents.url else { throw QTNetworkError.qtBadURL }
        let qtBoundary = "Boundary-\(UUID().uuidString)"
        var qtRequest = URLRequest(url: qtURL)
        qtRequest.httpMethod = "POST"
        qtRequest.setValue("multipart/form-data; boundary=\(qtBoundary)", forHTTPHeaderField: "Content-Type")
        var qtBody = Data()
        let qtParameters: [String: String] = [
            "guid": QTKeychain.qtDeviceIdentifier(),
            "bid": QTAppConfig.qtBundleID,
            "msg": """
            你是一个语法纠错助手。请将用户输入的句子纠正为语法正确、自然流畅的表达。
            输出要求：
            1) 只输出纠正后的句子；
            2) 不要解释，不要添加前后缀；
            3) 保持原意，不要扩写内容。
            待纠错句子：\(qtText)
            """,
            "model": "doubao",
            "locale": "zh-Hans",
            "is_stream": "0"
        ]
        for (qtKey, qtValue) in qtParameters {
            qtBody.append(Data("--\(qtBoundary)\r\n".utf8))
            qtBody.append(Data("Content-Disposition: form-data; name=\"\(qtKey)\"\r\n\r\n".utf8))
            qtBody.append(Data("\(qtValue)\r\n".utf8))
        }
        qtBody.append(Data("--\(qtBoundary)--\r\n".utf8))
        qtRequest.httpBody = qtBody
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
        guard qtCode == 0, let qtID = qtJSON["data"] as? Int else {
            throw QTNetworkError.qtServer((qtJSON["msg"] as? String) ?? "语法纠错提交失败")
        }
        return qtID
    }

    private func qtAnswer(_ qtID: Int) async throws -> (qtAnswer: String, qtStatus: Int) {
        var qtComponents = URLComponents()
        qtComponents.scheme = "http"
        qtComponents.host = QTAppConfig.qtApiHost
        qtComponents.port = QTAppConfig.qtGrammarPort
        qtComponents.path = "/ai/answer"
        guard let qtURL = qtComponents.url else { throw QTNetworkError.qtBadURL }
        var qtRequest = URLRequest(url: qtURL)
        qtRequest.httpMethod = "POST"
        qtRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        qtRequest.httpBody = try JSONSerialization.data(withJSONObject: ["id": qtID])
        let (qtData, qtResponse) = try await qtSession.data(for: qtRequest)
        guard let qtHTTP = qtResponse as? HTTPURLResponse,
              (200..<300).contains(qtHTTP.statusCode) else {
            throw QTNetworkError.qtBadStatus((qtResponse as? HTTPURLResponse)?.statusCode ?? -1)
        }
        let qtPlain = try QTCrypto.qtDecryptGatewayPayload(qtData)
        guard let qtJSON = try JSONSerialization.jsonObject(with: qtPlain) as? [String: Any],
              let qtCode = qtJSON["code"] as? Int, qtCode == 0,
              let qtPayload = qtJSON["data"] as? [String: Any],
              let qtAnswer = qtPayload["answer"] as? String,
              let qtStatus = qtPayload["status"] as? Int else {
            throw QTNetworkError.qtDecryptFailed
        }
        return (qtAnswer, qtStatus)
    }
}
