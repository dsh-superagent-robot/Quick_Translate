// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI

struct QTSidebarView: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtSubscription: QTSubscriptionManager

    private let qtPrimaryItems: [(String, String, QTAppRoute)] = [
        ("翻译", "character.bubble.fill", .qtTranslate),
        ("相机", "camera.viewfinder", .qtCamera),
        ("语音翻译", "waveform", .qtVoice),
        ("对话翻译", "person.2.wave.2.fill", .qtConversation),
        ("灵犀 AI", "sparkles", .qtChat)
    ]

    private let qtSecondaryItems: [(String, String, QTAppRoute)] = [
        ("历史记录", "clock.arrow.circlepath", .qtHistory),
        ("我的收藏", "star.fill", .qtFavorites),
        ("设置", "gearshape.fill", .qtSettings)
    ]

    var body: some View {
        ZStack(alignment: .leading) {
            Color.black.opacity(0.32)
                .ignoresSafeArea()
                .onTapGesture {
                    qtNavigator.qtSidebarOpen = false
                }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    QTAppLogo(qtSize: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("便捷翻译")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        Text("多模态翻译")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    }
                    Spacer()
                    Button {
                        qtNavigator.qtSidebarOpen = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                            .frame(width: 32, height: 32)
                            .background(qtTheme.qtColor(.qtAirQuaternaryFill))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 18)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 6) {
                        qtSectionLabel("主要功能")
                        ForEach(Array(qtPrimaryItems.enumerated()), id: \.offset) { _, qtItem in
                            qtMenuRow(qtItem.0, qtItem.1, qtItem.2)
                        }
                        qtSectionLabel("我的内容")
                            .padding(.top, 14)
                        ForEach(Array(qtSecondaryItems.enumerated()), id: \.offset) { _, qtItem in
                            qtMenuRow(qtItem.0, qtItem.1, qtItem.2)
                        }
                    }
                    .padding(.horizontal, 14)
                }

                Spacer(minLength: 10)

                Button {
                    qtNavigator.qtSidebarOpen = false
                    qtNavigator.qtShowPaywall()
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "crown.fill")
                                .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
                            Text(qtSubscription.qtIsPro ? "会员已生效" : "升级会员")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        }
                        Text(qtSubscription.qtIsPro ? "感谢你支持便捷翻译" : "解锁无限对话与专业翻译")
                            .font(.system(size: 12))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(
                        LinearGradient(
                            colors: [
                                qtTheme.qtColor(.qtAirStatusWarning).opacity(0.2),
                                qtTheme.qtColor(.qtAirAction).opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)

                Text("版本 \(QTAppConfig.qtVersion)")
                    .font(.system(size: 11))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
            }
            .frame(width: 316)
            .frame(maxHeight: .infinity)
            .background(
                ZStack {
                    qtTheme.qtColor(.qtAirBackgroundSheet)
                    qtTheme.qtBackgroundGradient.opacity(0.9)
                }
                .ignoresSafeArea()
            )
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 28,
                    topTrailingRadius: 28,
                    style: .continuous
                )
            )
            .ignoresSafeArea(edges: .bottom)
            .transition(.move(edge: .leading))
        }
    }

    private func qtSectionLabel(_ qtTitle: String) -> some View {
        Text(qtTitle)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 4)
    }

    private func qtMenuRow(_ qtTitle: String, _ qtIcon: String, _ qtRoute: QTAppRoute) -> some View {
        Button {
            qtNavigator.qtNavigate(qtRoute)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: qtIcon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                    .frame(width: 32, height: 32)
                    .background(qtTheme.qtColor(.qtAirAction).opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                Text(qtTitle)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
            }
            .padding(.horizontal, 12)
            .frame(height: 50)
            .background(
                qtNavigator.qtPath.last == qtRoute
                    ? qtTheme.qtColor(.qtAirAction).opacity(0.1)
                    : Color.clear
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("sidebar.\(qtTitle)")
    }
}
