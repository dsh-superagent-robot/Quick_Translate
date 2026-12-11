// Architecture: EventDrivenState
// Layer: Application
import Foundation

@MainActor
final class QTAnalytics {
    static let shared = QTAnalytics()
    private init() {}

    func qtTrack(_ qtEvent: String, _ qtParameters: [String: Any] = [:]) {
        #if DEBUG
        let qtSuffix = qtParameters.isEmpty ? "" : " \(qtParameters)"
        print("[QT Analytics] \(qtEvent)\(qtSuffix)")
        #endif
    }
}
