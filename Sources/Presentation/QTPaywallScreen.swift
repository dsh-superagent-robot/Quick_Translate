// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTPaywallScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    qtTheme.qtColor(.qtAirBackgroundPure),
                    qtTheme.qtColor(.qtAirAction).opacity(0.12),
                    qtTheme.qtColor(.qtAirActionPurple).opacity(0.12)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        qtNavigator.qtPaywallPresented = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                            .frame(width: 34, height: 34)
                            .background(qtTheme.qtColor(.qtAirQuaternaryFill))
                            .clipShape(Circle())
                    }
                    .accessibilityIdentifier("paywall.close")
                    .accessibilityLabel("关闭")
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        VStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [qtTheme.qtColor(.qtAirAction), qtTheme.qtColor(.qtAirActionPurple)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 78, height: 78)
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 32, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                            .padding(.top, 12)
                            Text("解锁全部功能")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                            Text("无限对话、专业翻译模型与全部 AI 能力")
                                .font(.system(size: 14))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                .multilineTextAlignment(.center)
                        }
                        QTSubscriptionContent(qtOnFinished: {
                            qtNavigator.qtPaywallPresented = false
                        })
                        .padding(.horizontal, 20)
                    }
                    .padding(.bottom, 28)
                }
            }
        }
    }
}

struct QTSubscriptionContent: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSubscription: QTSubscriptionManager
    var qtOnFinished: (() -> Void)?
    var qtShowsSkip = false
    var qtOnSkip: (() -> Void)?

    @State private var qtSelectedPlan = 0
    @State private var qtShowsShareSheet = false

    private let qtBenefits: [(String, String)] = [
        ("infinity", "无限灵犀 AI 对话"),
        ("sparkles", "专业翻译模型与 AI 语境解析"),
        ("character.book.closed", "词典、例句、语气与音译全解锁"),
        ("waveform", "语音与对话翻译不中断"),
        ("square.and.arrow.up", "历史记录 PDF 导出与收藏同步")
    ]

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(qtBenefits.enumerated()), id: \.offset) { _, qtBenefit in
                    HStack(spacing: 12) {
                        Image(systemName: qtBenefit.0)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                            .frame(width: 30, height: 30)
                            .background(qtTheme.qtColor(.qtAirAction).opacity(0.12))
                            .clipShape(Circle())
                        Text(qtBenefit.1)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        Spacer()
                    }
                }
            }
            .padding(18)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(spacing: 10) {
                qtPlanCard(
                    qtIndex: 0,
                    qtTitle: "周会员",
                    qtPrice: qtSubscription.qtWeeklyPrice,
                    qtDetail: "前 3 天免费，之后 \(qtSubscription.qtWeeklyPrice)/周",
                    qtBadge: "推荐"
                )
                qtPlanCard(
                    qtIndex: 1,
                    qtTitle: "年会员",
                    qtPrice: qtSubscription.qtYearlyPrice,
                    qtDetail: "一次订阅，全年畅享",
                    qtBadge: "更划算"
                )
            }

            if let qtError = qtSubscription.qtError {
                Text(qtError)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
                    .multilineTextAlignment(.center)
            }

            QTPrimaryButton(
                qtTitle: qtSelectedPlan == 0 ? "免费试用 3 天" : "立即开通年会员",
                qtLoading: qtSubscription.qtIsLoading
            ) {
                Task {
                    guard let qtProduct = qtSelectedPlan == 0
                            ? qtSubscription.qtWeeklyProduct
                            : qtSubscription.qtYearlyProduct else {
                        qtSubscription.qtError = "暂时无法连接 App Store，请稍后重试"
                        return
                    }
                    if await qtSubscription.qtPurchase(qtProduct) {
                        qtOnFinished?()
                    }
                }
            }

            HStack(spacing: 18) {
                Button("恢复购买") {
                    Task {
                        await qtSubscription.qtRestore()
                        if qtSubscription.qtIsPro { qtOnFinished?() }
                    }
                }
                Button("隐私政策") {
                    if let qtURL = URL(string: QTAppConfig.qtPrivacyURL) {
                        UIApplication.shared.open(qtURL)
                    }
                }
                Button("使用条款") {
                    if let qtURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                        UIApplication.shared.open(qtURL)
                    }
                }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(qtTheme.qtColor(.qtAirAction))

            Text("订阅将通过 Apple 账户自动续费，可在系统设置中随时取消。付款确认后，当前周期结束前 24 小时会自动续订。")
                .font(.system(size: 10))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            if qtShowsSkip, let qtOnSkip {
                Button("暂时跳过") {
                    qtOnSkip()
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .padding(.top, 2)
            }
        }
    }

    private func qtPlanCard(
        qtIndex: Int,
        qtTitle: String,
        qtPrice: String,
        qtDetail: String,
        qtBadge: String
    ) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) { qtSelectedPlan = qtIndex }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(
                            qtSelectedPlan == qtIndex
                                ? qtTheme.qtColor(.qtAirAction)
                                : qtTheme.qtColor(.qtAirSeparator),
                            lineWidth: 2
                        )
                        .frame(width: 22, height: 22)
                    if qtSelectedPlan == qtIndex {
                        Circle()
                            .fill(qtTheme.qtColor(.qtAirAction))
                            .frame(width: 12, height: 12)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(qtTitle)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        Text(qtBadge)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(qtTheme.qtColor(.qtAirAction).opacity(0.12))
                            .clipShape(Capsule())
                    }
                    Text(qtDetail)
                        .font(.system(size: 12))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Text(qtPrice)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            }
            .padding(16)
            .background(
                qtSelectedPlan == qtIndex
                    ? qtTheme.qtColor(.qtAirAction).opacity(0.08)
                    : qtTheme.qtColor(.qtAirBackgroundPure)
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        qtSelectedPlan == qtIndex
                            ? qtTheme.qtColor(.qtAirAction)
                            : qtTheme.qtColor(.qtAirSeparator).opacity(0.5),
                        lineWidth: qtSelectedPlan == qtIndex ? 1.5 : 0.5
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
