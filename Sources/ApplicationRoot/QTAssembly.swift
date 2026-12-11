// Architecture: EventDrivenState
// Layer: Application
import Foundation

enum QTAssembly {
    static func qtMakeFeature(qtUrl: URL) throws -> any QTFeatureAPI {
        QTFeature(qtRepository: QTFileStorage(qtUrl: qtUrl))
    }

    static func qtMakeFeature(qtRepository: any QTRepository) -> any QTFeatureAPI {
        QTFeature(qtRepository: qtRepository)
    }

    static func qtApplicationSupportFile(qtName: String) throws -> URL {
        let qtSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let qtIdentity = Bundle.main.bundleIdentifier ?? "QuickTranslate"
        let qtFolder = qtSupport.appendingPathComponent(qtIdentity, isDirectory: true)
        try FileManager.default.createDirectory(at: qtFolder, withIntermediateDirectories: true)
        return qtFolder.appendingPathComponent(qtName)
    }
}
