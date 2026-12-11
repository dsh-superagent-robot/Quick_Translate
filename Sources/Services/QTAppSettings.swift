// Architecture: EventDrivenState
// Layer: Application
import Foundation
import NaturalLanguage

@MainActor
final class QTAppSettings: ObservableObject {
    @Published var qtSourceLanguageID: String { didSet { qtPersist(qtSourceLanguageID, "qt.sourceLanguage") } }
    @Published var qtTargetLanguageID: String { didSet { qtPersist(qtTargetLanguageID, "qt.targetLanguage") } }
    @Published var qtSelectedModelID: String { didSet { qtPersist(qtSelectedModelID, "translationModel") } }
    @Published var qtIsAIContextualizationEnabled: Bool { didSet { qtPersist(qtIsAIContextualizationEnabled, "isAiContextualizationEnabled") } }
    @Published var qtIsAITransliterationEnabled: Bool {
        didSet {
            qtPersist(qtIsAITransliterationEnabled, "isAiTransliterationEnabled")
            if qtIsAITransliterationEnabled, !qtIsTransliterationEnabled {
                qtIsTransliterationEnabled = true
            }
        }
    }
    @Published var qtIsAIVoicesEnabled: Bool { didSet { qtPersist(qtIsAIVoicesEnabled, "isAiVoicesEnabled") } }
    @Published var qtIsTransliterationEnabled: Bool {
        didSet {
            qtPersist(qtIsTransliterationEnabled, "transliteration")
            if !qtIsTransliterationEnabled, qtIsAITransliterationEnabled {
                qtIsAITransliterationEnabled = false
            }
        }
    }
    @Published var qtSoundEffectsEnabled: Bool { didSet { qtPersist(qtSoundEffectsEnabled, "soundEffects") } }
    @Published var qtIsOnDeviceTranslationEnabled: Bool { didSet { qtPersist(qtIsOnDeviceTranslationEnabled, "isOnDeviceTranslationEnabled") } }
    @Published var qtShowsRecents: Bool { didSet { qtPersist(qtShowsRecents, "isShowRecentsEnabled") } }
    @Published var qtShouldShowSuggestions: Bool { didSet { qtPersist(qtShouldShowSuggestions, "shouldShowSuggestions") } }
    @Published var qtConversationMode: String { didSet { qtPersist(qtConversationMode, "AirVoiceTrasnlation.voiceSelectedMode") } }
    @Published var qtFeedbackAppeared: Bool { didSet { qtPersist(qtFeedbackAppeared, "AirVoiceTrasnlation.feedbackAppeared") } }
    @Published var qtVoiceSpeed: Double { didSet { qtPersist(qtVoiceSpeed, "qt.voice.speed") } }
    @Published var qtHasCompletedOnboarding: Bool { didSet { qtPersist(qtHasCompletedOnboarding, "qt.onboarding.completed") } }
    @Published var qtHasFirstTranslation: Bool { didSet { qtPersist(qtHasFirstTranslation, "qt.hasFirstTranslation") } }
    @Published var qtContextCategoryIDs: [String] { didSet { qtPersist(qtContextCategoryIDs, "qt.context.categories") } }
    @Published var qtNotificationsEnabled: Bool { didSet { qtPersist(qtNotificationsEnabled, "qt.notifications.enabled") } }
    @Published var qtPersonalizedAdsEnabled: Bool { didSet { qtPersist(qtPersonalizedAdsEnabled, "qt.ads.personalized") } }
    @Published var qtShareAnalyticsEnabled: Bool { didSet { qtPersist(qtShareAnalyticsEnabled, "qt.privacy.analytics") } }
    @Published var qtSharePerformanceEnabled: Bool { didSet { qtPersist(qtSharePerformanceEnabled, "qt.privacy.performance") } }

    init() {
        let qtDefaults = UserDefaults.standard
        let qtDeviceLanguage = Locale.current.language.languageCode?.identifier ?? "zh"
        qtSourceLanguageID = qtDefaults.string(forKey: "qt.sourceLanguage") ?? (qtDeviceLanguage.hasPrefix("zh") ? "zh" : "auto")
        qtTargetLanguageID = qtDefaults.string(forKey: "qt.targetLanguage") ?? (qtDeviceLanguage.hasPrefix("zh") ? "en" : "zh")
        qtSelectedModelID = qtDefaults.string(forKey: "translationModel") ?? QTAppConfig.qtDefaultModel
        qtIsAIContextualizationEnabled = qtDefaults.object(forKey: "isAiContextualizationEnabled") as? Bool ?? true
        qtIsAITransliterationEnabled = qtDefaults.object(forKey: "isAiTransliterationEnabled") as? Bool ?? true
        qtIsAIVoicesEnabled = qtDefaults.object(forKey: "isAiVoicesEnabled") as? Bool ?? true
        qtIsTransliterationEnabled = qtDefaults.object(forKey: "transliteration") as? Bool ?? false
        qtSoundEffectsEnabled = qtDefaults.object(forKey: "soundEffects") as? Bool ?? true
        qtIsOnDeviceTranslationEnabled = qtDefaults.object(forKey: "isOnDeviceTranslationEnabled") as? Bool ?? true
        qtShowsRecents = qtDefaults.object(forKey: "isShowRecentsEnabled") as? Bool ?? true
        qtShouldShowSuggestions = qtDefaults.object(forKey: "shouldShowSuggestions") as? Bool ?? true
        qtConversationMode = qtDefaults.string(forKey: "AirVoiceTrasnlation.voiceSelectedMode") ?? "handsfree"
        qtFeedbackAppeared = qtDefaults.object(forKey: "AirVoiceTrasnlation.feedbackAppeared") as? Bool ?? false
        qtVoiceSpeed = qtDefaults.object(forKey: "qt.voice.speed") as? Double ?? 0.5
        qtHasCompletedOnboarding = qtDefaults.bool(forKey: "qt.onboarding.completed")
        qtHasFirstTranslation = qtDefaults.bool(forKey: "qt.hasFirstTranslation")
        qtContextCategoryIDs = qtDefaults.stringArray(forKey: "qt.context.categories")
            ?? ["dictionary", "synonyms", "examples"]
        qtNotificationsEnabled = qtDefaults.object(forKey: "qt.notifications.enabled") as? Bool ?? false
        qtPersonalizedAdsEnabled = qtDefaults.object(forKey: "qt.ads.personalized") as? Bool ?? false
        qtShareAnalyticsEnabled = qtDefaults.object(forKey: "qt.privacy.analytics") as? Bool ?? false
        qtSharePerformanceEnabled = qtDefaults.object(forKey: "qt.privacy.performance") as? Bool ?? false
    }

    var qtSourceLanguage: QTLanguage {
        QTLanguage.qtFallbackSource(qtSourceLanguageID)
    }

    var qtTargetLanguage: QTLanguage {
        QTLanguage.qtFallbackTarget(qtTargetLanguageID)
    }

    var qtSelectedModel: QTTranslationModel {
        QTTranslationModel.qtModel(for: qtSelectedModelID)
    }

    func qtSwapLanguages() {
        guard !qtSourceLanguage.qtIsAuto else { return }
        let qtSource = qtSourceLanguageID
        let qtTarget = qtTargetLanguageID
        qtSourceLanguageID = qtTarget
        qtTargetLanguageID = qtSource
    }

    func qtSetSource(_ qtLanguage: QTLanguage) {
        qtSourceLanguageID = qtLanguage.qtId
    }

    func qtSetTarget(_ qtLanguage: QTLanguage) {
        guard !qtLanguage.qtIsAuto else { return }
        qtTargetLanguageID = qtLanguage.qtId
    }

    private func qtPersist(_ qtValue: Any, _ qtKey: String) {
        UserDefaults.standard.set(qtValue, forKey: qtKey)
    }
}

@MainActor
final class QTDailyQuota: ObservableObject {
    private let qtDefaults = UserDefaults.standard

    enum Feature: String {
        case qtChat = "chat"
        case qtWriting = "writing"
        case qtAIContext = "context"
        case qtVoice = "voice"
    }

    func qtRemaining(_ qtFeature: Feature, qtLimit: Int) -> Int {
        max(0, qtLimit - qtUsed(qtFeature))
    }

    func qtConsume(_ qtFeature: Feature, qtLimit: Int) -> Bool {
        let qtUsed = qtUsed(qtFeature)
        guard qtUsed < qtLimit else { return false }
        qtDefaults.set(qtUsed + 1, forKey: qtKey(qtFeature))
        return true
    }

    private func qtUsed(_ qtFeature: Feature) -> Int {
        qtDefaults.integer(forKey: qtKey(qtFeature))
    }

    private func qtKey(_ qtFeature: Feature) -> String {
        let qtDay = ISO8601DateFormatter.qtDayString(Date())
        return "qt.quota.\(qtDay).\(qtFeature.rawValue)"
    }
}

extension ISO8601DateFormatter {
    static func qtDayString(_ qtDate: Date) -> String {
        let qtFormatter = DateFormatter()
        qtFormatter.calendar = Calendar(identifier: .gregorian)
        qtFormatter.locale = Locale(identifier: "en_US_POSIX")
        qtFormatter.dateFormat = "yyyyMMdd"
        return qtFormatter.string(from: qtDate)
    }
}


extension QTLanguage {
    static func qtDetectWithConfidence(_ qtText: String) -> QTLanguage? {
        let qtTrimmed = qtText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtTrimmed.isEmpty else { return nil }
        let qtRecognizer = NLLanguageRecognizer()
        qtRecognizer.processString(qtTrimmed)
        let qtHypotheses = qtRecognizer.languageHypotheses(withMaximum: 3)
        guard let qtBest = qtHypotheses.max(by: { $0.value < $1.value }) else { return nil }
        let qtSecond = qtHypotheses.filter { $0.key != qtBest.key }.map(\.value).max() ?? 0
        guard qtBest.value >= 0.5, qtBest.value - qtSecond >= 0.2 else { return nil }
        let qtCode = qtBest.key.rawValue
        let qtBase = String(qtCode.split(separator: "-").first ?? Substring(qtCode))
        return qtLanguage(for: qtBase) ?? qtLanguage(for: qtCode)
    }
}
