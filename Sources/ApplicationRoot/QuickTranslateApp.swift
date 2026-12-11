// Architecture: EventDrivenState
// Layer: Application
import SwiftUI

@main
struct QuickTranslateApp: App {
    @StateObject private var qtApp = QTAppContext()
    @Environment(\.scenePhase) private var qtScenePhase

    var body: some Scene {
        WindowGroup {
            QTActivityWorkspace()
                .environmentObject(qtApp)
                .environmentObject(qtApp.qtTheme)
                .environmentObject(qtApp.qtSettings)
                .environmentObject(qtApp.qtNavigator)
                .environmentObject(qtApp.qtSubscription)
                .environmentObject(qtApp.qtOffline)
                .environmentObject(qtApp.qtSpeechModels)
                .environmentObject(qtApp.qtNetwork)
                .environmentObject(qtApp.qtQuota)
                .task {
                    qtApp.qtSpeechModels.qtUpdateScenePhase(active: qtScenePhase == .active)
                }
                .onChange(of: qtScenePhase) { qtPhase in
                    qtApp.qtSpeechModels.qtUpdateScenePhase(active: qtPhase == .active)
                }
        }
    }
}
