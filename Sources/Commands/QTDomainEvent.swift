// Architecture: EventDrivenState
// Layer: Domain
import Foundation

struct QTDomainEvent: Codable, Equatable, Sendable {
    let qtId: UUID
    let qtChange: QTChange
    let qtDate: Date

    private enum CodingKeys: String, CodingKey {
        case qtId = "id"
        case qtChange = "change"
        case qtDate = "date"
    }

    init(qtId: UUID = UUID(), qtChange: QTChange, qtDate: Date = Date()) {
        self.qtId = qtId
        self.qtChange = qtChange
        self.qtDate = qtDate
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        qtId = try container.decode(UUID.self, forKey: .qtId)
        qtChange = try container.decode(QTChange.self, forKey: .qtChange)
        qtDate = try container.decodeIfPresent(Date.self, forKey: .qtDate) ?? Date()
    }
}
