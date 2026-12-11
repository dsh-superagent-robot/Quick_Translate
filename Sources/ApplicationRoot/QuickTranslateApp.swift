// Architecture: EventDrivenState
// Layer: Application
import SwiftUI

@main
struct QuickTranslateApp: App {
    @StateObject private var qtApp = QTAppContext()

    var body: some Scene {
        WindowGroup {
            QTActivityWorkspace()
                .environmentObject(qtApp)
                .environmentObject(qtApp.qtTheme)
                .environmentObject(qtApp.qtSettings)
                .environmentObject(qtApp.qtNavigator)
                .environmentObject(qtApp.qtSubscription)
                .environmentObject(qtApp.qtOffline)
                .environmentObject(qtApp.qtNetwork)
                .environmentObject(qtApp.qtQuota)
        }
    }
}
