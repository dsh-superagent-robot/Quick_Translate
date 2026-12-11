// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTThemePickerScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager

    var body: some View {
        QTScreen(qtTitle: "主题与外观", qtSubtitle: "选择喜欢的色彩风格") {
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: 12) {
                        ForEach(QTThemeID.allCases) { qtThemeID in
                            qtThemeCard(qtThemeID)
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("外观模式")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        HStack(spacing: 8) {
                            ForEach(QTAppearanceMode.allCases) { qtMode in
                                Button {
                                    qtTheme.qtSetAppearance(qtMode)
                                } label: {
                                    Text(qtMode.qtTitle)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(
                                            qtTheme.qtAppearance == qtMode
                                                ? Color.white
                                                : qtTheme.qtColor(.qtAirLabelSecondary)
                                        )
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 38)
                                        .background(
                                            qtTheme.qtAppearance == qtMode
                                                ? qtTheme.qtColor(.qtAirAction)
                                                : qtTheme.qtColor(.qtAirBackgroundPure)
                                        )
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(16)
                    .background(qtTheme.qtColor(.qtAirBackgroundPure))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("主题说明")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        Text("主题会同步影响按钮、强调色与背景渐变。深色模式会同时应用系统语义色，确保文字与背景清晰可读。")
                            .font(.system(size: 13))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(qtTheme.qtColor(.qtAirBackgroundPure))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
                .padding(16)
            }
        }
    }

    private func qtThemeCard(_ qtThemeID: QTThemeID) -> some View {
        let qtIsSelected = qtTheme.qtTheme == qtThemeID
        let qtActionColor: Color = qtThemeID == .qtDefault
            ? Color(uiColor: UIColor.qtColor(hex: "#007AFF"))
            : Color(uiColor: UIColor.qtColor(hex: "#FF8D28"))
        return Button {
            qtTheme.qtSetTheme(qtThemeID)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [qtActionColor, qtActionColor.opacity(0.55)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 96)
                    if qtIsSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .padding(10)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(qtThemeID.qtTitle)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    Text(qtThemeID.qtSubtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(
                        qtIsSelected ? qtTheme.qtColor(.qtAirAction) : qtTheme.qtColor(.qtAirSeparator).opacity(0.4),
                        lineWidth: qtIsSelected ? 1.5 : 0.5
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

struct QTSiriGuideScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager

    private let qtCommands: [(String, String, String)] = [
        ("text.bubble", "文本翻译", "“用便捷翻译翻译一段文字”"),
        ("camera.viewfinder", "拍照翻译", "“用便捷翻译打开相机”"),
        ("person.2.wave.2", "对话翻译", "“用便捷翻译开始对话”"),
        ("clock.arrow.circlepath", "翻译历史", "“查看便捷翻译的历史记录”")
    ]

    var body: some View {
        QTScreen(qtTitle: "Siri 快捷指令", qtSubtitle: "用语音快速进入常用功能") {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Array(qtCommands.enumerated()), id: \.offset) { _, qtCommand in
                        HStack(spacing: 12) {
                            Image(systemName: qtCommand.0)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                                .frame(width: 44, height: 44)
                                .background(qtTheme.qtColor(.qtAirAction).opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(qtCommand.1)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                Text(qtCommand.2)
                                    .font(.system(size: 12))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(qtTheme.qtColor(.qtAirBackgroundPure))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("如何添加")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        Text("打开“快捷指令”App，搜索“便捷翻译”，即可把上述操作添加到 Siri 或主屏幕。也可以直接对 Siri 说“用便捷翻译翻译文字”。")
                            .font(.system(size: 13))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .background(qtTheme.qtColor(.qtAirBackgroundPure))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .padding(16)
            }
        }
    }
}

struct QTKeyboardGuideScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator

    private let qtSteps: [(String, String, String)] = [
        ("keyboard", "打开任意输入框", "在便捷翻译或其他 App 中调出系统键盘。"),
        ("mic.fill", "点按听写按钮", "在键盘右下角找到麦克风图标；若未显示，可在系统设置中开启键盘听写。"),
        ("waveform", "说出要翻译的内容", "系统会把语音转换成文字，你可以直接粘贴到翻译输入框。"),
        ("arrow.triangle.2.circlepath", "回到便捷翻译", "把识别出的文字粘贴到翻译页，即可继续翻译。")
    ]

    var body: some View {
        QTScreen(qtTitle: "键盘与听写", qtSubtitle: "使用系统听写快速输入") {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Array(qtSteps.enumerated()), id: \.offset) { qtIndex, qtStep in
                        HStack(alignment: .top, spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(qtTheme.qtColor(.qtAirAction))
                                    .frame(width: 30, height: 30)
                                Text("\(qtIndex + 1)")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(qtStep.1)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                Text(qtStep.2)
                                    .font(.system(size: 12))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(qtTheme.qtColor(.qtAirBackgroundPure))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    Button {
                        if let qtURL = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(qtURL)
                        }
                    } label: {
                        Text("前往系统设置")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(qtTheme.qtColor(.qtAirAction))
                            .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
                    }
                }
                .padding(16)
            }
        }
    }
}

struct QTOfflinePacksScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtOffline: QTOfflineTranslator
    @EnvironmentObject private var qtSpeechModels: QTSpeechModelManager

    @State private var qtBusyLanguage: String?
    @State private var qtIsPreparingPair = false

    private var qtKey: String {
        "\(qtSettings.qtSourceLanguage.qtId)->\(qtSettings.qtTargetLanguage.qtId)"
    }

    var body: some View {
        QTScreen(qtTitle: "离线语言包", qtSubtitle: "下载后无网也能翻译") {
            ScrollView {
                VStack(spacing: 14) {
                    qtPairCard
                    qtLanguagesCard
                    qtSpeechModelCard
                    qtHelpCard
                }
                .padding(16)
            }
        }
        .task {
            await qtOffline.qtRefreshAll()
            await qtOffline.qtRefreshStatus(
                qtFrom: qtSettings.qtSourceLanguage.qtId,
                qtTo: qtSettings.qtTargetLanguage.qtId
            )
        }
    }

    private var qtPairCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("\(qtSettings.qtSourceLanguage.qtFlag) \(qtSettings.qtSourceLanguage.qtChineseName)")
                Image(systemName: "arrow.right")
                    .font(.system(size: 11))
                Text("\(qtSettings.qtTargetLanguage.qtFlag) \(qtSettings.qtTargetLanguage.qtChineseName)")
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            HStack {
                Text("当前语言对")
                    .font(.system(size: 12))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                Spacer()
                Text(qtPairStatusTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
            }
            if qtSettings.qtSourceLanguage.qtIsAuto {
                Text("离线翻译需要手动选择源语言，请在翻译语言中选择具体语言。")
                    .font(.system(size: 11))
                    .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
            } else if qtPairStatus == .qtUnsupported {
                Text("当前语言对不在离线翻译支持范围内，请更换语言。")
                    .font(.system(size: 11))
                    .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
            } else if qtPairStatus == .qtDownloaded {
                HStack(spacing: 10) {
                    Label("可在无网环境下翻译", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(qtTheme.qtColor(.qtAirStatusSuccess))
                    Spacer()
                    Button("删除语言包") {
                        qtDeletePair()
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
                }
            } else {
                QTPrimaryButton(
                    qtTitle: qtIsPreparingPair || qtPairStatus == .qtDownloading ? "正在下载" : "下载当前语言对",
                    qtLoading: qtIsPreparingPair || qtPairStatus == .qtDownloading
                ) {
                    qtDownloadPair()
                }
            }
        }
        .padding(16)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var qtLanguagesCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("支持的语言")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .padding(.bottom, 8)
            ForEach(Array(QTLanguage.qtTargetLanguages().enumerated()), id: \.element.qtId) { qtIndex, qtLanguage in
                HStack(spacing: 10) {
                    Text(qtLanguage.qtFlag)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(qtLanguage.qtChineseName)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        Text(qtOffline.qtLanguageStatus[qtLanguage.qtId]?.qtTitle ?? "检查中")
                            .font(.system(size: 11))
                            .foregroundStyle(qtStatusColor(qtOffline.qtLanguageStatus[qtLanguage.qtId]))
                    }
                    Spacer()
                    qtLanguageAction(qtLanguage)
                }
                .padding(.vertical, 9)
                if qtIndex < QTLanguage.qtTargetLanguages().count - 1 {
                    Divider().overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                }
            }
        }
        .padding(16)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var qtSpeechModelCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "waveform.circle")
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                Text("离线语音识别")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                Spacer()
                Text(qtSpeechModels.qtStatus.qtTitle)
                    .font(.system(size: 11))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            }
            Text("高精度离线语音模型")
                .font(.system(size: 12))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            if case .qtFailed = qtSpeechModels.qtStatus {
                Button("重试") {
                    qtSpeechModels.qtRetry()
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var qtHelpCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("说明")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            Text("离线翻译使用 Google ML Kit 端上翻译能力，首次下载需要连接网络。下载完成后，即使没有网络也能翻译已下载语言对。自动检测不支持离线，需手动选择源语言。")
                .font(.system(size: 13))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    @ViewBuilder
    private func qtLanguageAction(_ qtLanguage: QTLanguage) -> some View {
        let qtStatus = qtOffline.qtLanguageStatus[qtLanguage.qtId] ?? qtOffline.qtModelStatus(for: qtLanguage.qtId)
        if qtBusyLanguage == qtLanguage.qtId || qtStatus == .qtDownloading {
            ProgressView()
                .controlSize(.small)
        } else if qtStatus == .qtDownloaded {
            if qtLanguage.qtId == "en" {
                Text("内置")
                    .font(.system(size: 11))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            } else {
                Button("删除") {
                    qtDeleteLanguage(qtLanguage.qtId)
                }
                .font(.system(size: 12))
                .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
            }
        } else if qtStatus == .qtNotDownloaded {
            Button("下载") {
                qtDownloadLanguage(qtLanguage.qtId)
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
        } else {
            Text("不支持")
                .font(.system(size: 11))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
        }
    }

    private var qtPairStatus: QTOfflinePackStatus {
        qtOffline.qtStatus[qtKey] ?? qtOffline.qtPairStatus(
            qtFrom: qtSettings.qtSourceLanguage.qtId,
            qtTo: qtSettings.qtTargetLanguage.qtId
        )
    }

    private var qtPairStatusTitle: String {
        guard !qtSettings.qtSourceLanguage.qtIsAuto else { return "需要手动源语言" }
        return qtPairStatus.qtTitle
    }

    private func qtStatusColor(_ qtStatus: QTOfflinePackStatus?) -> Color {
        switch qtStatus {
        case .qtDownloaded: qtTheme.qtColor(.qtAirStatusSuccess)
        case .qtDownloading: qtTheme.qtColor(.qtAirAction)
        case .qtUnsupported: qtTheme.qtColor(.qtAirStatusError)
        default: qtTheme.qtColor(.qtAirLabelTertiary)
        }
    }

    private func qtDownloadPair() {
        guard !qtIsPreparingPair else { return }
        qtIsPreparingPair = true
        Task {
            defer { qtIsPreparingPair = false }
            do {
                try await qtOffline.qtPreparePack(
                    qtFrom: qtSettings.qtSourceLanguage.qtId,
                    qtTo: qtSettings.qtTargetLanguage.qtId
                )
                await qtOffline.qtRefreshAll()
            } catch {
                qtApp.qtShowToast(QTLocalizedErrors.qtMessage(error))
            }
        }
    }

    private func qtDeletePair() {
        Task {
            do {
                try await qtOffline.qtDeletePack(
                    qtFrom: qtSettings.qtSourceLanguage.qtId,
                    qtTo: qtSettings.qtTargetLanguage.qtId
                )
            } catch {
                qtApp.qtShowToast(QTLocalizedErrors.qtMessage(error))
            }
        }
    }

    private func qtDownloadLanguage(_ qtLanguageID: String) {
        guard qtBusyLanguage == nil else { return }
        qtBusyLanguage = qtLanguageID
        Task {
            defer { qtBusyLanguage = nil }
            do {
                try await qtOffline.qtDownloadLanguage(qtLanguageID)
            } catch {
                qtApp.qtShowToast(QTLocalizedErrors.qtMessage(error))
            }
        }
    }

    private func qtDeleteLanguage(_ qtLanguageID: String) {
        guard qtBusyLanguage == nil else { return }
        qtBusyLanguage = qtLanguageID
        Task {
            defer { qtBusyLanguage = nil }
            do {
                try await qtOffline.qtDeleteLanguage(qtLanguageID)
            } catch {
                qtApp.qtShowToast(QTLocalizedErrors.qtMessage(error))
            }
        }
    }
}

struct QTAboutScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator

    var body: some View {
        QTScreen(qtTitle: "关于便捷翻译") {
            ScrollView {
                VStack(spacing: 16) {
                    QTAppLogo(qtSize: 82)
                        .padding(.top, 10)
                    VStack(spacing: 4) {
                        Text("便捷翻译")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        Text("版本 \(QTAppConfig.qtVersion)")
                            .font(.system(size: 12))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    }
                    Text("一款多模态翻译应用，支持文本、拍照、语音与对话翻译，并提供 AI 语境解析与写作辅助。")
                        .font(.system(size: 13))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    VStack(spacing: 0) {
                        qtInfoRow("客服邮箱", QTAppConfig.qtSupportEmail)
                        Divider().overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                        qtInfoRow("隐私政策", "查看")
                        Divider().overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                        qtInfoRow("使用条款", "查看")
                    }
                    .background(qtTheme.qtColor(.qtAirBackgroundPure))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .padding(.horizontal, 16)
                    Spacer(minLength: 20)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func qtInfoRow(_ qtTitle: String, _ qtDetail: String) -> some View {
        Button {
            if qtTitle == "客服邮箱", let qtURL = URL(string: "mailto:\(QTAppConfig.qtSupportEmail)") {
                UIApplication.shared.open(qtURL)
            } else if qtTitle == "隐私政策", let qtURL = URL(string: QTAppConfig.qtPrivacyURL) {
                UIApplication.shared.open(qtURL)
            } else if let qtURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                UIApplication.shared.open(qtURL)
            }
        } label: {
            HStack {
                Text(qtTitle)
                    .font(.system(size: 14))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                Spacer()
                Text(qtDetail)
                    .font(.system(size: 12))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            }
            .padding(.horizontal, 16)
            .frame(height: 46)
        }
        .buttonStyle(.plain)
    }
}
