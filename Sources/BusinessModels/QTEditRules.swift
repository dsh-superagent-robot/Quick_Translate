// Architecture: EventDrivenState
// Layer: Domain
import Foundation

enum QTEditRules {
    static func qtValidate(_ qtSnapshot: QTSnapshot) throws {
        guard qtSnapshot.qtRevision >= 0 else { throw QTAppError.qtCorruptData }
        guard Set(qtSnapshot.qtRecords.map(\.id)).count == qtSnapshot.qtRecords.count else {
            throw QTAppError.qtDuplicateID
        }
        guard qtSnapshot.qtRecords.allSatisfy({
            !$0.sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            !$0.targetText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) else {
            throw QTAppError.qtEmptyText
        }
    }

    static func qtApply(_ qtChange: QTChange, qtTo qtSource: QTSnapshot) throws -> QTSnapshot {
        try qtValidate(qtSource)
        var qtNext = qtSource
        switch qtChange {
        case .qtSave(var qtRecord):
            qtRecord.sourceText = qtRecord.sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
            qtRecord.targetText = qtRecord.targetText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !qtRecord.sourceText.isEmpty, !qtRecord.targetText.isEmpty else {
                throw QTAppError.qtEmptyText
            }
            if let qtIndex = qtNext.qtRecords.firstIndex(where: { $0.id == qtRecord.id }) {
                qtNext.qtRecords[qtIndex] = qtRecord
            } else {
                qtNext.qtRecords.append(qtRecord)
            }
        case .qtDelete(let qtId):
            guard qtNext.qtRecords.contains(where: { $0.id == qtId }) else {
                throw QTAppError.qtNotFound
            }
            qtNext.qtRecords.removeAll { $0.id == qtId }
        case .qtSetFavorite(let qtId, let qtValue):
            guard let qtIndex = qtNext.qtRecords.firstIndex(where: { $0.id == qtId }) else {
                throw QTAppError.qtNotFound
            }
            qtNext.qtRecords[qtIndex].isFavorite = qtValue
        case .qtClearHistory:
            qtNext.qtRecords.removeAll()
        case .qtClearFavorites:
            for qtIndex in qtNext.qtRecords.indices {
                qtNext.qtRecords[qtIndex].isFavorite = false
            }
        }
        return qtNext
    }
}
