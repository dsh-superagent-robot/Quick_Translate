// Architecture: EventDrivenState
// Layer: Domain
import Foundation

enum QTEventProjection {
    static func qtRebuild(_ qtEvents: [QTDomainEvent]) throws -> [QTTranslationRecord] {
        var qtState = QTSnapshot()
        for qtEvent in qtEvents {
            qtState = try QTEditRules.qtApply(qtEvent.qtChange, qtTo: qtState)
        }
        return qtState.qtRecords
    }
}
