// Architecture: EventDrivenState
// Layer: Application
import Foundation
import SwiftUI
@preconcurrency import MLKitTranslate
@preconcurrency import MLKitCommon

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

enum QTOfflineError: Error, LocalizedError {
    case qtUnsupportedAutoLanguage
    case qtSameLanguage
    case qtUnsupportedLanguage
    case qtEmptyResult
    case qtTranslationFailed
    case qtDownloadFailed(String)

    var errorDescription: String? {
        switch self {
        case .qtUnsupportedAutoLanguage: "离线翻译暂不支持自动检测，请手动选择源语言"
        case .qtSameLanguage: "源语言和目标语言不能相同"
        case .qtUnsupportedLanguage: "当前语言不支持 Google 离线翻译"
        case .qtEmptyResult: "离线翻译结果为空"
        case .qtTranslationFailed: "离线翻译失败，请重试"
        case .qtDownloadFailed: "语言包下载失败，请检查网络后重试"
        }
    }
}

/// Google ML Kit 端上翻译。语言包状态、下载、删除与离线译文都经由这里，
/// 不依赖 iOS 18+ 的系统 Translation 框架。
@MainActor
final class QTOfflineTranslator: ObservableObject {
    @Published private(set) var qtStatus: [String: QTOfflinePackStatus] = [:]
    @Published private(set) var qtLanguageStatus: [String: QTOfflinePackStatus] = [:]
    @Published private(set) var qtIsTranslating = false
    @Published private(set) var qtDownloadingLanguage: String?

    private var qtTranslators: [String: Translator] = [:]

    var qtIsSupported: Bool { true }

    /// 需求语言码到 ML Kit 语言码的映射。未列出的语言（如繁体中文）不在
    /// `TranslateLanguage.allLanguages()` 支持范围内，界面显示“不支持离线”。
    static func qtMLKitCode(for qtLanguageID: String) -> String? {
        switch qtLanguageID {
        case "zh": "zh"
        case "en": "en"
        case "ja": "ja"
        case "ko": "ko"
        case "fr": "fr"
        case "de": "de"
        case "es": "es"
        case "ru": "ru"
        case "ar": "ar"
        case "pt": "pt"
        case "it": "it"
        case "nl": "nl"
        case "pl": "pl"
        case "da": "da"
        case "fi": "fi"
        case "cs": "cs"
        case "ro": "ro"
        case "ms": "ms"
        case "th": "th"
        case "no": "no"
        case "sv": "sv"
        case "vi": "vi"
        case "hi": "hi"
        case "id": "id"
        case "tr": "tr"
        case "el": "el"
        case "hu": "hu"
        case "hr": "hr"
        case "uk": "uk"
        default: nil
        }
    }

    static func qtMLKitLanguage(for qtLanguageID: String) -> TranslateLanguage? {
        guard let qtCode = qtMLKitCode(for: qtLanguageID) else { return nil }
        let qtLanguage = TranslateLanguage(rawValue: qtCode)
        guard TranslateLanguage.allLanguages().contains(qtLanguage) else { return nil }
        return qtLanguage
    }

    private func qtRemoteModel(for qtLanguage: TranslateLanguage) -> TranslateRemoteModel {
        TranslateRemoteModel.translateRemoteModel(language: qtLanguage)
    }

    private func qtIsModelDownloaded(_ qtLanguage: TranslateLanguage) -> Bool {
        if qtLanguage.rawValue == TranslateLanguage.english.rawValue { return true }
        return ModelManager.modelManager().isModelDownloaded(qtRemoteModel(for: qtLanguage))
    }

    func qtModelStatus(for qtLanguageID: String) -> QTOfflinePackStatus {
        guard let qtLanguage = Self.qtMLKitLanguage(for: qtLanguageID) else { return .qtUnsupported }
        if qtIsModelDownloaded(qtLanguage) { return .qtDownloaded }
        if qtDownloadingLanguage == qtLanguageID { return .qtDownloading }
        return .qtNotDownloaded
    }

    func qtPairStatus(qtFrom: String, qtTo: String) -> QTOfflinePackStatus {
        guard !qtFrom.isEmpty, !qtTo.isEmpty, qtFrom != "auto", qtFrom != qtTo else {
            return qtFrom == "auto" ? .qtUnsupported : .qtNotDownloaded
        }
        guard let qtSource = Self.qtMLKitLanguage(for: qtFrom),
              let qtTarget = Self.qtMLKitLanguage(for: qtTo) else {
            return .qtUnsupported
        }
        if qtIsModelDownloaded(qtSource), qtIsModelDownloaded(qtTarget) { return .qtDownloaded }
        if qtDownloadingLanguage == qtFrom || qtDownloadingLanguage == qtTo { return .qtDownloading }
        return .qtNotDownloaded
    }

    func qtStatus(for qtKey: String) -> QTOfflinePackStatus? {
        qtStatus[qtKey]
    }

    func qtRefreshAll() async {
        for qtLanguage in QTLanguage.qtTargetLanguages() {
            await qtRefreshLanguage(qtLanguage.qtId)
        }
    }

    func qtRefreshLanguage(_ qtLanguageID: String) async {
        qtLanguageStatus[qtLanguageID] = qtModelStatus(for: qtLanguageID)
    }

    func qtRefreshStatus(qtFrom: String, qtTo: String) async {
        await qtRefreshLanguage(qtFrom)
        await qtRefreshLanguage(qtTo)
        let qtKey = "\(qtFrom)->\(qtTo)"
        qtStatus[qtKey] = qtPairStatus(qtFrom: qtFrom, qtTo: qtTo)
    }

    func qtPreparePack(qtFrom: String, qtTo: String) async throws {
        guard qtFrom != "auto" else { throw QTOfflineError.qtUnsupportedAutoLanguage }
        guard qtFrom != qtTo else { throw QTOfflineError.qtSameLanguage }
        guard let qtSource = Self.qtMLKitLanguage(for: qtFrom),
              let qtTarget = Self.qtMLKitLanguage(for: qtTo) else {
            throw QTOfflineError.qtUnsupportedLanguage
        }
        let qtKey = "\(qtFrom)->\(qtTo)"
        qtStatus[qtKey] = .qtDownloading
        do {
            try await qtDownloadModelIfNeeded(qtLanguage: qtSource, qtLanguageID: qtFrom)
            try await qtDownloadModelIfNeeded(qtLanguage: qtTarget, qtLanguageID: qtTo)
            qtStatus[qtKey] = .qtDownloaded
            qtLanguageStatus[qtFrom] = qtModelStatus(for: qtFrom)
            qtLanguageStatus[qtTo] = qtModelStatus(for: qtTo)
        } catch {
            qtStatus[qtKey] = .qtNotDownloaded
            throw error
        }
    }

    func qtDownloadLanguage(_ qtLanguageID: String) async throws {
        guard let qtLanguage = Self.qtMLKitLanguage(for: qtLanguageID) else {
            throw QTOfflineError.qtUnsupportedLanguage
        }
        try await qtDownloadModelIfNeeded(qtLanguage: qtLanguage, qtLanguageID: qtLanguageID)
        qtLanguageStatus[qtLanguageID] = qtModelStatus(for: qtLanguageID)
        qtRefreshAllPairs(containing: qtLanguageID)
    }

    func qtDeleteLanguage(_ qtLanguageID: String) async throws {
        guard let qtLanguage = Self.qtMLKitLanguage(for: qtLanguageID),
              qtLanguage.rawValue != TranslateLanguage.english.rawValue else {
            return
        }
        let qtModel = qtRemoteModel(for: qtLanguage)
        guard ModelManager.modelManager().isModelDownloaded(qtModel) else { return }
        try await withCheckedThrowingContinuation { (qtContinuation: CheckedContinuation<Void, Error>) in
            ModelManager.modelManager().deleteDownloadedModel(qtModel) { qtError in
                if let qtError {
                    qtContinuation.resume(throwing: qtError)
                } else {
                    qtContinuation.resume()
                }
            }
        }
        qtTranslators = qtTranslators.filter { qtEntry in
            let qtParts = qtEntry.key.components(separatedBy: "->")
            return !qtParts.contains(where: { $0 == qtLanguage.rawValue })
        }
        qtLanguageStatus[qtLanguageID] = qtModelStatus(for: qtLanguageID)
        qtRefreshAllPairs(containing: qtLanguageID)
    }

    func qtDeletePack(qtFrom: String, qtTo: String) async throws {
        try await qtDeleteLanguage(qtFrom)
        try await qtDeleteLanguage(qtTo)
        let qtKey = "\(qtFrom)->\(qtTo)"
        qtStatus[qtKey] = qtPairStatus(qtFrom: qtFrom, qtTo: qtTo)
    }

    func qtTranslate(qtText: String, qtFrom: String, qtTo: String) async throws -> String {
        guard qtFrom != "auto" else { throw QTOfflineError.qtUnsupportedAutoLanguage }
        guard qtFrom != qtTo else { throw QTOfflineError.qtSameLanguage }
        guard let qtSource = Self.qtMLKitLanguage(for: qtFrom),
              let qtTarget = Self.qtMLKitLanguage(for: qtTo) else {
            throw QTOfflineError.qtUnsupportedLanguage
        }
        let qtInput = qtText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtInput.isEmpty else { throw QTOfflineError.qtEmptyResult }
        qtIsTranslating = true
        defer { qtIsTranslating = false }

        try await qtDownloadModelIfNeeded(qtLanguage: qtSource, qtLanguageID: qtFrom)
        try await qtDownloadModelIfNeeded(qtLanguage: qtTarget, qtLanguageID: qtTo)

        let qtTranslator = qtTranslator(qtSource: qtSource, qtTarget: qtTarget)
        let qtResult: String = try await withCheckedThrowingContinuation { qtContinuation in
            qtTranslator.translate(qtInput) { qtOutput, qtError in
                if qtError != nil {
                    qtContinuation.resume(throwing: QTOfflineError.qtTranslationFailed)
                } else if let qtOutput, !qtOutput.isEmpty {
                    qtContinuation.resume(returning: qtOutput)
                } else {
                    qtContinuation.resume(throwing: QTOfflineError.qtEmptyResult)
                }
            }
        }
        let qtTrimmed = qtResult.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtTrimmed.isEmpty else { throw QTOfflineError.qtEmptyResult }
        return qtTrimmed
    }

    private func qtTranslator(qtSource: TranslateLanguage, qtTarget: TranslateLanguage) -> Translator {
        let qtKey = "\(qtSource.rawValue)->\(qtTarget.rawValue)"
        if let qtCached = qtTranslators[qtKey] { return qtCached }
        let qtOptions = TranslatorOptions(sourceLanguage: qtSource, targetLanguage: qtTarget)
        let qtTranslator = Translator.translator(options: qtOptions)
        qtTranslators[qtKey] = qtTranslator
        return qtTranslator
    }

    private func qtDownloadModelIfNeeded(
        qtLanguage: TranslateLanguage,
        qtLanguageID: String
    ) async throws {
        if qtIsModelDownloaded(qtLanguage) {
            qtLanguageStatus[qtLanguageID] = .qtDownloaded
            return
        }
        qtDownloadingLanguage = qtLanguageID
        defer { qtDownloadingLanguage = nil }
        let qtModel = qtRemoteModel(for: qtLanguage)
        let qtManager = ModelManager.modelManager()
        let qtProgress = qtManager.download(
            qtModel,
            conditions: ModelDownloadConditions(
                allowsCellularAccess: true,
                allowsBackgroundDownloading: true
            )
        )
        let qtDeadline = Date().addingTimeInterval(180)
        while Date() < qtDeadline {
            if qtManager.isModelDownloaded(qtModel) { break }
            if qtProgress.isCancelled {
                qtLanguageStatus[qtLanguageID] = .qtNotDownloaded
                throw QTOfflineError.qtDownloadFailed("cancelled")
            }
            try await Task.sleep(nanoseconds: 500_000_000)
        }
        guard qtManager.isModelDownloaded(qtModel) else {
            qtLanguageStatus[qtLanguageID] = .qtNotDownloaded
            throw QTOfflineError.qtDownloadFailed("timeout")
        }
        qtLanguageStatus[qtLanguageID] = qtModelStatus(for: qtLanguageID)
    }

    private func qtRefreshAllPairs(containing qtLanguageID: String) {
        for qtKey in Array(qtStatus.keys) {
            let qtParts = qtKey.components(separatedBy: "->")
            guard qtParts.count == 2, qtParts.contains(qtLanguageID) else { continue }
            qtStatus[qtKey] = qtPairStatus(qtFrom: qtParts[0], qtTo: qtParts[1])
        }
    }
}
