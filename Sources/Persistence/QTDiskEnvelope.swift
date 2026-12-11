// Architecture: EventDrivenState
// Layer: Data
import Foundation

struct QTDiskEnvelope: Codable, Sendable {
    let qtSchemaVersion: Int
    let qtSnapshot: QTSnapshot

    private enum CodingKeys: String, CodingKey {
        case qtSchemaVersion = "schemaVersion"
        case qtSnapshot = "snapshot"
    }
}
