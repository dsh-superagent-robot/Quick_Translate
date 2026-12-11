// Architecture: EventDrivenState
// Layer: Presentation
import Foundation
import SwiftUI

@MainActor
final class QTTranslateViewModel: ObservableObject {
    enum State: Equatable {
        case empty
        case writing
        case translating
        case regeneratingTranslation
        case translated
        case regeneratedTranslation
        case translationOverride
        case failed
        case speaking
        case sourceAndTargetLanguagesAreEqual
        case inconsistentState
        case emptyTranslation
        case timeout

        var qtIsBusy: Bool {
            self == .translating || self == .regeneratingTranslation
        }
    }

    @Published var qtSourceText = ""
    @Published private(set) var qtOutputText = ""
    @Published private(set) var qtDetectedLanguage: QTLanguage?
    @Published private(set) var qtState: State = .empty
    @Published var qtErrorMessage: String?
    @Published private(set) var qtCurrentRecordID: UUID?
    @Published private(set) var qtIsFavorite = false
    @Published private(set) var qtTransliteration = ""
    @Published private(set) var qtMeaning = ""
    @Published private(set) var qtAlternative = ""
    @Published private(set) var qtShowsAlternative = false
    @Published private(set) var qtIsLoadingAlternative = false
    @Published private(set) var qtContextSections: [QTContextualSection] = []
    @Published private(set) var qtSuggestions: [QTSuggestionItem] = []
    @Published private(set) var qtIsLoadingSuggestions = false
    @Published private(set) var qtLiked = false
    @Published private(set) var qtDisliked = false
    @Published private(set) var qtUsedLanguage: QTLanguage?

    private var qtTask: Task<Void, Never>?
    private var qtEnrichmentTask: Task<Void, Never>?
    private weak var qtAppRef: QTAppContext?
    private let qtTranslationClient = QTTranslationClient()
    private let qtAIService = QTAIService()

    var qtSourceWordCount: Int {
        qtSourceText.split { $0.isWhitespace || $0.isPunctuation }.count
    }

    func qtCancel() {
        qtTask?.cancel()
        qtTask = nil
        qtEnrichmentTask?.cancel()
        qtEnrichmentTask = nil
    }

    func qtReset(qtKeepSource: Bool = false) {
        qtCancel()
        if !qtKeepSource { qtSourceText = "" }
        qtOutputText = ""
        qtDetectedLanguage = nil
        qtState = .empty
        qtErrorMessage = nil
        qtCurrentRecordID = nil
        qtIsFavorite = false
        qtTransliteration = ""
        qtMeaning = ""
        qtAlternative = ""
        qtShowsAlternative = false
        qtContextSections = []
        qtLiked = false
        qtDisliked = false
    }

    func qtTranslate(
        qtApp: QTAppContext,
        qtSettings: QTAppSettings,
        qtOffline: QTOfflineTranslator,
        qtNetwork: QTNetworkMonitor
    ) {
        let qtText = qtSourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtText.isEmpty else {
            qtState = .empty
            return
        }
        if qtText.count > QTAppConfig.qtMaxSourceLength {
            qtSourceText = String(qtText.prefix(QTAppConfig.qtMaxSourceLength))
        }
        qtTask?.cancel()
        qtEnrichmentTask?.cancel()
        qtAppRef = qtApp
        qtErrorMessage = nil
        qtOutputText = ""
        qtTransliteration = ""
        qtMeaning = ""
        qtAlternative = ""
        qtShowsAlternative = false
        qtContextSections = []
        qtLiked = false
        qtDisliked = false
        qtState = .translating

        let qtSourceLanguage = qtSettings.qtSourceLanguage
        let qtTargetLanguage = qtSettings.qtTargetLanguage
        let qtModel = qtSettings.qtSelectedModel
        qtTask = Task { [weak self] in
            guard let self else { return }
            var qtResolvedSource = qtSourceLanguage
            if qtSourceLanguage.qtIsAuto {
                guard let qtDetected = QTLanguage.qtDetectWithConfidence(qtText) else {
                    self.qtState = .failed
                    self.qtErrorMessage = "无法识别源语言，请手动选择源语言后重试"
                    return
                }
                qtResolvedSource = qtDetected
                self.qtDetectedLanguage = qtDetected
            }
            self.qtUsedLanguage = qtResolvedSource
            if qtResolvedSource.qtId == qtTargetLanguage.qtId {
                self.qtState = .sourceAndTargetLanguagesAreEqual
                self.qtErrorMessage = "源语言与目标语言相同，请更换语言后再翻译"
                return
            }
            do {
                let qtResult: String
                let qtOfflineKey = "\(qtResolvedSource.qtId)->\(qtTargetLanguage.qtId)"
                if qtSettings.qtIsOnDeviceTranslationEnabled,
                   qtOffline.qtStatus[qtOfflineKey] == .qtDownloaded {
                    qtResult = try await qtOffline.qtTranslate(
                        qtText: qtText,
                        qtFrom: qtResolvedSource.qtId,
                        qtTo: qtTargetLanguage.qtId
                    )
                } else {
                    qtResult = try await self.qtTranslationClient.qtTranslate(
                        qtText: qtText,
                        qtFrom: qtSourceLanguage.qtApiCode,
                        qtTo: qtTargetLanguage.qtApiCode,
                        qtModel: qtModel.id
                    )
                }
                try Task.checkCancellation()
                let qtTrimmed = qtResult.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !qtTrimmed.isEmpty else {
                    self.qtState = .emptyTranslation
                    self.qtErrorMessage = "没有获得译文，请调整内容后重试"
                    return
                }
                self.qtOutputText = qtTrimmed
                self.qtState = .translated
                qtSettings.qtHasFirstTranslation = true
                do {
                    let qtSaved = try await qtApp.qtRecordTranslation(
                        sourceText: qtText,
                        targetText: qtTrimmed,
                        sourceLanguage: qtResolvedSource.qtId,
                        targetLanguage: qtTargetLanguage.qtId,
                        source: .text
                    )
                    self.qtCurrentRecordID = qtSaved?.id
                    self.qtIsFavorite = qtSaved?.isFavorite ?? false
                } catch {
                    self.qtErrorMessage = QTLocalizedErrors.qtMessage(error)
                }
                self.qtStartEnrichment(
                    qtApp: qtApp,
                    qtSettings: qtSettings,
                    qtSourceLanguage: qtResolvedSource,
                    qtTargetLanguage: qtTargetLanguage,
                    qtSourceText: qtText,
                    qtTargetText: qtTrimmed
                )
            } catch let qtError as QTTranslationError {
                self.qtState = qtError == .qtTimeout ? .timeout : .failed
                self.qtErrorMessage = qtError.errorDescription
            } catch is CancellationError {
                return
            } catch {
                self.qtState = .failed
                self.qtErrorMessage = QTLocalizedErrors.qtMessage(error)
            }
        }
    }

    private func qtStartEnrichment(
        qtApp: QTAppContext,
        qtSettings: QTAppSettings,
        qtSourceLanguage: QTLanguage,
        qtTargetLanguage: QTLanguage,
        qtSourceText: String,
        qtTargetText: String
    ) {
        let qtEnabledCategories = QTContextCategory.allCases.filter {
            qtSettings.qtContextCategoryIDs.contains($0.rawValue)
        }
        qtContextSections = qtEnabledCategories.map {
            QTContextualSection(id: $0.rawValue, qtCategory: $0, qtRows: [], qtError: nil, qtIsLoading: true)
        }
        guard qtSettings.qtIsAIContextualizationEnabled, !qtEnabledCategories.isEmpty else {
            qtContextSections = []
            if qtSettings.qtIsTransliterationEnabled {
                qtStartTransliteration(
                    qtApp: qtApp,
                    qtSourceLanguage: qtSourceLanguage,
                    qtTargetLanguage: qtTargetLanguage,
                    qtSourceText: qtSourceText,
                    qtTargetText: qtTargetText
                )
            }
            return
        }
        let qtAI = qtAIService
        qtEnrichmentTask = Task { [weak self] in
            guard let self else { return }
            await withTaskGroup(of: (QTContextCategory, Result<[[String]], Error>).self) { qtGroup in
                for qtCategory in qtEnabledCategories {
                    qtGroup.addTask {
                        do {
                            let qtRows = try await qtAI.qtContext(
                                qtCategory: qtCategory,
                                qtSource: qtSourceText,
                                qtTranslation: qtTargetText,
                                qtSourceLanguage: qtSourceLanguage.qtEnglishName,
                                qtTargetLanguage: qtTargetLanguage.qtEnglishName
                            )
                            return (qtCategory, .success(qtRows))
                        } catch {
                            return (qtCategory, .failure(error))
                        }
                    }
                }
                for await qtResult in qtGroup {
                    self.qtApplyContext(qtResult.0, qtResult: qtResult.1)
                }
            }
            if qtSettings.qtIsTransliterationEnabled {
                qtStartTransliteration(
                    qtApp: qtApp,
                    qtSourceLanguage: qtSourceLanguage,
                    qtTargetLanguage: qtTargetLanguage,
                    qtSourceText: qtSourceText,
                    qtTargetText: qtTargetText
                )
            }
        }
    }

    private func qtApplyContext(_ qtCategory: QTContextCategory, qtResult: Result<[[String]], Error>) {
        guard let qtIndex = qtContextSections.firstIndex(where: { $0.qtCategory == qtCategory }) else { return }
        switch qtResult {
        case .success(let qtRows):
            qtContextSections[qtIndex] = QTContextualSection(
                id: qtCategory.rawValue,
                qtCategory: qtCategory,
                qtRows: qtRows,
                qtError: nil,
                qtIsLoading: false
            )
            if qtCategory == .qtMeaning, let qtFirst = qtRows.first {
                qtMeaning = qtFirst.joined(separator: " ")
                qtPersistEnrichment()
            }
        case .failure(let qtError):
            qtContextSections[qtIndex] = QTContextualSection(
                id: qtCategory.rawValue,
                qtCategory: qtCategory,
                qtRows: [],
                qtError: qtError.localizedDescription,
                qtIsLoading: false
            )
        }
    }

    func qtRetryContext(
        _ qtCategory: QTContextCategory,
        qtApp: QTAppContext,
        qtSettings: QTAppSettings
    ) {
        guard let qtSource = qtUsedLanguage,
              let qtTarget = QTLanguage.qtLanguage(for: qtSettings.qtTargetLanguageID),
              let qtIndex = qtContextSections.firstIndex(where: { $0.qtCategory == qtCategory }) else { return }
        qtContextSections[qtIndex] = QTContextualSection(
            id: qtCategory.rawValue,
            qtCategory: qtCategory,
            qtRows: [],
            qtError: nil,
            qtIsLoading: true
        )
        let qtAI = qtAIService
        let qtSourceText = qtSourceText
        let qtTargetText = qtOutputText
        Task { [weak self] in
            do {
                let qtRows = try await qtAI.qtContext(
                    qtCategory: qtCategory,
                    qtSource: qtSourceText,
                    qtTranslation: qtTargetText,
                    qtSourceLanguage: qtSource.qtEnglishName,
                    qtTargetLanguage: qtTarget.qtEnglishName
                )
                self?.qtApplyContext(qtCategory, qtResult: .success(qtRows))
            } catch {
                self?.qtApplyContext(qtCategory, qtResult: .failure(error))
            }
        }
    }

    private func qtStartTransliteration(
        qtApp: QTAppContext,
        qtSourceLanguage: QTLanguage,
        qtTargetLanguage: QTLanguage,
        qtSourceText: String,
        qtTargetText: String
    ) {
        let qtAI = qtAIService
        Task { [weak self] in
            guard let self else { return }
            do {
                let qtValue = try await qtAI.qtTransliteration(
                    qtSource: qtSourceText,
                    qtTranslation: qtTargetText,
                    qtTargetLanguage: qtTargetLanguage.qtEnglishName,
                    qtTargetIsLatinScript: qtTargetLanguage.qtIsLatinScript
                )
                let qtClean = qtValue.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !qtClean.isEmpty else { return }
                self.qtTransliteration = qtClean
                self.qtPersistEnrichment()
            } catch {
                // 音译是增强信息，失败不阻断翻译结果。
            }
        }
    }

    private func qtPersistEnrichment() {
        guard let qtID = qtCurrentRecordID, let qtApp = qtAppRef else { return }
        Task { [weak self] in
            guard let self else { return }
            guard let qtRecord = qtApp.qtRecord(qtID) else { return }
            var qtUpdated = qtRecord
            qtUpdated.transliteration = self.qtTransliteration
            qtUpdated.meaning = self.qtMeaning
            try? await qtApp.qtApply(.qtSave(qtUpdated))
        }
    }

    func qtShowAlternative(
        qtApp: QTAppContext,
        qtSettings: QTAppSettings
    ) {
        guard !qtOutputText.isEmpty, !qtIsLoadingAlternative else { return }
        qtIsLoadingAlternative = true
        let qtAI = qtAIService
        let qtSourceText = qtSourceText
        let qtTargetText = qtOutputText
        let qtTargetLanguage = qtSettings.qtTargetLanguage.qtEnglishName
        Task { [weak self] in
            defer { self?.qtIsLoadingAlternative = false }
            do {
                let qtValue = try await qtAI.qtAlternative(
                    qtSource: qtSourceText,
                    qtTranslation: qtTargetText,
                    qtTargetLanguage: qtTargetLanguage
                )
                let qtTrimmed = qtValue.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !qtTrimmed.isEmpty else { return }
                self?.qtAlternative = qtTrimmed
                self?.qtShowsAlternative = true
                self?.qtState = .regeneratedTranslation
            } catch {
                self?.qtErrorMessage = QTLocalizedErrors.qtMessage(error)
            }
        }
    }

    func qtRegenerate(
        qtApp: QTAppContext,
        qtSettings: QTAppSettings,
        qtOffline: QTOfflineTranslator,
        qtNetwork: QTNetworkMonitor
    ) {
        guard !qtSourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        qtTranslate(qtApp: qtApp, qtSettings: qtSettings, qtOffline: qtOffline, qtNetwork: qtNetwork)
    }

    func qtToggleFavorite(qtApp: QTAppContext) {
        guard let qtID = qtCurrentRecordID, let qtRecord = qtApp.qtRecord(qtID) else { return }
        qtIsFavorite.toggle()
        Task {
            try? await qtApp.qtApply(.qtSetFavorite(qtID, qtIsFavorite))
            _ = qtRecord
        }
    }

    func qtLike() {
        qtLiked.toggle()
        if qtLiked { qtDisliked = false }
    }

    func qtDislike() {
        qtDisliked.toggle()
        if qtDisliked { qtLiked = false }
    }

    func qtLoadSuggestions(qtSettings: QTAppSettings) {
        guard qtSuggestions.isEmpty, !qtIsLoadingSuggestions, !qtSettings.qtHasFirstTranslation else { return }
        guard QTAppConfig.qtRemoteBool(.aiSuggestionsEnabled, qtDefault: true) else { return }
        qtIsLoadingSuggestions = true
        let qtAI = qtAIService
        let qtTarget = QTAppConfig.qtRemoteString(
            .aiSuggestionsLanguage,
            qtDefault: qtSettings.qtTargetLanguage.qtEnglishName
        )
        let qtCount = max(1, QTAppConfig.qtRemoteInt(.aiSuggestionsCount, qtDefault: 5))
        Task { [weak self] in
            defer { self?.qtIsLoadingSuggestions = false }
            if let qtItems = try? await qtAI.qtSuggestions(
                qtSource: "日常旅行、问候与常用表达",
                qtTargetLanguage: qtTarget,
                qtCount: qtCount
            ) {
                self?.qtSuggestions = qtItems
            }
        }
    }

    func qtSetSourceText(_ qtText: String) {
        qtSourceText = qtText
        if qtState == .translated || qtState == .failed || qtState == .timeout {
            qtState = .writing
        }
    }

    func qtSetFavoriteFromRecord(_ qtRecord: QTTranslationRecord?) {
        qtIsFavorite = qtRecord?.isFavorite ?? false
    }
}
