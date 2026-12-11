// Architecture: EventDrivenState
// Layer: Infrastructure
import Foundation
import UIKit

enum QTAppConfig {
    static let qtApiHost: String = {
        if let qtValue = UserDefaults.standard.string(forKey: "qt.api.host"), !qtValue.isEmpty {
            return qtValue
        }
        return "47.236.167.211"
    }()

    static let qtApiPort = 8089
    static let qtGrammarPort = 8110
    static let qtTranslationSignKey: String = {
        if let qtValue = UserDefaults.standard.string(forKey: "qt.translation.signKey"), !qtValue.isEmpty {
            return qtValue
        }
        return "O6CaXkLB"
    }()

    static let qtPrivacyURL = "https://wyygrace.xyz/bianjiefanyi/privacy.html"
    static let qtSupportEmail = "wangyingying_dev@163.com"
    static let qtAppID = "6758509444"
    static let qtShareURL = "https://apps.apple.com/app/id6758509444"

    static let qtProductWeekly = "com.acomia.acomous.aconative.week.pack"
    static let qtProductYearly = "com.acomia.acomous.aconative.year.pack"
    static let qtFallbackWeeklyPrice = "4.99 美元/周"
    static let qtFallbackYearlyPrice = "39.99 美元/年"

    static let qtDeepLinkScheme = "quicktranslate"

    static var qtBundleID: String {
        Bundle.main.bundleIdentifier ?? "com.acomia.acomous.aconative"
    }

    static var qtVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0"
    }

    static var qtSystemVersion: String {
        let qtVersion = ProcessInfo.processInfo.operatingSystemVersion
        return "iOS \(qtVersion.majorVersion).\(qtVersion.minorVersion)"
    }

    static let qtDailyChatLimit = 5
    static let qtDailyWritingLimit = 5
    static let qtDailyAIRewriteLimit = 3

    enum RemoteKey: String {
        case displayAITranslations = "display_ai_translations"
        case displayRegenerate = "display_regenerate"
        case displayContextualInfo = "display_contextual_info"
        case aiTransliteration = "ai_transliteration"
        case displayAIVoices = "display_ai_voices"
        case textTranslationMaxLength = "text_translation_max_length"
        case timeoutTranslations = "timeout_duration_for_translations"
        case timeoutContextualInfo = "timeout_duration_for_contextual_info"
        case aiSuggestionsCount = "ai_suggestions_count"
        case aiSuggestionsEnabled = "ai_suggestions_enabled"
        case aiSuggestionsLanguage = "ai_suggestions_language"
        case translationDefaultModel = "text_translation_default_model_title"
        case contextualInfoCategories = "contextual_info_categories"
    }

    static func qtRemoteBool(_ qtKey: RemoteKey, qtDefault: Bool) -> Bool {
        let qtStoreKey = "qt.remote.\(qtKey.rawValue)"
        guard UserDefaults.standard.object(forKey: qtStoreKey) != nil else { return qtDefault }
        return UserDefaults.standard.bool(forKey: qtStoreKey)
    }

    static func qtRemoteInt(_ qtKey: RemoteKey, qtDefault: Int) -> Int {
        let qtStoreKey = "qt.remote.\(qtKey.rawValue)"
        guard UserDefaults.standard.object(forKey: qtStoreKey) != nil else { return qtDefault }
        return UserDefaults.standard.integer(forKey: qtStoreKey)
    }

    static func qtRemoteString(_ qtKey: RemoteKey, qtDefault: String) -> String {
        let qtStoreKey = "qt.remote.\(qtKey.rawValue)"
        return UserDefaults.standard.string(forKey: qtStoreKey) ?? qtDefault
    }

    static let qtDefaultModel = "gpt4omini"
    static let qtTranslationTimeout: TimeInterval = 30
    static let qtContextTimeout: TimeInterval = 15
    static let qtMaxSourceLength = 5000
    static let qtSplitThreshold = 1501
}
