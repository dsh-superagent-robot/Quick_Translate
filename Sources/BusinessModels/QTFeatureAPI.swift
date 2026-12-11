// Architecture: EventDrivenState
// Layer: Domain
import Foundation

protocol QTRepository: Sendable {
    func qtLoad() async throws -> QTSnapshot
    func qtCommit(_ qtCandidate: QTSnapshot, qtExpected qtRevision: Int) async throws -> QTSnapshot
}

protocol QTFeatureAPI: Sendable {
    func qtLoad() async throws -> QTSnapshot
    func qtChange(_ qtCommand: QTChange) async throws -> QTSnapshot
    func qtRecordTranslation(
        sourceText: String,
        targetText: String,
        sourceLanguage: String,
        targetLanguage: String,
        transliteration: String,
        meaning: String,
        source: QTBatchSource
    ) async throws -> QTSnapshot
}
