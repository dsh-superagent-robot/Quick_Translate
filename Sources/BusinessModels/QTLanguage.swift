// Architecture: EventDrivenState
// Layer: Domain
import Foundation
import UIKit
import NaturalLanguage

struct QTLanguage: Identifiable, Hashable, Sendable {
    let qtId: String
    let qtApiCode: String
    let qtChineseName: String
    let qtEnglishName: String
    let qtFlag: String
    let qtAppleLocale: String
    let qtIsLatinScript: Bool

    var id: String { qtId }

    var qtIsAuto: Bool { qtId == "auto" }

    var qtSpeakCode: String {
        qtIsAuto ? "en-US" : qtAppleLocale
    }

    static let qtAuto = QTLanguage(
        qtId: "auto",
        qtApiCode: "auto",
        qtChineseName: "自动检测",
        qtEnglishName: "Auto Detect",
        qtFlag: "🌐",
        qtAppleLocale: "en-US",
        qtIsLatinScript: false
    )

    static let qtAll: [QTLanguage] = [
        qtAuto,
        .init(qtId: "zh", qtApiCode: "zh", qtChineseName: "中文（简体）", qtEnglishName: "Chinese (Simplified)", qtFlag: "🇨🇳", qtAppleLocale: "zh-CN", qtIsLatinScript: false),
        .init(qtId: "zh-Hant", qtApiCode: "zh-Hant-tw", qtChineseName: "中文（繁体）", qtEnglishName: "Chinese (Traditional)", qtFlag: "🇭🇰", qtAppleLocale: "zh-HK", qtIsLatinScript: false),
        .init(qtId: "en", qtApiCode: "en", qtChineseName: "英语", qtEnglishName: "English", qtFlag: "🇬🇧", qtAppleLocale: "en-US", qtIsLatinScript: true),
        .init(qtId: "ja", qtApiCode: "ja", qtChineseName: "日语", qtEnglishName: "Japanese", qtFlag: "🇯🇵", qtAppleLocale: "ja-JP", qtIsLatinScript: false),
        .init(qtId: "ko", qtApiCode: "ko", qtChineseName: "韩语", qtEnglishName: "Korean", qtFlag: "🇰🇷", qtAppleLocale: "ko-KR", qtIsLatinScript: false),
        .init(qtId: "fr", qtApiCode: "fr", qtChineseName: "法语", qtEnglishName: "French", qtFlag: "🇫🇷", qtAppleLocale: "fr-FR", qtIsLatinScript: true),
        .init(qtId: "de", qtApiCode: "de", qtChineseName: "德语", qtEnglishName: "German", qtFlag: "🇩🇪", qtAppleLocale: "de-DE", qtIsLatinScript: true),
        .init(qtId: "es", qtApiCode: "es", qtChineseName: "西班牙语", qtEnglishName: "Spanish", qtFlag: "🇪🇸", qtAppleLocale: "es-ES", qtIsLatinScript: true),
        .init(qtId: "ru", qtApiCode: "ru", qtChineseName: "俄语", qtEnglishName: "Russian", qtFlag: "🇷🇺", qtAppleLocale: "ru-RU", qtIsLatinScript: false),
        .init(qtId: "ar", qtApiCode: "ar", qtChineseName: "阿拉伯语", qtEnglishName: "Arabic", qtFlag: "🇸🇦", qtAppleLocale: "ar-SA", qtIsLatinScript: false),
        .init(qtId: "pt", qtApiCode: "pt", qtChineseName: "葡萄牙语", qtEnglishName: "Portuguese", qtFlag: "🇵🇹", qtAppleLocale: "pt-PT", qtIsLatinScript: true),
        .init(qtId: "it", qtApiCode: "it", qtChineseName: "意大利语", qtEnglishName: "Italian", qtFlag: "🇮🇹", qtAppleLocale: "it-IT", qtIsLatinScript: true),
        .init(qtId: "nl", qtApiCode: "nl", qtChineseName: "荷兰语", qtEnglishName: "Dutch", qtFlag: "🇳🇱", qtAppleLocale: "nl-NL", qtIsLatinScript: true),
        .init(qtId: "pl", qtApiCode: "pl", qtChineseName: "波兰语", qtEnglishName: "Polish", qtFlag: "🇵🇱", qtAppleLocale: "pl-PL", qtIsLatinScript: true),
        .init(qtId: "da", qtApiCode: "da", qtChineseName: "丹麦语", qtEnglishName: "Danish", qtFlag: "🇩🇰", qtAppleLocale: "da-DK", qtIsLatinScript: true),
        .init(qtId: "fi", qtApiCode: "fi", qtChineseName: "芬兰语", qtEnglishName: "Finnish", qtFlag: "🇫🇮", qtAppleLocale: "fi-FI", qtIsLatinScript: true),
        .init(qtId: "cs", qtApiCode: "cs", qtChineseName: "捷克语", qtEnglishName: "Czech", qtFlag: "🇨🇿", qtAppleLocale: "cs-CZ", qtIsLatinScript: true),
        .init(qtId: "ro", qtApiCode: "ro", qtChineseName: "罗马尼亚语", qtEnglishName: "Romanian", qtFlag: "🇷🇴", qtAppleLocale: "ro-RO", qtIsLatinScript: true),
        .init(qtId: "ms", qtApiCode: "ms", qtChineseName: "马来语", qtEnglishName: "Malay", qtFlag: "🇲🇾", qtAppleLocale: "ms-MY", qtIsLatinScript: true),
        .init(qtId: "th", qtApiCode: "th", qtChineseName: "泰语", qtEnglishName: "Thai", qtFlag: "🇹🇭", qtAppleLocale: "th-TH", qtIsLatinScript: false),
        .init(qtId: "no", qtApiCode: "no", qtChineseName: "挪威语", qtEnglishName: "Norwegian", qtFlag: "🇳🇴", qtAppleLocale: "nb-NO", qtIsLatinScript: true),
        .init(qtId: "sv", qtApiCode: "sv", qtChineseName: "瑞典语", qtEnglishName: "Swedish", qtFlag: "🇸🇪", qtAppleLocale: "sv-SE", qtIsLatinScript: true),
        .init(qtId: "vi", qtApiCode: "vi", qtChineseName: "越南语", qtEnglishName: "Vietnamese", qtFlag: "🇻🇳", qtAppleLocale: "vi-VN", qtIsLatinScript: true),
        .init(qtId: "hi", qtApiCode: "hi", qtChineseName: "印地语", qtEnglishName: "Hindi", qtFlag: "🇮🇳", qtAppleLocale: "hi-IN", qtIsLatinScript: false),
        .init(qtId: "id", qtApiCode: "id", qtChineseName: "印尼语", qtEnglishName: "Indonesian", qtFlag: "🇮🇩", qtAppleLocale: "id-ID", qtIsLatinScript: true),
        .init(qtId: "tr", qtApiCode: "tr", qtChineseName: "土耳其语", qtEnglishName: "Turkish", qtFlag: "🇹🇷", qtAppleLocale: "tr-TR", qtIsLatinScript: true),
        .init(qtId: "el", qtApiCode: "el", qtChineseName: "希腊语", qtEnglishName: "Greek", qtFlag: "🇬🇷", qtAppleLocale: "el-GR", qtIsLatinScript: false),
        .init(qtId: "hu", qtApiCode: "hu", qtChineseName: "匈牙利语", qtEnglishName: "Hungarian", qtFlag: "🇭🇺", qtAppleLocale: "hu-HU", qtIsLatinScript: true),
        .init(qtId: "hr", qtApiCode: "hr", qtChineseName: "克罗地亚语", qtEnglishName: "Croatian", qtFlag: "🇭🇷", qtAppleLocale: "hr-HR", qtIsLatinScript: true),
        .init(qtId: "uk", qtApiCode: "uk", qtChineseName: "乌克兰语", qtEnglishName: "Ukrainian", qtFlag: "🇺🇦", qtAppleLocale: "uk-UA", qtIsLatinScript: false)
    ]

    static func qtLanguage(for qtId: String?) -> QTLanguage? {
        guard let qtId else { return nil }
        return qtAll.first { $0.qtId == qtId || $0.qtApiCode == qtId }
    }

    static func qtTargetLanguages() -> [QTLanguage] {
        qtAll.filter { !$0.qtIsAuto }
    }

    static func qtFallbackSource(_ qtId: String) -> QTLanguage {
        qtLanguage(for: qtId) ?? qtLanguage(for: "en") ?? qtAuto
    }

    static func qtFallbackTarget(_ qtId: String) -> QTLanguage {
        qtLanguage(for: qtId).flatMap { $0.qtIsAuto ? nil : $0 }
            ?? qtLanguage(for: "es")
            ?? qtTargetLanguages()[0]
    }

    static func qtDetect(_ qtText: String) -> QTLanguage? {
        guard !qtText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let qtRecognizer = NLLanguageRecognizer()
        qtRecognizer.processString(qtText)
        guard let qtCode = qtRecognizer.dominantLanguage?.rawValue else { return nil }
        let qtBase = String(qtCode.split(separator: "-").first ?? Substring(qtCode))
        return qtLanguage(for: qtBase) ?? qtLanguage(for: qtCode)
    }

    static func qtMatches(_ qtQuery: String) -> [QTLanguage] {
        let qtTrimmed = qtQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !qtTrimmed.isEmpty else { return qtAll }
        return qtAll.filter {
            $0.qtChineseName.lowercased().contains(qtTrimmed) ||
            $0.qtEnglishName.lowercased().contains(qtTrimmed) ||
            $0.qtId.lowercased().contains(qtTrimmed)
        }
    }
}

struct QTTranslationModel: Identifiable, Hashable, Sendable {
    let id: String
    let qtTitle: String
    let qtSubtitle: String
    let qtIcon: String
    let qtIsPremium: Bool

    static let qtAll: [QTTranslationModel] = [
        .init(id: "gpt4omini", qtTitle: "极速翻译", qtSubtitle: "GPT-4o mini · 日常文本首选", qtIcon: "bolt.fill", qtIsPremium: false),
        .init(id: "deepseek1", qtTitle: "深度翻译", qtSubtitle: "DeepSeek · 中文语境优化", qtIcon: "brain.head.profile", qtIsPremium: false),
        .init(id: "doubao", qtTitle: "豆包翻译", qtSubtitle: "豆包 · 自然口语表达", qtIcon: "leaf.fill", qtIsPremium: false),
        .init(id: "gpt4o", qtTitle: "专业翻译", qtSubtitle: "GPT-4o · 高质量长文本", qtIcon: "star.fill", qtIsPremium: true),
        .init(id: "gpt4", qtTitle: "旗舰翻译", qtSubtitle: "GPT-4 · 复杂语义精翻", qtIcon: "crown.fill", qtIsPremium: true)
    ]

    static func qtModel(for qtId: String) -> QTTranslationModel {
        qtAll.first { $0.id == qtId } ?? qtAll[0]
    }
}
