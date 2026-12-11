// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTSettingsScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtSubscription: QTSubscriptionManager

    @State private var qtShowsClearConfirm = false
    @State private var qtShowsShare = false
    @State private var qtShareItems: [Any] = []
    @State private var qtIsExporting = false

    var body: some View {
        ZStack {
            QTAppBackground()
            VStack(spacing: 0) {
                QTPageHeader(qtTitle: "设置", qtSubtitle: "翻译偏好、订阅与支持")
                List {
                    qtTranslationSection
                    qtAppearanceSection
                    qtDataSection
                    qtMembershipSection
                    qtSupportSection
                    Section {
                        HStack {
                            Text("版本")
                            Spacer()
                            Text(QTAppConfig.qtVersion)
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        }
                        .font(.system(size: 14))
                    } footer: {
                        Text("便捷翻译 · 让语言不再有边界")
                            .font(.system(size: 11))
                            .padding(.top, 6)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .confirmationDialog("清空全部历史记录？", isPresented: $qtShowsClearConfirm, titleVisibility: .visible) {
            Button("清空", role: .destructive) {
                Task {
                    await qtApp.qtClearHistory()
                    qtNavigator.qtShowToast("历史记录已清空")
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("收藏记录也会一并清除，此操作不可撤销。")
        }
        .sheet(isPresented: $qtShowsShare) {
            QTShareSheet(qtItems: qtShareItems)
        }
        .overlay {
            if qtIsExporting {
                QTHUDView(qtMessage: "正在生成 PDF…", qtIcon: "doc.badge.arrow.up")
            }
        }
    }

    private var qtTranslationSection: some View {
        Section("翻译设置") {
            qtNavigationRow(
                qtIcon: "globe",
                qtTitle: "翻译语言",
                qtDetail: "\(qtSettings.qtSourceLanguage.qtChineseName) → \(qtSettings.qtTargetLanguage.qtChineseName)"
            ) {
                qtNavigator.qtPush(.qtLanguagePicker(.qtTarget))
            }
            qtNavigationRow(
                qtIcon: "cpu",
                qtTitle: "翻译模型",
                qtDetail: qtSettings.qtSelectedModel.qtTitle
            ) {
                qtNavigator.qtPush(.qtModelPicker)
            }
            Toggle(isOn: $qtSettings.qtIsAIContextualizationEnabled) {
                qtIconLabel("text.magnifyingglass", "AI 语境化")
            }
            Toggle(isOn: $qtSettings.qtIsAITransliterationEnabled) {
                qtIconLabel("character.waveform", "AI 音译")
            }
            Toggle(isOn: $qtSettings.qtIsAIVoicesEnabled) {
                qtIconLabel("speaker.wave.2", "AI 语音")
            }
            Toggle(isOn: $qtSettings.qtIsTransliterationEnabled) {
                qtIconLabel("textformat", "音译")
            }
            qtNavigationRow(qtIcon: "arrow.down.circle", qtTitle: "离线语言包", qtDetail: qtApp.qtOffline.qtIsSupported ? "端上翻译" : "系统版本不支持") {
                qtNavigator.qtPush(.qtOfflinePacks)
            }
        }
        .tint(qtTheme.qtColor(.qtAirAction))
    }

    private var qtAppearanceSection: some View {
        Section("外观与声音") {
            qtNavigationRow(qtIcon: "paintpalette", qtTitle: "主题", qtDetail: qtTheme.qtTheme.qtTitle) {
                qtNavigator.qtPush(.qtThemePicker)
            }
            qtNavigationRow(qtIcon: "app.badge", qtTitle: "更换 App 图标", qtDetail: "19 种配色") {
                qtNavigator.qtPush(.qtAppIconPicker)
            }
            Menu {
                ForEach(QTAppearanceMode.allCases) { qtMode in
                    Button {
                        qtTheme.qtSetAppearance(qtMode)
                    } label: {
                        if qtTheme.qtAppearance == qtMode {
                            Label(qtMode.qtTitle, systemImage: "checkmark")
                        } else {
                            Text(qtMode.qtTitle)
                        }
                    }
                }
            } label: {
                HStack {
                    qtIconLabel("circle.lefthalf.filled", "外观模式")
                    Spacer()
                    Text(qtTheme.qtAppearance.qtTitle)
                        .font(.system(size: 13))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                }
            }
            Toggle(isOn: $qtSettings.qtSoundEffectsEnabled) {
                qtIconLabel("speaker.wave.1", "音效")
            }
            Toggle(isOn: $qtSettings.qtShowsRecents) {
                qtIconLabel("clock", "显示最近记录")
            }
            Toggle(isOn: $qtSettings.qtShouldShowSuggestions) {
                qtIconLabel("sparkles", "显示建议词")
            }
        }
        .tint(qtTheme.qtColor(.qtAirAction))
    }

    private var qtDataSection: some View {
        Section("数据") {
            Button {
                qtShowsClearConfirm = true
            } label: {
                HStack {
                    qtIconLabel("trash", "清空历史")
                        .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
                    Spacer()
                }
            }
            Button {
                qtExportAll()
            } label: {
                HStack {
                    qtIconLabel("square.and.arrow.up", "导出全部 PDF")
                    Spacer()
                }
            }
        }
    }

    private var qtMembershipSection: some View {
        Section("会员") {
            Button {
                qtNavigator.qtShowPaywall()
            } label: {
                HStack {
                    qtIconLabel("crown.fill", "便捷翻译会员")
                        .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
                    Spacer()
                    Text(qtSubscription.qtIsPro ? "已开通" : "了解详情")
                        .font(.system(size: 13))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                }
            }
            Button {
                Task {
                    await qtSubscription.qtRestore()
                    if qtSubscription.qtIsPro {
                        qtNavigator.qtShowToast("已恢复购买")
                    } else if let qtError = qtSubscription.qtError {
                        qtNavigator.qtShowToast(qtError)
                    }
                }
            } label: {
                HStack {
                    qtIconLabel("arrow.clockwise", "恢复购买")
                    Spacer()
                    if qtSubscription.qtIsLoading { ProgressView() }
                }
            }
            .disabled(qtSubscription.qtIsLoading)
        }
    }

    private var qtSupportSection: some View {
        Section("支持与关于") {
            qtNavigationRow(qtIcon: "square.2.layers.3d", qtTitle: "Siri 快捷指令", qtDetail: "用语音快速打开功能") {
                qtNavigator.qtPush(.qtSiriGuide)
            }
            qtNavigationRow(qtIcon: "keyboard", qtTitle: "键盘与听写", qtDetail: "系统听写使用说明") {
                qtNavigator.qtPush(.qtKeyboardGuide)
            }
            Button {
                qtShareItems = ["便捷翻译，让语言不再有边界。\n\(QTAppConfig.qtShareURL)"]
                qtShowsShare = true
            } label: {
                HStack {
                    qtIconLabel("square.and.arrow.up", "分享 App")
                    Spacer()
                }
            }
            Button {
                if let qtURL = URL(string: QTAppConfig.qtPrivacyURL) {
                    UIApplication.shared.open(qtURL)
                }
            } label: {
                HStack {
                    qtIconLabel("hand.raised", "隐私政策")
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                }
            }
            qtNavigationRow(qtIcon: "ellipsis.circle", qtTitle: "更多设置", qtDetail: "通知、隐私与设备") {
                qtNavigator.qtPush(.qtMoreSettings)
            }
            qtNavigationRow(qtIcon: "info.circle", qtTitle: "关于便捷翻译", qtDetail: "版本 \(QTAppConfig.qtVersion)") {
                qtNavigator.qtPush(.qtAbout)
            }
        }
    }

    private func qtNavigationRow(
        qtIcon: String,
        qtTitle: String,
        qtDetail: String? = nil,
        qtAction: @escaping () -> Void
    ) -> some View {
        Button(action: qtAction) {
            HStack {
                qtIconLabel(qtIcon, qtTitle)
                Spacer()
                if let qtDetail {
                    Text(qtDetail)
                        .font(.system(size: 12))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
            }
        }
        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
    }

    private func qtIconLabel(_ qtIcon: String, _ qtTitle: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: qtIcon)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                .frame(width: 26, height: 26)
                .background(qtTheme.qtColor(.qtAirAction).opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            Text(qtTitle)
                .font(.system(size: 14))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
        }
    }

    private func qtExportAll() {
        let qtRecords = qtApp.qtHistory
        guard !qtRecords.isEmpty else {
            qtNavigator.qtShowToast("还没有可导出的记录")
            return
        }
        qtIsExporting = true
        Task {
            defer { qtIsExporting = false }
            do {
                let qtURL = try QTPDFExporter.qtMakePDF(qtRecords, qtName: "便捷翻译-全部记录")
                qtShareItems = [qtURL]
                qtShowsShare = true
            } catch {
                qtNavigator.qtShowToast(QTLocalizedErrors.qtMessage(error))
            }
        }
    }
}
