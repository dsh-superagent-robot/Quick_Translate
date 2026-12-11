// Architecture: EventDrivenState
// Layer: DesignSystem
import SwiftUI
import UIKit

enum QTSemanticColor: Int, CaseIterable, Sendable {
    case qtAirAction = 0
    case qtAirActionBlue
    case qtAirActionGreen
    case qtAirActionIndigo
    case qtAirActionOrange
    case qtAirActionPurple
    case qtAirActionRed
    case qtAirLabelDisabled
    case qtAirLabelSecondary
    case qtAirBackground
    case qtAirBackgroundQuaternary
    case qtAirBackgroundSecondary
    case qtAirBackgroundTertiary
    case qtAirBgStop1
    case qtAirBgStop2
    case qtAirPrimaryFill
    case qtAirQuaternaryFill
    case qtAirSecondaryFill
    case qtAirSegmentedSelection
    case qtAirTertiaryFill
    case qtAirForegroundLabel
    case qtAirLabel
    case qtAirLabelQuaternary
    case qtAirLabelTertiary
    case qtAirOverlay
    case qtAirSeparator
    case qtAirSeparatorNonOpaque
    case qtAirStatusError
    case qtAirStatusInfo
    case qtAirStatusSuccess
    case qtAirStatusWarning
    case qtAirContextMenuBackground
    case qtAirAccentBrand
    case qtAirActionBlue20
    case qtAirBackgroundPure
    case qtAirBackgroundSheet
    case qtAirSelectedTabLabel
}

enum QTThemeID: String, CaseIterable, Identifiable, Sendable {
    case qtDefault
    case qtTangerine

    var id: String { rawValue }

    var qtTitle: String {
        switch self {
        case .qtDefault: "经典蓝"
        case .qtTangerine: "蜜橘橙"
        }
    }

    var qtSubtitle: String {
        switch self {
        case .qtDefault: "清晰、专注的默认主题"
        case .qtTangerine: "温暖、明快的橙色主题"
        }
    }
}

enum QTAppearanceMode: String, CaseIterable, Identifiable, Sendable {
    case qtSystem
    case qtLight
    case qtDark

    var id: String { rawValue }

    var qtTitle: String {
        switch self {
        case .qtSystem: "跟随系统"
        case .qtLight: "浅色"
        case .qtDark: "深色"
        }
    }

    var qtColorScheme: ColorScheme? {
        switch self {
        case .qtSystem: nil
        case .qtLight: .light
        case .qtDark: .dark
        }
    }
}

enum QTColorPalette {
    struct Spec: Sendable {
        let qtLight: String
        let qtDark: String
        let qtNewLight: String
        let qtNewDark: String
    }

    static func qtSpec(_ qtColor: QTSemanticColor) -> Spec {
        switch qtColor {
        case .qtAirAction: return Spec(qtLight: "#0088FF", qtDark: "#0091FF", qtNewLight: "#007AFF", qtNewDark: "#0A84FF")
        case .qtAirActionBlue: return Spec(qtLight: "#0088FF", qtDark: "#0091FF", qtNewLight: "#007AFF", qtNewDark: "#0A84FF")
        case .qtAirActionGreen: return Spec(qtLight: "#34C759", qtDark: "#30D158", qtNewLight: "#34C759", qtNewDark: "#30D158")
        case .qtAirActionIndigo: return Spec(qtLight: "#6155F5", qtDark: "#6B5DFF", qtNewLight: "#6155F5", qtNewDark: "#6B5DFF")
        case .qtAirActionOrange: return Spec(qtLight: "#FF8D28", qtDark: "#FF9230", qtNewLight: "#FF9500", qtNewDark: "#FF9F0A")
        case .qtAirActionPurple: return Spec(qtLight: "#CB30E0", qtDark: "#DB34F2", qtNewLight: "#AF52DE", qtNewDark: "#BF5AF2")
        case .qtAirActionRed: return Spec(qtLight: "#FF383C", qtDark: "#FF4245", qtNewLight: "#FF3B30", qtNewDark: "#FF453A")
        case .qtAirLabelDisabled: return Spec(qtLight: "#0088FF", qtDark: "#0091FF", qtNewLight: "#007AFF", qtNewDark: "#0A84FF")
        case .qtAirLabelSecondary: return Spec(qtLight: "#3C3C432E", qtDark: "#EBEBF50F", qtNewLight: "#3C3C432E", qtNewDark: "#EBEBF50F")
        case .qtAirBackground: return Spec(qtLight: "#F2F2F7", qtDark: "#0091FF", qtNewLight: "#F2F2F7", qtNewDark: "#0A84FF")
        case .qtAirBackgroundQuaternary: return Spec(qtLight: "#FFFFFF", qtDark: "#FFFFFF2E", qtNewLight: "#FFFFFF", qtNewDark: "#FFFFFF2E")
        case .qtAirBackgroundSecondary: return Spec(qtLight: "#FFFFFF", qtDark: "#FFFFFF14", qtNewLight: "#FFFFFF", qtNewDark: "#FFFFFF14")
        case .qtAirBackgroundTertiary: return Spec(qtLight: "#F2F2F7", qtDark: "#FFFFFF1F", qtNewLight: "#F2F2F7", qtNewDark: "#FFFFFF1F")
        case .qtAirBgStop1: return Spec(qtLight: "#FBFAFA", qtDark: "#0D2034", qtNewLight: "#FBFAFA", qtNewDark: "#0D2034")
        case .qtAirBgStop2: return Spec(qtLight: "#EFEFEF", qtDark: "#0D2034", qtNewLight: "#EFEFEF", qtNewDark: "#0D2034")
        case .qtAirPrimaryFill: return Spec(qtLight: "#787878", qtDark: "#FFFFFF47", qtNewLight: "#787880", qtNewDark: "#FFFFFF47")
        case .qtAirQuaternaryFill: return Spec(qtLight: "#78787814", qtDark: "#FFFFFF0F", qtNewLight: "#78787814", qtNewDark: "#FFFFFF0F")
        case .qtAirSecondaryFill: return Spec(qtLight: "#78787829", qtDark: "#FFFFFF0F", qtNewLight: "#78788014", qtNewDark: "#FFFFFF0F")
        case .qtAirSegmentedSelection: return Spec(qtLight: "#E5E5EA", qtDark: "#6C6C71", qtNewLight: "#E5E5EA", qtNewDark: "#6C6C71")
        case .qtAirTertiaryFill: return Spec(qtLight: "#7676801F", qtDark: "#FFFFFF", qtNewLight: "#7878801F", qtNewDark: "#FFFFFF")
        case .qtAirForegroundLabel: return Spec(qtLight: "#FFFFFF", qtDark: "#FFFFFF", qtNewLight: "#FFFFFF", qtNewDark: "#FFFFFF")
        case .qtAirLabel: return Spec(qtLight: "#FFFFFF", qtDark: "#FFFFFF", qtNewLight: "#FFFFFF", qtNewDark: "#FFFFFF")
        case .qtAirLabelQuaternary: return Spec(qtLight: "#3C3C432E", qtDark: "#EBEBF50F", qtNewLight: "#3C3C432E", qtNewDark: "#EBEBF50F")
        case .qtAirLabelTertiary: return Spec(qtLight: "#3C3C432E", qtDark: "#EBEBF50F", qtNewLight: "#3C3C432E", qtNewDark: "#EBEBF50F")
        case .qtAirOverlay: return Spec(qtLight: "#29293A3B", qtDark: "#1212128F", qtNewLight: "#FFFFFF2E", qtNewDark: "#EBEBF50F")
        case .qtAirSeparator: return Spec(qtLight: "#C6C6C8", qtDark: "#FFFFFF8F", qtNewLight: "#C6C6C8", qtNewDark: "#FFFFFF0F")
        case .qtAirSeparatorNonOpaque: return Spec(qtLight: "#FFFFFF", qtDark: "#FFFFFF2B", qtNewLight: "#5454564D", qtNewDark: "#5454560F")
        case .qtAirStatusError: return Spec(qtLight: "#FF383C", qtDark: "#FF4245", qtNewLight: "#FF3B30", qtNewDark: "#FF453A")
        case .qtAirStatusInfo: return Spec(qtLight: "#0088FF", qtDark: "#0091FF", qtNewLight: "#007AFF", qtNewDark: "#0A84FF")
        case .qtAirStatusSuccess: return Spec(qtLight: "#34C759", qtDark: "#30D158", qtNewLight: "#34C759", qtNewDark: "#30D158")
        case .qtAirStatusWarning: return Spec(qtLight: "#FFCC00", qtDark: "#FFD600", qtNewLight: "#FFCC00", qtNewDark: "#FFD60A")
        case .qtAirContextMenuBackground: return Spec(qtLight: "#F3F3F3E6", qtDark: "#F3F3F3E6", qtNewLight: "#505050E6", qtNewDark: "#505050E6")
        case .qtAirAccentBrand: return Spec(qtLight: "#0088FF", qtDark: "#0091FF", qtNewLight: "#007AFF", qtNewDark: "#0A84FF")
        case .qtAirActionBlue20: return Spec(qtLight: "#0088FF33", qtDark: "#0091FF33", qtNewLight: "#007AFF33", qtNewDark: "#0A84FF33")
        case .qtAirBackgroundPure: return Spec(qtLight: "#FFFFFF", qtDark: "#1C1C1E", qtNewLight: "#FFFFFF", qtNewDark: "#1C1C1E")
        case .qtAirBackgroundSheet: return Spec(qtLight: "#F2F2F7", qtDark: "#1C1C1E", qtNewLight: "#F2F2F7", qtNewDark: "#1C1C1E")
        case .qtAirSelectedTabLabel: return Spec(qtLight: "#0088FF", qtDark: "#0088FF", qtNewLight: "#0088FF", qtNewDark: "#FFFFFF")
        }
    }

    static func qtResolved(
        qtTheme: QTThemeID,
        qtDark: Bool,
        qtNewOS: Bool,
        qtColor: QTSemanticColor
    ) -> UIColor {
        var qtHex: String
        let qtBase = qtSpec(qtColor)
        if qtDark {
            qtHex = qtNewOS ? qtBase.qtNewDark : qtBase.qtDark
        } else {
            qtHex = qtNewOS ? qtBase.qtNewLight : qtBase.qtLight
        }
        if qtTheme == .qtTangerine {
            switch qtColor {
            case .qtAirAction, .qtAirLabelDisabled, .qtAirAccentBrand:
                qtHex = qtDark ? "#FF9230" : "#FF8D28"
            case .qtAirSelectedTabLabel:
                qtHex = qtDark ? "#FF9230" : "#FF8D28"
            case .qtAirBackground:
                qtHex = qtDark ? "#341F0D" : "#FAF0E8"
            case .qtAirBgStop1:
                qtHex = qtDark ? "#341F0D" : "#FAF0E8"
            case .qtAirBgStop2:
                qtHex = qtDark ? "#120802" : "#FAF7F5"
            default:
                break
            }
        }
        return UIColor.qtColor(hex: qtHex)
    }
}

extension UIColor {
    static func qtColor(hex: String) -> UIColor {
        let qtTrimmed = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
            .uppercased()
        var qtValue: UInt64 = 0
        Scanner(string: qtTrimmed).scanHexInt64(&qtValue)
        let qtR: CGFloat
        let qtG: CGFloat
        let qtB: CGFloat
        let qtA: CGFloat
        switch qtTrimmed.count {
        case 8:
            qtR = CGFloat((qtValue >> 24) & 0xFF) / 255
            qtG = CGFloat((qtValue >> 16) & 0xFF) / 255
            qtB = CGFloat((qtValue >> 8) & 0xFF) / 255
            qtA = CGFloat(qtValue & 0xFF) / 255
        case 6:
            qtR = CGFloat((qtValue >> 16) & 0xFF) / 255
            qtG = CGFloat((qtValue >> 8) & 0xFF) / 255
            qtB = CGFloat(qtValue & 0xFF) / 255
            qtA = 1
        default:
            return .clear
        }
        return UIColor(red: qtR, green: qtG, blue: qtB, alpha: qtA)
    }
}

@MainActor
final class QTThemeManager: ObservableObject {
    @Published private(set) var qtTheme: QTThemeID
    @Published private(set) var qtAppearance: QTAppearanceMode

    private let qtThemeKey = "qt.theme.id"
    private let qtAppearanceKey = "qt.theme.appearance"

    init() {
        let qtSavedTheme = UserDefaults.standard.string(forKey: qtThemeKey)
        self.qtTheme = QTThemeID(rawValue: qtSavedTheme ?? "") ?? .qtDefault
        let qtSavedAppearance = UserDefaults.standard.string(forKey: qtAppearanceKey)
        self.qtAppearance = QTAppearanceMode(rawValue: qtSavedAppearance ?? "") ?? .qtSystem
    }

    var qtPreferredColorScheme: ColorScheme? { qtAppearance.qtColorScheme }

    var qtIsNewOS: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(
            OperatingSystemVersion(majorVersion: 26, minorVersion: 0, patchVersion: 0)
        )
    }

    func qtSetTheme(_ qtTheme: QTThemeID) {
        guard self.qtTheme != qtTheme else { return }
        self.qtTheme = qtTheme
        UserDefaults.standard.set(qtTheme.rawValue, forKey: qtThemeKey)
        objectWillChange.send()
    }

    func qtSetAppearance(_ qtAppearance: QTAppearanceMode) {
        guard self.qtAppearance != qtAppearance else { return }
        self.qtAppearance = qtAppearance
        UserDefaults.standard.set(qtAppearance.rawValue, forKey: qtAppearanceKey)
    }

    func qtUIColor(_ qtColor: QTSemanticColor) -> UIColor {
        let qtTheme = self.qtTheme
        let qtNewOS = self.qtIsNewOS
        return UIColor { qtTraits in
            QTColorPalette.qtResolved(
                qtTheme: qtTheme,
                qtDark: qtTraits.userInterfaceStyle == .dark,
                qtNewOS: qtNewOS,
                qtColor: qtColor
            )
        }
    }

    func qtColor(_ qtColor: QTSemanticColor) -> Color {
        Color(uiColor: qtUIColor(qtColor))
    }

    var qtBackgroundGradient: LinearGradient {
        LinearGradient(
            colors: [qtColor(.qtAirBgStop1), qtColor(.qtAirBgStop2)],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
