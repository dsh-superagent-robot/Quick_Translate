// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI

enum QTLanguagePickerMode: Hashable {
    case qtSource
    case qtTarget
}

enum QTAppRoute: Hashable {
    case qtTranslate
    case qtCamera
    case qtChat
    case qtVoice
    case qtConversation
    case qtHistory
    case qtFavorites
    case qtSettings
    case qtLanguagePicker(QTLanguagePickerMode)
    case qtModelPicker
    case qtWritingTools
    case qtExpandedTranslation(UUID)
    case qtReadingMode(UUID)
    case qtThemePicker
    case qtAppIconPicker
    case qtSiriGuide
    case qtKeyboardGuide
    case qtOfflinePacks
    case qtAbout
    case qtMoreSettings
    case qtPrivacySettings
    case qtTermsPrivacy
    case qtDeviceInfo
}

@MainActor
final class QTNavigator: ObservableObject {
    @Published var qtPath: [QTAppRoute] = []
    @Published var qtSidebarOpen = false
    @Published var qtPaywallPresented = false
    @Published var qtOnboardingPresented = false
    @Published var qtToast: String?
    @Published var qtUnsupportedLinkMessage: String?
    @Published var qtShouldRequestReview = false

    func qtPush(_ qtRoute: QTAppRoute) {
        qtSidebarOpen = false
        qtPath.append(qtRoute)
    }

    func qtNavigate(_ qtRoute: QTAppRoute) {
        qtSidebarOpen = false
        qtPath = [qtRoute]
    }

    func qtHome() {
        qtSidebarOpen = false
        qtPath.removeAll()
    }

    func qtPop() {
        guard !qtPath.isEmpty else { return }
        qtPath.removeLast()
    }

    func qtShowPaywall() {
        qtSidebarOpen = false
        qtPaywallPresented = true
    }

    func qtShowOnboarding() {
        qtOnboardingPresented = true
    }

    func qtShowToast(_ qtMessage: String) {
        qtToast = qtMessage
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            if qtToast == qtMessage { qtToast = nil }
        }
    }

    @discardableResult
    func qtHandle(url: URL) -> Bool {
        guard url.scheme?.lowercased() == QTAppConfig.qtDeepLinkScheme else { return false }
        let qtHost = (url.host ?? "").lowercased()
        let qtPath = url.pathComponents.filter { $0 != "/" }
        switch qtHost {
        case "home":
            qtHome()
        case "translate":
            qtNavigate(.qtTranslate)
        case "camera":
            qtNavigate(.qtCamera)
        case "speech":
            qtNavigate(.qtVoice)
        case "conversation":
            qtNavigate(.qtConversation)
        case "favorites":
            qtNavigate(.qtFavorites)
        case "history", "translation":
            qtNavigate(.qtHistory)
        case "settings":
            qtNavigate(.qtSettings)
        case "keyboard":
            if qtPath.first == "settings", qtPath.last == "fullaccess" {
                qtNavigate(.qtKeyboardGuide)
            } else {
                qtNavigate(.qtKeyboardGuide)
            }
        case "keyboardpaywall":
            qtShowPaywall()
        case "openrateapp":
            qtShouldRequestReview = true
        default:
            qtUnsupportedLinkMessage = "该链接暂不支持"
            return false
        }
        return true
    }
}

struct QTAppRouteView: View {
    let qtRoute: QTAppRoute

    var body: some View {
        switch qtRoute {
        case .qtTranslate:
            QTTranslateScreen()
        case .qtCamera:
            QTCameraScreen()
        case .qtChat:
            QTChatScreen()
        case .qtVoice:
            QTVoiceScreen()
        case .qtConversation:
            QTConversationScreen()
        case .qtHistory:
            QTHistoryScreen(qtInitialTab: .qtHistory)
        case .qtFavorites:
            QTHistoryScreen(qtInitialTab: .qtFavorites)
        case .qtSettings:
            QTSettingsScreen()
        case .qtLanguagePicker(let qtMode):
            QTLanguagePickerScreen(qtMode: qtMode)
        case .qtModelPicker:
            QTModelPickerScreen()
        case .qtWritingTools:
            QTWritingToolsScreen()
        case .qtExpandedTranslation(let qtID):
            QTExpandedTranslationScreen(qtRecordID: qtID)
        case .qtReadingMode(let qtID):
            QTReadingModeScreen(qtRecordID: qtID)
        case .qtThemePicker:
            QTThemePickerScreen()
        case .qtAppIconPicker:
            QTAppIconPickerScreen()
        case .qtSiriGuide:
            QTSiriGuideScreen()
        case .qtKeyboardGuide:
            QTKeyboardGuideScreen()
        case .qtOfflinePacks:
            QTOfflinePacksScreen()
        case .qtAbout:
            QTAboutScreen()
        case .qtMoreSettings:
            QTMoreSettingsScreen()
        case .qtPrivacySettings:
            QTPrivacySettingsScreen()
        case .qtTermsPrivacy:
            QTTermsPrivacyScreen()
        case .qtDeviceInfo:
            QTDeviceInfoScreen()
        }
    }
}
