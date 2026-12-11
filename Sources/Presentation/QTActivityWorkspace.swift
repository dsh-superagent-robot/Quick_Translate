// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit
import StoreKit

struct QTActivityWorkspace: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtTheme: QTThemeManager

    var body: some View {
        ZStack {
            NavigationStack(path: $qtNavigator.qtPath) {
                QTHomeScreen()
                    .navigationDestination(for: QTAppRoute.self) { qtRoute in
                        QTAppRouteView(qtRoute: qtRoute)
                    }
            }
            .toolbar(.hidden, for: .navigationBar)

            if qtNavigator.qtSidebarOpen {
                QTSidebarView()
                    .transition(.opacity)
                    .zIndex(2)
            }

            if let qtToast = qtNavigator.qtToast {
                VStack {
                    Spacer()
                    QTHUDView(qtMessage: qtToast)
                        .padding(.bottom, 48)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .allowsHitTesting(false)
                .zIndex(4)
            }

            if !qtApp.qtIsReady {
                ZStack {
                    QTAppBackground()
                    VStack(spacing: 14) {
                        ProgressView()
                            .tint(qtTheme.qtColor(.qtAirAction))
                        Text("正在准备便捷翻译")
                            .font(.system(size: 15))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    }
                }
                .zIndex(5)
            }
        }
        .preferredColorScheme(qtTheme.qtPreferredColorScheme)
        .tint(qtTheme.qtColor(.qtAirAction))
        .animation(.easeInOut(duration: 0.22), value: qtNavigator.qtSidebarOpen)
        .background(QTOfflineTaskHost())
        .task {
            await qtApp.qtBootstrap()
        }
        .onOpenURL { qtURL in
            _ = qtNavigator.qtHandle(url: qtURL)
        }
        .fullScreenCover(isPresented: $qtNavigator.qtOnboardingPresented) {
            QTOnboardingScreen()
                .environmentObject(qtApp)
                .environmentObject(qtTheme)
                .environmentObject(qtNavigator)
                .environmentObject(qtApp.qtSubscription)
        }
        .fullScreenCover(isPresented: $qtNavigator.qtPaywallPresented) {
            QTPaywallScreen()
                .environmentObject(qtTheme)
                .environmentObject(qtNavigator)
                .environmentObject(qtApp.qtSubscription)
        }
        .alert("提示", isPresented: Binding(
            get: { qtNavigator.qtUnsupportedLinkMessage != nil },
            set: { if !$0 { qtNavigator.qtUnsupportedLinkMessage = nil } }
        )) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(qtNavigator.qtUnsupportedLinkMessage ?? "")
        }
        .onChange(of: qtNavigator.qtShouldRequestReview) { qtValue in
            guard qtValue else { return }
            qtNavigator.qtShouldRequestReview = false
            Self.qtRequestReview()
        }
    }

    private static func qtRequestReview() {
        guard let qtScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) else { return }
        SKStoreReviewController.requestReview(in: qtScene)
    }
}
