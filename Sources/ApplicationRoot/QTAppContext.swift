// Architecture: EventDrivenState
// Layer: Application
import SwiftUI
import os

actor QTMemoryRepository: QTRepository {
    private var qtSnapshot = QTSnapshot()

    func qtLoad() async throws -> QTSnapshot { qtSnapshot }

    func qtCommit(_ qtCandidate: QTSnapshot, qtExpected qtRevision: Int) async throws -> QTSnapshot {
        guard qtSnapshot.qtRevision == qtRevision else { throw QTAppError.qtConflict }
        try QTEditRules.qtValidate(qtCandidate)
        var qtNext = qtCandidate
        qtNext.qtRevision += 1
        qtSnapshot = qtNext
        return qtNext
    }
}

@MainActor
final class QTAppContext: ObservableObject {
    let qtTheme = QTThemeManager()
    let qtSettings = QTAppSettings()
    let qtNavigator = QTNavigator()
    let qtSubscription = QTSubscriptionManager()
    let qtOffline = QTOfflineTranslator()
    let qtSpeechModels = QTSpeechModelManager.shared
    let qtNetwork = QTNetworkMonitor()
    let qtQuota = QTDailyQuota()
    let qtAI = QTAIService()
    let qtTranslation = QTTranslationClient()
    let qtImageTranslation = QTBaiduImageClient()
    let qtGrammar = QTGrammarClient()
    let qtSpeech = QTSpeechSynthesizer.shared
    let qtFeature: any QTFeatureAPI

    @Published private(set) var qtSnapshot = QTSnapshot()
    @Published private(set) var qtIsReady = false
    @Published var qtStartupError: String?
    @Published var qtToast: String?
    @Published var qtWritingDraft: String?

    private let qtLogger = Logger(subsystem: "com.acomia.acomous.aconative", category: "bootstrap")
    private let qtIsUITest: Bool
    private let qtLaunchRoute: String?
    private let qtShouldSeedDemo: Bool

    init() {
        let qtArguments = ProcessInfo.processInfo.arguments
        qtIsUITest = qtArguments.contains("-qt-ui-test")
        qtLaunchRoute = UserDefaults.standard.string(forKey: "qt-route")
        qtShouldSeedDemo = qtArguments.contains("-qt-seed-demo") || UserDefaults.standard.bool(forKey: "qt-seed-demo")
        do {
            let qtURL = try QTAssembly.qtApplicationSupportFile(qtName: "qt-history.json")
            qtFeature = try QTAssembly.qtMakeFeature(qtUrl: qtURL)
        } catch {
            qtFeature = QTAssembly.qtMakeFeature(qtRepository: QTMemoryRepository())
            qtStartupError = "本地存储准备失败，本次将使用临时数据"
        }
    }

    var qtHistory: [QTTranslationRecord] {
        qtSnapshot.qtVisibleRecords
    }

    var qtFavorites: [QTTranslationRecord] {
        qtSnapshot.qtFavorites.sorted { $0.updatedAt > $1.updatedAt }
    }

    func qtRecord(_ qtID: UUID) -> QTTranslationRecord? {
        qtSnapshot.qtRecords.first { $0.id == qtID }
    }

    func qtBootstrap() async {
        guard !qtIsReady else { return }
        do {
            qtSnapshot = try await qtFeature.qtLoad()
            qtIsReady = true
            qtLogger.error("[QT] loaded records=\(self.qtSnapshot.qtRecords.count, privacy: .public) revision=\(self.qtSnapshot.qtRevision, privacy: .public)")
        } catch {
            qtStartupError = QTLocalizedErrors.qtMessage(error)
            qtIsReady = true
            qtLogger.error("[QT] load error: \(String(describing: error), privacy: .public)")
        }
        if qtIsUITest, qtShouldSeedDemo {
            await qtSeedDemoData()
            qtLogger.error("[QT] seeded records=\(self.qtSnapshot.qtRecords.count, privacy: .public) route=\(self.qtLaunchRoute ?? "nil", privacy: .public)")
        }
        if !qtSettings.qtHasCompletedOnboarding, !qtIsUITest {
            qtNavigator.qtShowOnboarding()
        }
        qtApplyLaunchRoute()
        Task { await qtRunVerificationHooksIfNeeded() }
    }

    private func qtRunVerificationHooksIfNeeded() async {
        let qtArguments = ProcessInfo.processInfo.arguments
        if qtArguments.contains("-qt-test-icon") {
            do {
                try await withCheckedThrowingContinuation { (qtContinuation: CheckedContinuation<Void, Error>) in
                    UIApplication.shared.setAlternateIconName("QTIconAmber") { qtError in
                        if let qtError {
                            qtContinuation.resume(throwing: qtError)
                        } else {
                            qtContinuation.resume()
                        }
                    }
                }
                UserDefaults.standard.set(UIApplication.shared.alternateIconName ?? "nil", forKey: "qt.test.icon")
            } catch {
                let qtNSError = error as NSError
                UserDefaults.standard.set("error: \(qtNSError.domain) \(qtNSError.code) \(qtNSError.localizedDescription)", forKey: "qt.test.icon")
            }
        }
        if qtArguments.contains("-qt-test-offline") {
            do {
                try await qtOffline.qtPreparePack(qtFrom: "en", qtTo: "zh")
                let qtValue = try await qtOffline.qtTranslate(qtText: "Hello world", qtFrom: "en", qtTo: "zh")
                UserDefaults.standard.set(qtValue, forKey: "qt.test.offline")
            } catch {
                UserDefaults.standard.set("error: \(String(describing: error))", forKey: "qt.test.offline")
            }
        }
        if qtArguments.contains("-qt-test-sherpa") {
            if let qtDirectory = qtSpeechModels.qtDirectory(for: "en") {
                do {
                    let qtEngine = try QTSherpaEngine(qtModelDirectory: qtDirectory, qtLanguageID: "en")
                    _ = try qtEngine.qtAccept(qtSamples: [Float](repeating: 0, count: 1_600), qtSampleRate: 16_000)
                    _ = qtEngine.qtFinish()
                    UserDefaults.standard.set("loaded", forKey: "qt.test.sherpa")
                } catch {
                    UserDefaults.standard.set("error: \(QTLocalizedErrors.qtMessage(error))", forKey: "qt.test.sherpa")
                }
            } else {
                UserDefaults.standard.set("error: model not installed", forKey: "qt.test.sherpa")
            }
        }
    }

    private func qtApplyLaunchRoute() {
        if qtIsUITest, UserDefaults.standard.bool(forKey: "qt-force-onboarding") {
            qtNavigator.qtShowOnboarding()
        }
        guard let qtLaunchRoute else { return }
        qtLogger.error("[QT] launch route=\(qtLaunchRoute, privacy: .public) history=\(self.qtHistory.count, privacy: .public)")
        switch qtLaunchRoute {
        case "translate": qtNavigator.qtNavigate(.qtTranslate)
        case "camera": qtNavigator.qtNavigate(.qtCamera)
        case "chat": qtNavigator.qtNavigate(.qtChat)
        case "history": qtNavigator.qtNavigate(.qtHistory)
        case "favorites": qtNavigator.qtNavigate(.qtFavorites)
        case "settings": qtNavigator.qtNavigate(.qtSettings)
        case "voice": qtNavigator.qtNavigate(.qtVoice)
        case "conversation": qtNavigator.qtNavigate(.qtConversation)
        case "paywall": qtNavigator.qtShowPaywall()
        case "onboarding": qtNavigator.qtShowOnboarding()
        case "theme": qtNavigator.qtNavigate(.qtThemePicker)
        case "language": qtNavigator.qtNavigate(.qtLanguagePicker(.qtTarget))
        case "model": qtNavigator.qtNavigate(.qtModelPicker)
        case "writing": qtNavigator.qtNavigate(.qtWritingTools)
        case "expanded":
            if let qtRecord = qtHistory.first {
                qtNavigator.qtNavigate(.qtExpandedTranslation(qtRecord.id))
            }
        case "reading":
            if let qtRecord = qtHistory.first {
                qtNavigator.qtNavigate(.qtReadingMode(qtRecord.id))
            }
        case "keyboard": qtNavigator.qtNavigate(.qtKeyboardGuide)
        case "offline": qtNavigator.qtNavigate(.qtOfflinePacks)
        case "icons": qtNavigator.qtNavigate(.qtAppIconPicker)
        case "more": qtNavigator.qtNavigate(.qtMoreSettings)
        case "privacy": qtNavigator.qtNavigate(.qtPrivacySettings)
        case "terms": qtNavigator.qtNavigate(.qtTermsPrivacy)
        case "device": qtNavigator.qtNavigate(.qtDeviceInfo)
        default: break
        }
    }

    func qtApply(_ qtChange: QTChange) async throws {
        let qtNext = try await qtFeature.qtChange(qtChange)
        qtSnapshot = qtNext
    }

    @discardableResult
    func qtRecordTranslation(
        sourceText: String,
        targetText: String,
        sourceLanguage: String,
        targetLanguage: String,
        transliteration: String = "",
        meaning: String = "",
        source: QTBatchSource
    ) async throws -> QTTranslationRecord? {
        let qtNext = try await qtFeature.qtRecordTranslation(
            sourceText: sourceText,
            targetText: targetText,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            transliteration: transliteration,
            meaning: meaning,
            source: source
        )
        qtSnapshot = qtNext
        if !qtSettings.qtHasFirstTranslation {
            qtSettings.qtHasFirstTranslation = true
        }
        return qtSnapshot.qtVisibleRecords.first
    }

    func qtToggleFavorite(_ qtRecord: QTTranslationRecord) async {
        do {
            try await qtApply(.qtSetFavorite(qtRecord.id, !qtRecord.isFavorite))
        } catch {
            qtNavigator.qtShowToast(QTLocalizedErrors.qtMessage(error))
        }
    }

    func qtDelete(_ qtRecord: QTTranslationRecord) async {
        do {
            try await qtApply(.qtDelete(qtRecord.id))
        } catch {
            qtNavigator.qtShowToast(QTLocalizedErrors.qtMessage(error))
        }
    }

    func qtClearHistory() async {
        do {
            try await qtApply(.qtClearHistory)
        } catch {
            qtNavigator.qtShowToast(QTLocalizedErrors.qtMessage(error))
        }
    }

    func qtShowToast(_ qtMessage: String) {
        qtNavigator.qtShowToast(qtMessage)
    }

    func qtShareText(_ qtRecord: QTTranslationRecord) -> String {
        let qtSource = QTLanguage.qtLanguage(for: qtRecord.sourceLanguageCode)?.qtChineseName ?? "自动检测"
        let qtTarget = QTLanguage.qtLanguage(for: qtRecord.targetLanguageCode)?.qtChineseName ?? qtRecord.targetLanguageCode
        return "\(qtRecord.sourceText)\n\n\(qtRecord.targetText)\n\n\(qtSource) → \(qtTarget)\n\n来自便捷翻译"
    }

    func qtSeedDemoData() async {
        guard qtSnapshot.qtRecords.isEmpty else { return }
        let qtSamples: [QTTranslationRecord] = [
            QTTranslationRecord(
                sourceText: "The best way to predict the future is to create it.",
                targetText: "预测未来最好的方式，就是亲手创造它。",
                sourceLanguageCode: "en",
                targetLanguageCode: "zh",
                transliteration: "",
                meaning: "鼓励人们用行动塑造未来，而不是被动等待。",
                isFavorite: true,
                source: .text
            ),
            QTTranslationRecord(
                sourceText: "旅行的意义，不在于抵达，而在于沿途的风景。",
                targetText: "The meaning of travel lies not in arriving, but in the scenery along the way.",
                sourceLanguageCode: "zh",
                targetLanguageCode: "en",
                transliteration: "",
                meaning: "强调过程本身的珍贵。",
                isFavorite: false,
                source: .camera
            ),
            QTTranslationRecord(
                sourceText: "Bonjour, comment allez-vous aujourd'hui ?",
                targetText: "你好，今天过得怎么样？",
                sourceLanguageCode: "fr",
                targetLanguageCode: "zh",
                transliteration: "bohn-ZHOOR, koh-MAHN tah-lay VOO oh-zhoor-DWEE",
                meaning: "一句常见的法语问候，询问对方近况。",
                isFavorite: false,
                source: .voice
            )
        ]
        for qtSample in qtSamples {
            _ = try? await qtFeature.qtChange(.qtSave(qtSample))
        }
        qtSnapshot = (try? await qtFeature.qtLoad()) ?? qtSnapshot
    }
}
