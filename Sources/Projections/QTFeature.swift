// Architecture: EventDrivenState
// Layer: Application
import Foundation

actor QTFeature: QTFeatureAPI {
    private let qtRepository: any QTRepository
    private var qtChain: Task<QTSnapshot, Error>?

    init(qtRepository: any QTRepository) {
        self.qtRepository = qtRepository
    }

    func qtLoad() async throws -> QTSnapshot {
        let qtSaved = try await qtRepository.qtLoad()
        guard try QTEventProjection.qtRebuild(qtSaved.qtEvents) == qtSaved.qtRecords else {
            throw QTAppError.qtCorruptData
        }
        return qtSaved
    }

    func qtChange(_ qtCommand: QTChange) async throws -> QTSnapshot {
        let qtPrevious = qtChain
        let qtTask = Task<QTSnapshot, Error> {
            _ = await qtPrevious?.result
            let qtSaved = try await self.qtLoad()
            var qtNext = try QTEditRules.qtApply(qtCommand, qtTo: qtSaved)
            qtNext.qtEvents.append(QTDomainEvent(qtChange: qtCommand))
            return try await self.qtRepository.qtCommit(qtNext, qtExpected: qtSaved.qtRevision)
        }
        qtChain = qtTask
        return try await qtTask.value
    }

    func qtRecordTranslation(
        sourceText: String,
        targetText: String,
        sourceLanguage: String,
        targetLanguage: String,
        transliteration: String,
        meaning: String,
        source: QTBatchSource
    ) async throws -> QTSnapshot {
        let qtRecord = QTTranslationRecord(
            sourceText: sourceText,
            targetText: targetText,
            sourceLanguageCode: sourceLanguage,
            targetLanguageCode: targetLanguage,
            transliteration: transliteration,
            meaning: meaning,
            source: source
        )
        return try await qtChange(.qtSave(qtRecord))
    }
}
