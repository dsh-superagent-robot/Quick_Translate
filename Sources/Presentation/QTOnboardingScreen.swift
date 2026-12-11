// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI

struct QTOnboardingScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator
    @Environment(\.dismiss) private var qtDismiss

    @State private var qtPage = 0

    var body: some View {
        ZStack {
            qtTheme.qtBackgroundGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    if qtPage < 2 {
                        Button("跳过") { qtFinish() }
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    }
                    Spacer()
                    Button {
                        qtFinish()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                            .frame(width: 34, height: 34)
                            .background(qtTheme.qtColor(.qtAirQuaternaryFill))
                            .clipShape(Circle())
                    }
                    .accessibilityIdentifier("onboarding.close")
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)

                TabView(selection: $qtPage) {
                    qtWelcomePage.tag(0)
                    qtFeaturePage.tag(1)
                    qtSubscriptionPage.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                HStack(spacing: 7) {
                    ForEach(0..<3, id: \.self) { qtIndex in
                        Capsule()
                            .fill(
                                qtIndex == qtPage
                                    ? qtTheme.qtColor(.qtAirAction)
                                    : qtTheme.qtColor(.qtAirLabelQuaternary)
                            )
                            .frame(width: qtIndex == qtPage ? 20 : 7, height: 7)
                            .animation(.easeInOut(duration: 0.2), value: qtPage)
                    }
                }
                .padding(.bottom, 16)
            }
        }
        .onAppear {
            if qtSettings.qtHasCompletedOnboarding, ProcessInfo.processInfo.arguments.contains("-qt-ui-test") {
                qtPage = 0
            }
        }
    }

    private var qtWelcomePage: some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack {
                Circle()
                    .fill(qtTheme.qtColor(.qtAirAction).opacity(0.1))
                    .frame(width: 190, height: 190)
                RoundedRectangle(cornerRadius: 38, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [qtTheme.qtColor(.qtAirAction), qtTheme.qtColor(.qtAirActionIndigo)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 116, height: 116)
                Text("译")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(.white)
            }
            VStack(spacing: 10) {
                Text("欢迎使用便捷翻译")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .multilineTextAlignment(.center)
                Text("文本、拍照、语音与对话，一次翻译所有场景。")
                    .font(.system(size: 15))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }
            Spacer()
            QTPrimaryButton(qtTitle: "继续") {
                withAnimation { qtPage = 1 }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 26)
        }
    }

    private var qtFeaturePage: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 8)
            VStack(spacing: 8) {
                Text("五种方式，读懂全世界")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .multilineTextAlignment(.center)
                Text("每一种输入，都能得到自然、准确的译文。")
                    .font(.system(size: 14))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)

            VStack(spacing: 12) {
                qtFeatureRow("text.bubble.fill", "文本翻译", "输入或粘贴文字，即时获得译文", qtTheme.qtColor(.qtAirAction))
                qtFeatureRow("camera.viewfinder", "拍照翻译", "拍下菜单、路牌与文档中的文字", qtTheme.qtColor(.qtAirActionGreen))
                qtFeatureRow("waveform", "语音翻译", "开口说话，自动识别并翻译", qtTheme.qtColor(.qtAirActionOrange))
                qtFeatureRow("person.2.wave.2.fill", "对话翻译", "面对面交流，双向顺畅沟通", qtTheme.qtColor(.qtAirActionBlue))
                qtFeatureRow("sparkles", "灵犀 AI", "提问、润色、解释，一站式语言助手", qtTheme.qtColor(.qtAirActionPurple))
            }
            .padding(.horizontal, 20)
            Spacer()
            QTPrimaryButton(qtTitle: "继续") {
                withAnimation { qtPage = 2 }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 26)
        }
    }

    private var qtSubscriptionPage: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                VStack(spacing: 6) {
                    Text("开启完整体验")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    Text("免费试用 3 天，随时可取消")
                        .font(.system(size: 14))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                }
                .padding(.top, 8)
                QTSubscriptionContent(
                    qtOnFinished: { qtFinish() },
                    qtShowsSkip: true,
                    qtOnSkip: { qtFinish() }
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
            }
        }
    }

    private func qtFeatureRow(_ qtIcon: String, _ qtTitle: String, _ qtDetail: String, _ qtColor: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: qtIcon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(qtColor)
                .frame(width: 38, height: 38)
                .background(qtColor.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(qtTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                Text(qtDetail)
                    .font(.system(size: 12))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            }
            Spacer()
        }
        .padding(12)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func qtFinish() {
        qtSettings.qtHasCompletedOnboarding = true
        qtNavigator.qtOnboardingPresented = false
        qtDismiss()
    }
}
