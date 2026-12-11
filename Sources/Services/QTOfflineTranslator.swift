// Architecture: EventDrivenState
// Layer: Application
import SwiftUI
import Translation

enum QTOfflinePackStatus: Equatable, Sendable {
    case qtDownloaded
    case qtDownloading
    case qtNotDownloaded
    case qtUnsupported

    var qtTitle: String {
        switch self {
        case .qtDownloaded: "已下载"
        case .qtDownloading: "下载中"
        case .qtNotDownloaded: "下载"
        case .qtUnsupported: "不支持离线"
        }
    }
}

actor QTOfflineRequestStore {
    enum Pending: Sendable {
        case qtTranslate(String, CheckedContinuation<String, Error>)
        case qtPrepare(String, CheckedContinuation<Void, Error>)
    }

    private var qtPending: Pending?

    func qtEnqueue(_ qtPending: Pending) -> Bool {
        guard self.qtPending == nil else { return false }
        self.qtPending = qtPending
        return true
    }

    func qtTake() -> Pending? {
        let qtValue = qtPending
        qtPending = nil
        return qtValue
    }
}

@MainActor
final class QTOfflineTranslator: ObservableObject {
    @Published var qtConfiguration: Any?
    @Published private(set) var qtStatus: [String: QTOfflinePackStatus] = [:]
    @Published private(set) var qtIsTranslating = false

    private let qtRequests = QTOfflineRequestStore()

    var qtIsSupported: Bool {
        if #available(iOS 18.0, *) { return true }
        return false
    }

    func qtTranslate(qtText: String, qtFrom: String, qtTo: String) async throws -> String {
        guard #available(iOS 18.0, *) else { throw QTAppError.qtUnsupported }
        guard qtFrom != "auto" else { throw QTAppError.qtLanguageNotAvailable }
        guard qtFrom != qtTo else { throw QTAppError.qtLanguageNotAvailable }
        qtIsTranslating = true
        defer { qtIsTranslating = false }
        return try await withCheckedThrowingContinuation { (qtContinuation: CheckedContinuation<String, Error>) in
            Task {
                let qtAccepted = await qtRequests.qtEnqueue(.qtTranslate(qtText, qtContinuation))
                if !qtAccepted {
                    qtContinuation.resume(throwing: QTAppError.qtBusy)
                    return
                }
                await MainActor.run {
                    self.qtConfiguration = TranslationSession.Configuration(
                        source: Locale.Language(identifier: qtFrom),
                        target: Locale.Language(identifier: qtTo)
                    )
                }
            }
        }
    }

    func qtPreparePack(qtFrom: String, qtTo: String) async throws {
        guard #available(iOS 18.0, *) else { throw QTAppError.qtUnsupported }
        guard qtFrom != "auto", qtFrom != qtTo else { throw QTAppError.qtUnsupported }
        let qtKey = "\(qtFrom)->\(qtTo)"
        qtStatus[qtKey] = .qtDownloading
        do {
            try await withCheckedThrowingContinuation { (qtContinuation: CheckedContinuation<Void, Error>) in
                Task {
                    let qtAccepted = await qtRequests.qtEnqueue(.qtPrepare(qtKey, qtContinuation))
                    if !qtAccepted {
                        qtContinuation.resume(throwing: QTAppError.qtBusy)
                        return
                    }
                    await MainActor.run {
                        self.qtConfiguration = TranslationSession.Configuration(
                            source: Locale.Language(identifier: qtFrom),
                            target: Locale.Language(identifier: qtTo)
                        )
                    }
                }
            }
            qtStatus[qtKey] = .qtDownloaded
        } catch {
            qtStatus[qtKey] = .qtNotDownloaded
            throw error
        }
    }

    func qtTakePending() async -> QTOfflineRequestStore.Pending? {
        await qtRequests.qtTake()
    }

    func qtClearConfiguration() {
        qtConfiguration = nil
    }

    func qtMarkPackPrepared(_ qtKey: String) {
        qtStatus[qtKey] = .qtDownloaded
    }

    func qtMarkPackFailed(_ qtKey: String) {
        qtStatus[qtKey] = .qtNotDownloaded
    }

    func qtRefreshStatus(qtFrom: String, qtTo: String) async {
        guard #available(iOS 18.0, *) else { return }
        guard qtFrom != "auto", qtFrom != qtTo else { return }
        let qtKey = "\(qtFrom)->\(qtTo)"
        let qtAvailability = LanguageAvailability()
        let qtValue = await qtAvailability.status(
            from: Locale.Language(identifier: qtFrom),
            to: Locale.Language(identifier: qtTo)
        )
        switch qtValue {
        case .installed: qtStatus[qtKey] = .qtDownloaded
        case .supported: qtStatus[qtKey] = .qtNotDownloaded
        case .unsupported: qtStatus[qtKey] = .qtUnsupported
        @unknown default: qtStatus[qtKey] = .qtUnsupported
        }
    }
}

struct QTOfflineTaskHost: View {
    @EnvironmentObject private var qtOffline: QTOfflineTranslator

    var body: some View {
        Group {
            if #available(iOS 18.0, *) {
                Color.clear
                    .frame(width: 0, height: 0)
                    .translationTask(qtOffline.qtConfiguration as? TranslationSession.Configuration) { qtSession in
                        nonisolated(unsafe) let qtSessionRef = qtSession
                        if let qtPending = await qtOffline.qtTakePending() {
                            switch qtPending {
                            case .qtTranslate(let qtText, let qtContinuation):
                                do {
                                    try await qtSessionRef.prepareTranslation()
                                    let qtResponse = try await qtSessionRef.translate(qtText)
                                    qtContinuation.resume(returning: qtResponse.targetText)
                                } catch {
                                    qtContinuation.resume(throwing: error)
                                }
                            case .qtPrepare(let qtKey, let qtContinuation):
                                do {
                                    try await qtSessionRef.prepareTranslation()
                                    qtContinuation.resume()
                                    await qtOffline.qtMarkPackPrepared(qtKey)
                                } catch {
                                    qtContinuation.resume(throwing: error)
                                    await qtOffline.qtMarkPackFailed(qtKey)
                                }
                            }
                        }
                        await qtOffline.qtClearConfiguration()
                    }
            } else {
                EmptyView()
            }
        }
    }
}
