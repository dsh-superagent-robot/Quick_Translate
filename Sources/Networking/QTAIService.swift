// Architecture: EventDrivenState
// Layer: Application
import Foundation

enum QTContextCategory: String, CaseIterable, Identifiable, Sendable {
    case qtMeaning
    case qtDictionary
    case qtSynonyms
    case qtExamples
    case qtTone

    var id: String { rawValue }

    var qtTitle: String {
        switch self {
        case .qtMeaning: "含义"
        case .qtDictionary: "词典"
        case .qtSynonyms: "同义词 / 反义词"
        case .qtExamples: "例句"
        case .qtTone: "语气"
        }
    }

    var qtIcon: String {
        switch self {
        case .qtMeaning: "text.quote"
        case .qtDictionary: "character.book.closed"
        case .qtSynonyms: "arrow.left.arrow.right"
        case .qtExamples: "text.bubble"
        case .qtTone: "waveform"
        }
    }

    var qtIsEnabledByDefault: Bool {
        switch self {
        case .qtExamples, .qtSynonyms, .qtDictionary: true
        case .qtMeaning, .qtTone: false
        }
    }
}

struct QTContextualSection: Identifiable, Equatable, Sendable {
    let id: String
    let qtCategory: QTContextCategory
    var qtRows: [[String]]
    var qtError: String?
    var qtIsLoading: Bool
}

struct QTSuggestionItem: Identifiable, Equatable, Sendable {
    let id: UUID
    let qtText: String
    let qtTranslation: String

    init(id: UUID = UUID(), qtText: String, qtTranslation: String) {
        self.id = id
        self.qtText = qtText
        self.qtTranslation = qtTranslation
    }
}

enum QTWritingOption: String, CaseIterable, Identifiable, Sendable {
    case qtKeepOriginal
    case qtFixGrammar
    case qtFriendly
    case qtProfessional
    case qtFunny
    case qtFlirty
    case qtSimplified
    case qtConcise
    case qtExtended

    var id: String { rawValue }

    var qtTitle: String {
        switch self {
        case .qtKeepOriginal: "保持原样"
        case .qtFixGrammar: "纠正语法"
        case .qtFriendly: "友好"
        case .qtProfessional: "专业"
        case .qtFunny: "幽默"
        case .qtFlirty: "俏皮"
        case .qtSimplified: "简单"
        case .qtConcise: "精简"
        case .qtExtended: "扩展"
        }
    }

    var qtGroup: String {
        switch self {
        case .qtKeepOriginal, .qtFixGrammar: "语法"
        case .qtFriendly, .qtProfessional, .qtFunny, .qtFlirty, .qtSimplified: "语气"
        case .qtConcise, .qtExtended: "长度"
        }
    }
}

enum QTWritingAction: String, CaseIterable, Identifiable, Sendable {
    case qtProofread
    case qtReply
    case qtRewrite

    var id: String { rawValue }
    var qtTitle: String {
        switch self {
        case .qtProofread: "语法纠错"
        case .qtReply: "生成回复"
        case .qtRewrite: "改写"
        }
    }
}

struct QTAIService: Sendable {
    let qtClient: QTAIClient

    init(qtClient: QTAIClient = QTAIClient()) {
        self.qtClient = qtClient
    }

    func qtMeaning(qtSource: String, qtTargetLanguage: String, qtTranslation: String) async throws -> String {
        try await qtClient.qtComplete(
            qtSystem: "你是专业的语言学习助手，只输出简体中文解释，不输出多余内容。",
            qtUser: """
            请用一句话解释下面译文在当前语境中的含义，最多 40 个汉字，不要使用引号、编号或前缀。
            目标语言：\(qtTargetLanguage)
            原文：\(qtSource)
            译文：\(qtTranslation)
            """,
            qtMaxTokens: 200,
            qtTemperature: 0.3
        )
    }

    func qtTransliteration(
        qtSource: String,
        qtTranslation: String,
        qtTargetLanguage: String,
        qtTargetIsLatinScript: Bool
    ) async throws -> String {
        let qtInstruction = qtTargetIsLatinScript
            ? "用英文字母写出译文的读音，只输出读音，不要解释，不要加引号。"
            : "用源语言字符写出译文的读音，只输出读音，不要解释，不要加引号。"
        return try await qtClient.qtComplete(
            qtSystem: "你是发音标注助手。" + qtInstruction,
            qtUser: "原文：\(qtSource)\n译文：\(qtTranslation)\n目标语言：\(qtTargetLanguage)",
            qtMaxTokens: 200,
            qtTemperature: 0.2
        )
    }

    func qtAlternative(qtSource: String, qtTranslation: String, qtTargetLanguage: String) async throws -> String {
        try await qtClient.qtComplete(
            qtSystem: "你是专业翻译，只输出一条与现有译文不同但语义一致的更自然译文，不要解释，不要加引号。",
            qtUser: "目标语言：\(qtTargetLanguage)\n原文：\(qtSource)\n现有译文：\(qtTranslation)\n请给出替代译文。",
            qtMaxTokens: 500,
            qtTemperature: 0.8
        )
    }

    func qtContext(
        qtCategory: QTContextCategory,
        qtSource: String,
        qtTranslation: String,
        qtSourceLanguage: String,
        qtTargetLanguage: String
    ) async throws -> [[String]] {
        let qtRaw = try await qtClient.qtComplete(
            qtSystem: "你是严谨的词典与语言学习助手。严格按要求输出，不要输出 Markdown 代码块、编号或解释。",
            qtUser: qtContextPrompt(
                qtCategory: qtCategory,
                qtSource: qtSource,
                qtTranslation: qtTranslation,
                qtSourceLanguage: qtSourceLanguage,
                qtTargetLanguage: qtTargetLanguage
            ),
            qtMaxTokens: 900,
            qtTemperature: 0.4
        )
        return qtParseRows(qtRaw, qtCategory: qtCategory)
    }

    private func qtContextPrompt(
        qtCategory: QTContextCategory,
        qtSource: String,
        qtTranslation: String,
        qtSourceLanguage: String,
        qtTargetLanguage: String
    ) -> String {
        let qtBase = "原文：\(qtSource)\n译文：\(qtTranslation)\n源语言：\(qtSourceLanguage)\n目标语言：\(qtTargetLanguage)\n"
        switch qtCategory {
        case .qtMeaning:
            return qtBase + "用目标语言写 1 句话解释译文的含义，只输出这一句话。"
        case .qtDictionary:
            return qtBase + """
            输出 6 行，每行三个字段，用竖线分隔：Section|说明|目标语同义词。
            Section 必须是 Noun、Verb、Origin、Etymology 之一；
            必须覆盖完整同形异义词、目标语同义词、复数、动词、词源与词源学；每行不超过 30 个词。
            """
        case .qtSynonyms:
            return qtBase + """
            输出 6 行，用竖线分隔：Section|词语|目标语对应词。
            Section 为 Synonyms 或 Antonyms，各 3 行；不要重复。
            """
        case .qtExamples:
            return qtBase + """
            输出严格 CSV，最多 3 行，每行：目标语例句,对应译文。不要表头，不要编号。
            """
        case .qtTone:
            return qtBase + """
            固定输出 5 行，严格使用下列顺序，逗号之间不得有空格：
            Option|Friendly|一句友好语气表达
            Option|Professional|一句专业语气表达
            Option|Funny|一句幽默语气表达
            Option|Flirty|一句俏皮语气表达
            Option|Simplified|一句简化语气表达
            只输出上述 5 行。
            """
        }
    }

    private func qtParseRows(_ qtRaw: String, qtCategory: QTContextCategory) -> [[String]] {
        let qtLines = qtRaw
            .replacingOccurrences(of: "```", with: "")
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        var qtRows: [[String]] = []
        for qtLine in qtLines {
            if qtCategory == .qtExamples {
                let qtParts = qtLine.split(separator: ",", maxSplits: 1).map(String.init)
                if qtParts.count >= 2 { qtRows.append([qtParts[0], qtParts[1], ""]) }
            } else if qtLine.contains("|") {
                let qtParts = qtLine.split(separator: "|", omittingEmptySubsequences: false)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                if qtParts.count >= 2 { qtRows.append(qtParts) }
            } else {
                qtRows.append([qtLine])
            }
        }
        return Array(qtRows.prefix(8))
    }

    func qtSuggestions(
        qtSource: String,
        qtTargetLanguage: String,
        qtCount: Int
    ) async throws -> [QTSuggestionItem] {
        let qtRaw = try await qtClient.qtComplete(
            qtSystem: "你是一个语言学习助手，只输出建议词清单，不要解释。",
            qtUser: """
            根据下面的翻译场景生成 \(qtCount) 条建议词。每条最多 5 个词，不得重复，只输出目标语言（\(qtTargetLanguage)）。
            每行格式：建议词|用户语言的简短解释。不要编号，不要空行。
            场景：\(qtSource)
            """,
            qtMaxTokens: 500,
            qtTemperature: 0.8
        )
        let qtItems = qtRaw.split(separator: "\n").compactMap { qtLine -> QTSuggestionItem? in
            let qtParts = qtLine.split(separator: "|", maxSplits: 1).map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            guard let qtFirst = qtParts.first, !qtFirst.isEmpty else { return nil }
            return QTSuggestionItem(
                qtText: qtFirst,
                qtTranslation: qtParts.count > 1 ? qtParts[1] : ""
            )
        }
        var qtUnique: [QTSuggestionItem] = []
        var qtSeen = Set<String>()
        for qtItem in qtItems {
            let qtKey = qtItem.qtText.lowercased()
            guard !qtSeen.contains(qtKey) else { continue }
            qtSeen.insert(qtKey)
            qtUnique.append(qtItem)
            if qtUnique.count >= qtCount { break }
        }
        return qtUnique
    }

    func qtWriting(
        qtText: String,
        qtOption: QTWritingOption,
        qtAction: QTWritingAction,
        qtPrevious: String?
    ) async throws -> String {
        let qtSystem = """
        你是写作助手。只输出改写后的文本，不要解释、不要加引号、不要使用 Markdown 代码块。
        必须严格使用用户原文的语言，不翻译成英文。语气与长度都未改变时不得改动内容。
        """
        var qtUser = """
        原文：\(qtText)
        操作：\(qtAction.qtTitle)
        选项：\(qtOption.qtGroup) - \(qtOption.qtTitle)
        """
        if qtAction == .qtProofread || qtOption == .qtFixGrammar {
            qtUser += "\n请修正拼写与语法，保持原意。"
        }
        if qtOption == .qtFriendly { qtUser += "\n语气改为友好自然。" }
        if qtOption == .qtProfessional { qtUser += "\n语气改为专业正式。" }
        if qtOption == .qtFunny { qtUser += "\n语气改为幽默风趣。" }
        if qtOption == .qtFlirty { qtUser += "\n语气改为俏皮轻松。" }
        if qtOption == .qtSimplified { qtUser += "\n用更简单直白的表达。" }
        if qtOption == .qtConcise { qtUser += "\n在保留关键信息的前提下列出更精简的版本。" }
        if qtOption == .qtExtended { qtUser += "\n在不新增事实的前提下适度扩展内容。" }
        if qtAction == .qtReply { qtUser += "\n为用户输入的这段话生成一条得体、可直接发送的回复。" }
        if let qtPrevious {
            qtUser += "\n上一版结果：\(qtPrevious)\n请给出与上一版不同词句的全新变体。"
        }
        return try await qtClient.qtComplete(
            qtSystem: qtSystem,
            qtUser: qtUser,
            qtMaxTokens: 1200,
            qtTemperature: 0.8
        )
    }
}
