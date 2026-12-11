// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI

struct QTLanguagePickerScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtOffline: QTOfflineTranslator

    let qtMode: QTLanguagePickerMode
    @State private var qtSearch = ""
    @State private var qtBusyLanguage: String?

    private var qtItems: [QTLanguage] {
        QTLanguage.qtMatches(qtSearch).filter { qtMode == .qtTarget ? !$0.qtIsAuto : true }
    }

    private var qtSource: QTLanguage { qtSettings.qtSourceLanguage }
    private var qtTarget: QTLanguage { qtSettings.qtTargetLanguage }

    var body: some View {
        ZStack {
            QTAppBackground()
            VStack(spacing: 0) {
                QTPageHeader(qtTitle: qtMode == .qtSource ? "选择源语言" : "选择目标语言")
                qtPairHeader
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                QTSearchBar(qtText: $qtSearch, qtPlaceholder: "搜索语言")
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(qtItems) { qtLanguage in
                            qtLanguageRow(qtLanguage)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .task {
            await qtOffline.qtRefreshAll()
            await qtRefreshOffline()
        }
    }

    private var qtPairHeader: some View {
        HStack(spacing: 10) {
            qtLanguagePill(qtSource)
            Button {
                qtSettings.qtSwapLanguages()
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                    .frame(width: 34, height: 34)
                    .background(qtTheme.qtColor(.qtAirAction).opacity(0.1))
                    .clipShape(Circle())
            }
            .disabled(qtSource.qtIsAuto)
            .opacity(qtSource.qtIsAuto ? 0.4 : 1)
            qtLanguagePill(qtTarget)
        }
        .padding(10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func qtLanguagePill(_ qtLanguage: QTLanguage) -> some View {
        VStack(spacing: 2) {
            Text(qtLanguage.qtFlag + " " + qtLanguage.qtChineseName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .lineLimit(1)
            Text("点击下方选择")
                .font(.system(size: 9))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
        }
        .frame(maxWidth: .infinity)
    }

    private func qtLanguageRow(_ qtLanguage: QTLanguage) -> some View {
        let qtIsSelected = qtMode == .qtSource
            ? qtLanguage.qtId == qtSource.qtId
            : qtLanguage.qtId == qtTarget.qtId
        return HStack(spacing: 8) {
            Button {
                if qtMode == .qtSource {
                    qtSettings.qtSetSource(qtLanguage)
                } else {
                    qtSettings.qtSetTarget(qtLanguage)
                }
                qtNavigator.qtPop()
            } label: {
                HStack(spacing: 12) {
                    Text(qtLanguage.qtFlag)
                        .font(.system(size: 22))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(qtLanguage.qtChineseName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        Text(qtLanguage.qtEnglishName)
                            .font(.system(size: 11))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    }
                    Spacer()
                    if qtIsSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("language.\(qtLanguage.qtId)")
            qtOfflineControl(qtLanguage)
        }
        .padding(.horizontal, 14)
        .frame(height: 58)
        .background(
            qtIsSelected
                ? qtTheme.qtColor(.qtAirAction).opacity(0.08)
                : qtTheme.qtColor(.qtAirBackgroundPure)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private func qtOfflineControl(_ qtLanguage: QTLanguage) -> some View {
        let qtStatus = qtOffline.qtLanguageStatus[qtLanguage.qtId] ?? qtOffline.qtModelStatus(for: qtLanguage.qtId)
        if qtLanguage.qtId != "en" {
            if qtBusyLanguage == qtLanguage.qtId || qtStatus == .qtDownloading {
                ProgressView().controlSize(.small)
            } else if qtStatus == .qtDownloaded {
                Button {
                    qtChangeModel(qtLanguage.qtId, qtDownload: false)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("删除\(qtLanguage.qtChineseName)离线语言包")
            } else if qtStatus == .qtNotDownloaded {
                Button {
                    qtChangeModel(qtLanguage.qtId, qtDownload: true)
                } label: {
                    Image(systemName: "arrow.down.circle")
                        .font(.system(size: 18))
                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("下载\(qtLanguage.qtChineseName)离线语言包")
            } else {
                Text("不支持")
                    .font(.system(size: 10))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            }
        }
    }

    private func qtChangeModel(_ qtLanguageID: String, qtDownload: Bool) {
        guard qtBusyLanguage == nil else { return }
        qtBusyLanguage = qtLanguageID
        Task {
            defer { qtBusyLanguage = nil }
            do {
                if qtDownload {
                    try await qtOffline.qtDownloadLanguage(qtLanguageID)
                } else {
                    try await qtOffline.qtDeleteLanguage(qtLanguageID)
                }
                await qtRefreshOffline()
            } catch {
                qtNavigator.qtShowToast(QTLocalizedErrors.qtMessage(error))
            }
        }
    }

    private func qtRefreshOffline() async {
        await qtOffline.qtRefreshStatus(qtFrom: qtSource.qtId, qtTo: qtTarget.qtId)
    }
}

struct QTModelPickerScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtSubscription: QTSubscriptionManager

    var body: some View {
        QTScreen(qtTitle: "选择翻译模型", qtSubtitle: "模型会影响译文的风格与质量") {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(QTTranslationModel.qtAll) { qtModel in
                        Button {
                            if qtModel.qtIsPremium, !qtSubscription.qtIsPro {
                                qtNavigator.qtShowPaywall()
                                return
                            }
                            qtSettings.qtSelectedModelID = qtModel.id
                            qtNavigator.qtPop()
                        } label: {
                            HStack(spacing: 13) {
                                Image(systemName: qtModel.qtIcon)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                                    .frame(width: 44, height: 44)
                                    .background(qtTheme.qtColor(.qtAirAction).opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(qtModel.qtTitle)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                        if qtModel.qtIsPremium {
                                            QTPillLabel(qtText: "会员", qtColor: qtTheme.qtColor(.qtAirStatusWarning))
                                        }
                                    }
                                    Text(qtModel.qtSubtitle)
                                        .font(.system(size: 12))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                }
                                Spacer()
                                if qtSettings.qtSelectedModelID == qtModel.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 20))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                                }
                            }
                            .padding(14)
                            .background(qtTheme.qtColor(.qtAirBackgroundPure))
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
        }
    }
}
