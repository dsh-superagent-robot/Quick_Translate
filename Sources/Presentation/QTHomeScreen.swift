// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI

struct QTHomeScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtSubscription: QTSubscriptionManager

    var body: some View {
        ZStack {
            QTAppBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    qtTopBar
                    qtGreeting
                    qtHeroCard
                    qtFeatureGrid
                    qtAICard
                    if qtSettings.qtShowsRecents, !qtApp.qtHistory.isEmpty {
                        qtRecentSection
                    }
                    if !qtSubscription.qtIsPro {
                        qtMembershipBanner
                    }
                    Text("便捷翻译 · 让语言不再有边界")
                        .font(.system(size: 12))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .padding(.top, 6)
                        .padding(.bottom, 28)
                }
                .padding(.horizontal, 16)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var qtTopBar: some View {
        HStack(spacing: 10) {
            Button {
                qtNavigator.qtSidebarOpen = true
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .frame(width: 44, height: 44)
                    .background(qtTheme.qtColor(.qtAirBackgroundSecondary))
                    .clipShape(Circle())
            }
            .accessibilityIdentifier("home.menu")
            .accessibilityLabel("打开菜单")

            HStack(spacing: 8) {
                QTAppLogo(qtSize: 30)
                Text("便捷翻译")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            }
            Spacer()
            if qtSubscription.qtIsPro {
                QTPillLabel(qtText: "会员", qtColor: qtTheme.qtColor(.qtAirActionPurple))
            }
            Button {
                qtNavigator.qtNavigate(.qtSettings)
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .frame(width: 44, height: 44)
                    .background(qtTheme.qtColor(.qtAirBackgroundSecondary))
                    .clipShape(Circle())
            }
            .accessibilityIdentifier("home.settings")
            .accessibilityLabel("设置")
        }
        .padding(.top, 4)
    }

    private var qtGreeting: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("你好，欢迎回来")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            Text("今天想翻译什么？")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
    }

    private var qtHeroCard: some View {
        Button {
            qtNavigator.qtNavigate(.qtTranslate)
        } label: {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Image(systemName: "text.bubble.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    Text("文本翻译")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                }
                Text("输入文字，即刻获得自然译文")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                HStack(spacing: 8) {
                    Text(qtSettings.qtSourceLanguage.qtChineseName)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                    Text(qtSettings.qtTargetLanguage.qtChineseName)
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(.white.opacity(0.18))
                .clipShape(Capsule())
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [
                        qtTheme.qtColor(.qtAirAction),
                        qtTheme.qtColor(.qtAirActionIndigo)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(alignment: .bottomTrailing) {
                Circle()
                    .fill(.white.opacity(0.1))
                    .frame(width: 150, height: 150)
                    .offset(x: 45, y: 55)
                    .clipped()
            }
            .clipped()
            .shadow(color: qtTheme.qtColor(.qtAirAction).opacity(0.3), radius: 20, y: 10)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.translate")
    }

    private var qtFeatureGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            QTHomeFeatureCard(
                qtTitle: "拍照翻译",
                qtSubtitle: "识别图片中的文字",
                qtIcon: "camera.viewfinder",
                qtColor: qtTheme.qtColor(.qtAirActionGreen),
                qtIdentifier: "home.camera"
            ) {
                qtNavigator.qtNavigate(.qtCamera)
            }
            QTHomeFeatureCard(
                qtTitle: "语音翻译",
                qtSubtitle: "开口即译，自然表达",
                qtIcon: "waveform",
                qtColor: qtTheme.qtColor(.qtAirActionOrange),
                qtIdentifier: "home.voice"
            ) {
                qtNavigator.qtNavigate(.qtVoice)
            }
            QTHomeFeatureCard(
                qtTitle: "对话翻译",
                qtSubtitle: "面对面交流无障碍",
                qtIcon: "person.2.wave.2.fill",
                qtColor: qtTheme.qtColor(.qtAirActionBlue),
                qtIdentifier: "home.conversation"
            ) {
                qtNavigator.qtNavigate(.qtConversation)
            }
            QTHomeFeatureCard(
                qtTitle: "历史记录",
                qtSubtitle: "找回每一次翻译",
                qtIcon: "clock.arrow.circlepath",
                qtColor: qtTheme.qtColor(.qtAirActionRed),
                qtIdentifier: "home.history"
            ) {
                qtNavigator.qtNavigate(.qtHistory)
            }
        }
    }

    private var qtAICard: some View {
        Button {
            qtNavigator.qtNavigate(.qtChat)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    qtTheme.qtColor(.qtAirActionPurple),
                                    qtTheme.qtColor(.qtAirActionBlue)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 54, height: 54)
                    Image(systemName: "sparkles")
                        .font(.system(size: 23, weight: .semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("灵犀 AI")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        QTPillLabel(qtText: "AI", qtColor: qtTheme.qtColor(.qtAirActionPurple))
                    }
                    Text("提问、润色、解释，一站式语言助手")
                        .font(.system(size: 13))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            }
            .padding(16)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(qtTheme.qtColor(.qtAirSeparator).opacity(0.5), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.chat")
    }

    private var qtRecentSection: some View {
        VStack(spacing: 10) {
            QTSectionHeader(qtTitle: "最近翻译", qtActionTitle: "查看全部") {
                qtNavigator.qtNavigate(.qtHistory)
            }
            VStack(spacing: 0) {
                ForEach(Array(qtApp.qtHistory.prefix(3).enumerated()), id: \.element.id) { qtIndex, qtRecord in
                    Button {
                        qtNavigator.qtPush(.qtReadingMode(qtRecord.id))
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 6) {
                                    Text(qtRecord.qtLanguagePairTitle)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                    if qtRecord.isFavorite {
                                        Image(systemName: "star.fill")
                                            .font(.system(size: 10))
                                            .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
                                    }
                                }
                                Text(qtRecord.sourceText)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                    .lineLimit(1)
                                Text(qtRecord.targetText)
                                    .font(.system(size: 14))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 4)
                    }
                    .buttonStyle(.plain)
                    if qtIndex < min(3, qtApp.qtHistory.count) - 1 {
                        Divider()
                            .overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.4))
                    }
                }
            }
            .padding(.horizontal, 12)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private var qtMembershipBanner: some View {
        Button {
            qtNavigator.qtShowPaywall()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
                VStack(alignment: .leading, spacing: 3) {
                    Text("解锁便捷翻译会员")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    Text("无限对话、专业模型与更多 AI 能力")
                        .font(.system(size: 12))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                }
                Spacer()
                Text("了解详情")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
            }
            .padding(16)
            .background(
                LinearGradient(
                    colors: [
                        qtTheme.qtColor(.qtAirStatusWarning).opacity(0.16),
                        qtTheme.qtColor(.qtAirAction).opacity(0.1)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct QTHomeFeatureCard: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtTitle: String
    let qtSubtitle: String
    let qtIcon: String
    let qtColor: Color
    let qtIdentifier: String
    let qtAction: () -> Void

    var body: some View {
        Button(action: qtAction) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: qtIcon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(qtColor)
                    .frame(width: 42, height: 42)
                    .background(qtColor.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(qtTitle)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    Text(qtSubtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 128, alignment: .topLeading)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(qtTheme.qtColor(.qtAirSeparator).opacity(0.45), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(qtIdentifier)
    }
}

struct QTAppLogo: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    var qtSize: CGFloat = 56

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: qtSize * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [qtTheme.qtColor(.qtAirAction), qtTheme.qtColor(.qtAirActionIndigo)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: qtSize, height: qtSize)
            Text("译")
                .font(.system(size: qtSize * 0.48, weight: .bold))
                .foregroundStyle(.white)
        }
    }
}
