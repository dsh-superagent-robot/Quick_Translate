// Architecture: EventDrivenState
// Layer: Application
import Foundation
import UIKit
import SwiftUI

struct QTAppIconOption: Identifiable, Hashable {
    let id: String
    let qtTitle: String
    let qtAssetName: String?
    let qtIsPrimary: Bool

    static let qtAll: [QTAppIconOption] = [
        .init(id: "primary", qtTitle: "默认", qtAssetName: "AppIcon", qtIsPrimary: true),
        .init(id: "QTIconAmber", qtTitle: "琥珀", qtAssetName: "QTIconAmber", qtIsPrimary: false),
        .init(id: "QTIconCoralPink", qtTitle: "珊瑚粉", qtAssetName: "QTIconCoralPink", qtIsPrimary: false),
        .init(id: "QTIconCyan", qtTitle: "青色", qtAssetName: "QTIconCyan", qtIsPrimary: false),
        .init(id: "QTIconDarkGray", qtTitle: "深灰", qtAssetName: "QTIconDarkGray", qtIsPrimary: false),
        .init(id: "QTIconEmerald", qtTitle: "翡翠", qtAssetName: "QTIconEmerald", qtIsPrimary: false),
        .init(id: "QTIconGold", qtTitle: "金色", qtAssetName: "QTIconGold", qtIsPrimary: false),
        .init(id: "QTIconIndigo", qtTitle: "靛蓝", qtAssetName: "QTIconIndigo", qtIsPrimary: false),
        .init(id: "QTIconLavender", qtTitle: "薰衣草", qtAssetName: "QTIconLavender", qtIsPrimary: false),
        .init(id: "QTIconLightGreen", qtTitle: "浅绿", qtAssetName: "QTIconLightGreen", qtIsPrimary: false),
        .init(id: "QTIconLime", qtTitle: "青柠", qtAssetName: "QTIconLime", qtIsPrimary: false),
        .init(id: "QTIconMidnight", qtTitle: "午夜蓝", qtAssetName: "QTIconMidnight", qtIsPrimary: false),
        .init(id: "QTIconPink", qtTitle: "粉色", qtAssetName: "QTIconPink", qtIsPrimary: false),
        .init(id: "QTIconPride", qtTitle: "彩虹", qtAssetName: "QTIconPride", qtIsPrimary: false),
        .init(id: "QTIconPurple", qtTitle: "紫色", qtAssetName: "QTIconPurple", qtIsPrimary: false),
        .init(id: "QTIconRuby", qtTitle: "红宝石", qtAssetName: "QTIconRuby", qtIsPrimary: false),
        .init(id: "QTIconSunset", qtTitle: "日落", qtAssetName: "QTIconSunset", qtIsPrimary: false),
        .init(id: "QTIconTangerine", qtTitle: "橘色", qtAssetName: "QTIconTangerine", qtIsPrimary: false),
        .init(id: "QTIconTrans", qtTitle: "跨性别", qtAssetName: "QTIconTrans", qtIsPrimary: false),
        .init(id: "QTIconTurquoise", qtTitle: "绿松石", qtAssetName: "QTIconTurquoise", qtIsPrimary: false)
    ]
}

@MainActor
final class QTAppIconManager: ObservableObject {
    @Published private(set) var qtCurrentIconID: String
    @Published private(set) var qtIsChanging = false
    @Published var qtErrorMessage: String?

    init() {
        qtCurrentIconID = UIApplication.shared.alternateIconName ?? "primary"
    }

    var qtSupportsAlternateIcons: Bool {
        UIApplication.shared.supportsAlternateIcons
    }

    func qtSelect(_ qtOption: QTAppIconOption) async {
        guard !qtIsChanging, qtOption.id != qtCurrentIconID else { return }
        guard qtSupportsAlternateIcons else {
            qtErrorMessage = "当前设备不支持更换应用图标"
            return
        }
        qtIsChanging = true
        qtErrorMessage = nil
        defer { qtIsChanging = false }
        do {
            try await withCheckedThrowingContinuation { (qtContinuation: CheckedContinuation<Void, Error>) in
                let qtIconName = qtOption.qtIsPrimary ? nil : qtOption.id
                UIApplication.shared.setAlternateIconName(qtIconName) { qtError in
                    if let qtError {
                        qtContinuation.resume(throwing: qtError)
                    } else {
                        qtContinuation.resume()
                    }
                }
            }
            qtCurrentIconID = qtOption.id
        } catch {
            qtErrorMessage = "更换图标失败：\(QTLocalizedErrors.qtMessage(error))"
        }
    }
}

struct QTAppIconPickerScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @StateObject private var qtIcons = QTAppIconManager()

    private let qtColumns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        QTScreen(qtTitle: "更换 App 图标", qtSubtitle: "选择喜欢的颜色风格") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let qtError = qtIcons.qtErrorMessage {
                        Text(qtError)
                            .font(.system(size: 12))
                            .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(qtTheme.qtColor(.qtAirStatusError).opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    LazyVGrid(columns: qtColumns, spacing: 16) {
                        ForEach(QTAppIconOption.qtAll) { qtOption in
                            Button {
                                Task { await qtIcons.qtSelect(qtOption) }
                            } label: {
                                VStack(spacing: 8) {
                                    ZStack(alignment: .bottomTrailing) {
                                        qtIconImage(qtOption)
                                            .frame(width: 76, height: 76)
                                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                    .stroke(qtTheme.qtColor(.qtAirSeparator).opacity(0.35), lineWidth: 0.5)
                                            )
                                        if qtIcons.qtCurrentIconID == qtOption.id {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 20))
                                                .foregroundStyle(.white, qtTheme.qtColor(.qtAirAction))
                                                .offset(x: 5, y: 5)
                                        }
                                    }
                                    Text(qtOption.qtTitle)
                                        .font(.system(size: 12, weight: qtIcons.qtCurrentIconID == qtOption.id ? .semibold : .regular))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(qtIcons.qtIsChanging)
                        }
                    }
                    Text("图标更换后立即生效，不会影响已保存的翻译记录。")
                        .font(.system(size: 11))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .padding(.top, 4)
                }
                .padding(16)
            }
        }
        .overlay {
            if qtIcons.qtIsChanging {
                QTHUDView(qtMessage: "正在更换图标…")
            }
        }
    }

    @ViewBuilder
    private func qtIconImage(_ qtOption: QTAppIconOption) -> some View {
        if let qtAsset = qtOption.qtAssetName, let qtImage = UIImage(named: qtAsset) {
            Image(uiImage: qtImage)
                .resizable()
                .scaledToFill()
        } else {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(qtTheme.qtColor(.qtAirAction).opacity(0.2))
                .overlay(Image(systemName: "app.fill").foregroundStyle(qtTheme.qtColor(.qtAirAction)))
        }
    }
}
