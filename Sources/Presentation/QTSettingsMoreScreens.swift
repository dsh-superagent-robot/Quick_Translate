// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit
import StoreKit

struct QTMoreSettingsScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator
    @Environment(\.requestReview) private var qtRequestReview

    var body: some View {
        QTScreen(qtTitle: "更多设置", qtSubtitle: "通知、隐私与设备信息") {
            List {
                Section("通知与隐私") {
                    Toggle(isOn: $qtSettings.qtNotificationsEnabled) {
                        qtRowLabel("bell", "通知")
                    }
                    Toggle(isOn: $qtSettings.qtPersonalizedAdsEnabled) {
                        qtRowLabel("megaphone", "个性化广告")
                    }
                    Button {
                        qtNavigator.qtPush(.qtPrivacySettings)
                    } label: {
                        qtArrowRow("hand.raised", "隐私设置")
                    }
                    Button {
                        qtNavigator.qtPush(.qtTermsPrivacy)
                    } label: {
                        qtArrowRow("doc.text", "条款与隐私")
                    }
                }
                .tint(qtTheme.qtColor(.qtAirAction))

                Section("关于设备") {
                    Button {
                        qtNavigator.qtPush(.qtDeviceInfo)
                    } label: {
                        qtArrowRow("iphone", "设备详情")
                    }
                    Button {
                        qtRequestReview()
                    } label: {
                        qtArrowRow("star", "评价便捷翻译")
                    }
                }
                .tint(qtTheme.qtColor(.qtAirAction))

                Section {
                    Button {
                        qtNavigator.qtPush(.qtSiriGuide)
                    } label: {
                        qtArrowRow("square.2.layers.3d", "Siri 快捷指令")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(QTAppBackground())
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private func qtRowLabel(_ qtIcon: String, _ qtTitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: qtIcon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                .frame(width: 24)
            Text(qtTitle)
                .font(.system(size: 15))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
        }
    }

    private func qtArrowRow(_ qtIcon: String, _ qtTitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: qtIcon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                .frame(width: 24)
            Text(qtTitle)
                .font(.system(size: 15))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
        }
    }
}

struct QTPrivacySettingsScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator

    var body: some View {
        QTScreen(qtTitle: "隐私设置", qtSubtitle: "控制数据使用方式") {
            ScrollView {
                VStack(spacing: 12) {
                    qtToggleCard("分享分析数据", "帮助我们了解功能使用情况，不包含翻译内容。", $qtSettings.qtShareAnalyticsEnabled)
                    qtToggleCard("个性化广告", "根据使用偏好展示更相关的广告。", $qtSettings.qtPersonalizedAdsEnabled)
                    qtToggleCard("分享性能数据", "发送崩溃与性能诊断信息。", $qtSettings.qtSharePerformanceEnabled)
                    Text("以上设置为本地偏好；接入账号或服务端配置后将同步。")
                        .font(.system(size: 11))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }
                .padding(16)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .navigationTitle("")
    }

    private func qtToggleCard(_ qtTitle: String, _ qtSubtitle: String, _ qtBinding: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: qtBinding) {
                Text(qtTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            }
            .tint(qtTheme.qtColor(.qtAirAction))
            Text(qtSubtitle)
                .font(.system(size: 12))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct QTTermsPrivacyScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator

    var body: some View {
        QTScreen(qtTitle: "条款与隐私", qtSubtitle: "使用前请阅读") {
            ScrollView {
                VStack(spacing: 12) {
                    qtSection("使用条款", "便捷翻译提供文本、拍照、语音与对话翻译能力。AI 生成内容可能存在偏差，请核对后使用。订阅由 App Store 管理，可随时在系统设置中取消。")
                    qtSection("隐私政策", "翻译内容仅用于完成本次翻译与本地历史记录。相机、麦克风与语音识别权限仅在你主动使用时调用。不会出售你的个人信息。")
                    Button {
                        qtNavigator.qtPush(.qtPrivacySettings)
                    } label: {
                        HStack {
                            Text("隐私设置")
                                .font(.system(size: 15, weight: .semibold))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                        .padding(16)
                        .background(qtTheme.qtColor(.qtAirBackgroundPure))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    Button {
                        if let qtURL = URL(string: QTAppConfig.qtPrivacyURL) {
                            UIApplication.shared.open(qtURL)
                        }
                    } label: {
                        Text("查看完整隐私政策")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private func qtSection(_ qtTitle: String, _ qtBody: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(qtTitle)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            Text(qtBody)
                .font(.system(size: 13))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct QTDeviceInfoScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager

    var body: some View {
        QTScreen(qtTitle: "设备详情", qtSubtitle: "当前运行环境") {
            ScrollView {
                VStack(spacing: 0) {
                    qtRow("设备型号", UIDevice.current.model)
                    Divider().overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                    qtRow("系统版本", QTAppConfig.qtSystemVersion)
                    Divider().overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                    qtRow("App 版本", QTAppConfig.qtVersion)
                    Divider().overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                    qtRow("Bundle ID", QTAppConfig.qtBundleID)
                    Divider().overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                    qtRow("客服邮箱", QTAppConfig.qtSupportEmail)
                }
                .background(qtTheme.qtColor(.qtAirBackgroundPure))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(16)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private func qtRow(_ qtTitle: String, _ qtValue: String) -> some View {
        HStack {
            Text(qtTitle)
                .font(.system(size: 14))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            Spacer()
            Text(qtValue)
                .font(.system(size: 13))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }
}
