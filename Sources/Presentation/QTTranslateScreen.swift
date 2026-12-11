// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTTranslateScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtNetwork: QTNetworkMonitor
    @EnvironmentObject private var qtOffline: QTOfflineTranslator

    @StateObject private var qtModel = QTTranslateViewModel()
    @State private var qtContextCategory: QTContextCategory?
    @State private var qtShowsShare = false
    @State private var qtShareItems: [Any] = []
    @State private var qtShowsMore = false
    @State private var qtShowsClearConfirm = false
    @State private var qtIsPreparingOffline = false

    private var qtOfflineKey: String {
        "\(qtSettings.qtSourceLanguage.qtId)->\(qtSettings.qtTargetLanguage.qtId)"
    }

    var body: some View {
        ZStack {
            QTAppBackground()
            VStack(spacing: 0) {
                qtTopBar
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        if qtSettings.qtShouldShowSuggestions, !qtModel.qtSuggestions.isEmpty {
                            qtSuggestionBar
                        }
                        qtSourceCard
                        if let qtError = qtModel.qtErrorMessage {
                            QTErrorBanner(qtMessage: qtError)
                        }
                        if !qtModel.qtOutputText.isEmpty || qtModel.qtState.qtIsBusy {
                            QTTranslationResultCard(
                                qtModel: qtModel,
                                qtApp: qtApp,
                                qtTargetLanguage: qtSettings.qtTargetLanguage,
                                qtOnSpeak: qtSpeak,
                                qtOnExpand: qtExpand,
                                qtOnShare: qtShare,
                                qtOnMore: { qtShowsMore = true },
                                qtOnContext: { qtContextCategory = $0 },
                                qtOnRetryContext: { qtModel.qtRetryContext($0, qtApp: qtApp, qtSettings: qtSettings) },
                                qtOnAlternative: {
                                    qtModel.qtShowAlternative(qtApp: qtApp, qtSettings: qtSettings)
                                }
                            )
                        }
                        if !qtNetwork.qtIsConnected {
                            qtOfflineCard
                        }
                        if qtSettings.qtShowsRecents, !qtApp.qtHistory.isEmpty {
                            qtRecentSection
                        }
                        Spacer(minLength: 12)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            qtBottomBar
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onAppear {
            qtModel.qtLoadSuggestions(qtSettings: qtSettings)
            Task { await qtOffline.qtRefreshStatus(qtFrom: qtSettings.qtSourceLanguage.qtId, qtTo: qtSettings.qtTargetLanguage.qtId) }
            if qtModel.qtSourceText.isEmpty,
               let qtPrefill = UserDefaults.standard.string(forKey: "qt-prefill"),
               !qtPrefill.isEmpty {
                qtModel.qtSetSourceText(qtPrefill)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    qtTranslate()
                }
            }
        }
        .onChange(of: qtApp.qtWritingDraft) { qtValue in
            guard let qtValue, !qtValue.isEmpty else { return }
            qtModel.qtSetSourceText(qtValue)
            qtApp.qtWritingDraft = nil
        }
        .onChange(of: qtSettings.qtTargetLanguageID) { _ in
            Task { await qtOffline.qtRefreshStatus(qtFrom: qtSettings.qtSourceLanguage.qtId, qtTo: qtSettings.qtTargetLanguage.qtId) }
        }
        .onChange(of: qtSettings.qtSourceLanguageID) { _ in
            Task { await qtOffline.qtRefreshStatus(qtFrom: qtSettings.qtSourceLanguage.qtId, qtTo: qtSettings.qtTargetLanguage.qtId) }
        }
        .sheet(item: Binding(
            get: { qtContextCategory.map { QTContextCategoryBox(qtCategory: $0) } },
            set: { qtContextCategory = $0?.qtCategory }
        )) { qtBox in
            if let qtSection = qtModel.qtContextSections.first(where: { $0.qtCategory == qtBox.qtCategory }) {
                QTContextDetailSheet(qtSection: qtSection) {
                    qtModel.qtRetryContext(qtBox.qtCategory, qtApp: qtApp, qtSettings: qtSettings)
                }
            }
        }
        .sheet(isPresented: $qtShowsShare) {
            QTShareSheet(qtItems: qtShareItems)
                .presentationDetents([.medium, .large])
        }
        .confirmationDialog("更多操作", isPresented: $qtShowsMore, titleVisibility: .visible) {
            Button("重新生成") {
                qtModel.qtRegenerate(
                    qtApp: qtApp,
                    qtSettings: qtSettings,
                    qtOffline: qtOffline,
                    qtNetwork: qtNetwork
                )
            }
            Button(qtModel.qtIsFavorite ? "取消收藏" : "加入收藏") {
                qtModel.qtToggleFavorite(qtApp: qtApp)
            }
            Button("展开译文") { qtExpand() }
            Button("清空", role: .destructive) { qtShowsClearConfirm = true }
            Button("取消", role: .cancel) {}
        }
        .confirmationDialog("清空当前翻译？", isPresented: $qtShowsClearConfirm, titleVisibility: .visible) {
            Button("清空", role: .destructive) {
                qtModel.qtReset()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("源文与译文都会被清空。")
        }
    }

    private var qtTopBar: some View {
        HStack(spacing: 8) {
            Button {
                qtNavigator.qtPop()
            } label: {
                Image(systemName: "chevron.backward")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            .accessibilityIdentifier("translate.back")

            HStack(spacing: 2) {
                Button {
                    qtNavigator.qtPush(.qtLanguagePicker(.qtSource))
                } label: {
                    Text(qtSettings.qtSourceLanguage.qtChineseName)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .padding(.horizontal, 8)
                        .frame(height: 38)
                }
                .accessibilityIdentifier("translate.sourceLanguage")
                Button {
                    if qtSettings.qtSourceLanguage.qtIsAuto {
                        qtNavigator.qtShowToast("请先选择源语言后再交换")
                    } else {
                        qtSettings.qtSwapLanguages()
                    }
                } label: {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                        .frame(width: 30, height: 30)
                }
                .accessibilityLabel("交换语言")
                Button {
                    qtNavigator.qtPush(.qtLanguagePicker(.qtTarget))
                } label: {
                    Text(qtSettings.qtTargetLanguage.qtChineseName)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .padding(.horizontal, 8)
                        .frame(height: 38)
                }
                .accessibilityIdentifier("translate.targetLanguage")
            }
            .frame(maxWidth: .infinity)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(qtTheme.qtColor(.qtAirSeparator).opacity(0.4), lineWidth: 0.5))

            Button {
                qtNavigator.qtPush(.qtModelPicker)
            } label: {
                Image(systemName: qtSettings.qtSelectedModel.qtIsPremium ? "lock.fill" : "cpu")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            .accessibilityIdentifier("translate.model")
            .accessibilityLabel("选择翻译模型")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var qtSuggestionBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(qtModel.qtSuggestions) { qtSuggestion in
                    HStack(spacing: 6) {
                        Button {
                            qtModel.qtSetSourceText(qtSuggestion.qtText)
                            qtTranslate()
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(qtSuggestion.qtText)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                if !qtSuggestion.qtTranslation.isEmpty {
                                    Text(qtSuggestion.qtTranslation)
                                        .font(.system(size: 10))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        Button {
                            let qtJoined = qtModel.qtSourceText.isEmpty
                                ? qtSuggestion.qtText
                                : qtModel.qtSourceText + " " + qtSuggestion.qtText
                            qtModel.qtSetSourceText(qtJoined)
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                                .frame(width: 20, height: 20)
                                .background(qtTheme.qtColor(.qtAirAction).opacity(0.12))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("追加建议词")
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(qtTheme.qtColor(.qtAirBackgroundPure))
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 2)
        }
        .frame(height: 42)
    }

    private var qtSourceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("原文")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                if qtSettings.qtSourceLanguage.qtIsAuto {
                    if let qtDetected = qtModel.qtDetectedLanguage {
                        QTPillLabel(qtText: "检测到 \(qtDetected.qtChineseName)", qtColor: qtTheme.qtColor(.qtAirActionGreen))
                    } else {
                        QTPillLabel(qtText: "自动检测", qtColor: qtTheme.qtColor(.qtAirLabelTertiary))
                    }
                }
                Spacer()
                Button {
                    qtApp.qtWritingDraft = qtModel.qtSourceText
                    qtNavigator.qtPush(.qtWritingTools)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "wand.and.stars")
                        Text("AI 改写")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(qtTheme.qtColor(.qtAirActionPurple).opacity(0.1))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(qtModel.qtSourceText.isEmpty)
            }
            ZStack(alignment: .topLeading) {
                if qtModel.qtSourceText.isEmpty {
                    Text("输入或粘贴需要翻译的文字…")
                        .font(.system(size: 18))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .padding(.top, 8)
                        .padding(.leading, 2)
                        .allowsHitTesting(false)
                }
                TextEditor(text: Binding(
                    get: { qtModel.qtSourceText },
                    set: { qtModel.qtSetSourceText($0) }
                ))
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .scrollContentBackground(.hidden)
                .frame(minHeight: 128, maxHeight: 200)
                .accessibilityIdentifier("translate.input")
            }
            HStack(spacing: 12) {
                Text("\(qtModel.qtSourceText.count) 字")
                    .font(.system(size: 11))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                Spacer()
                Button {
                    if let qtText = UIPasteboard.general.string, !qtText.isEmpty {
                        qtModel.qtSetSourceText(qtText)
                    } else {
                        qtNavigator.qtShowToast("剪贴板为空")
                    }
                } label: {
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 15))
                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                }
                .accessibilityLabel("粘贴")
                if !qtModel.qtSourceText.isEmpty {
                    Button {
                        qtModel.qtSetSourceText("")
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    }
                    .accessibilityLabel("清空输入")
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(qtTheme.qtColor(.qtAirSeparator).opacity(0.45), lineWidth: 0.5)
        )
    }

    private var qtOfflineCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "wifi.slash")
                    .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
                Text("离线翻译")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                Spacer()
                Toggle("", isOn: $qtSettings.qtIsOnDeviceTranslationEnabled)
                    .labelsHidden()
                    .tint(qtTheme.qtColor(.qtAirAction))
            }
            Text("当前网络不可用。下载语言包后，可在无网环境下继续翻译。")
                .font(.system(size: 12))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            HStack(spacing: 8) {
                Text(qtOfflineStatusText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                Spacer()
                if qtSettings.qtSourceLanguage.qtIsAuto {
                    Text("请先手动选择源语言")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
                } else if qtOffline.qtStatus[qtOfflineKey] == .qtNotDownloaded {
                    Button(qtIsPreparingOffline ? "下载中…" : "下载语言包") {
                        qtIsPreparingOffline = true
                        Task {
                            defer { qtIsPreparingOffline = false }
                            do {
                                try await qtOffline.qtPreparePack(
                                    qtFrom: qtSettings.qtSourceLanguage.qtId,
                                    qtTo: qtSettings.qtTargetLanguage.qtId
                                )
                                qtNavigator.qtShowToast("语言包已准备好")
                            } catch {
                                qtNavigator.qtShowToast(QTLocalizedErrors.qtMessage(error))
                            }
                        }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .disabled(qtIsPreparingOffline)
                }
            }
        }
        .padding(14)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var qtOfflineStatusText: String {
        guard !qtSettings.qtSourceLanguage.qtIsAuto else { return "离线翻译需要手动源语言" }
        guard let qtStatus = qtOffline.qtStatus[qtOfflineKey] else { return "正在检查语言包…" }
        return qtStatus.qtTitle
    }

    private var qtRecentSection: some View {
        VStack(spacing: 8) {
            QTSectionHeader(qtTitle: "最近记录", qtActionTitle: "全部") {
                qtNavigator.qtNavigate(.qtHistory)
            }
            ForEach(Array(qtApp.qtHistory.prefix(3))) { qtRecord in
                Button {
                    qtNavigator.qtPush(.qtReadingMode(qtRecord.id))
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(qtRecord.sourceText)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                .lineLimit(1)
                            Text(qtRecord.targetText)
                                .font(.system(size: 12))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(qtRecord.qtLanguagePairTitle)
                            .font(.system(size: 10))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
                    }
                    .padding(12)
                    .background(qtTheme.qtColor(.qtAirBackgroundPure))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var qtBottomBar: some View {
        HStack(spacing: 12) {
            qtBarButton("camera.fill", "拍照") {
                qtNavigator.qtPush(.qtCamera)
            }
            qtBarButton("doc.on.clipboard", "粘贴") {
                if let qtText = UIPasteboard.general.string, !qtText.isEmpty {
                    qtModel.qtSetSourceText(qtText)
                } else {
                    qtNavigator.qtShowToast("剪贴板为空")
                }
            }
            qtBarButton("play.fill", "朗读") {
                qtSpeak()
            }
            qtBarButton("ellipsis", "更多") {
                qtShowsMore = true
            }
            Spacer(minLength: 4)
            Button {
                qtTranslate()
            } label: {
                HStack(spacing: 7) {
                    if qtModel.qtState.qtIsBusy {
                        ProgressView().tint(.white).scaleEffect(0.8)
                    }
                    Text(qtModel.qtState.qtIsBusy ? "翻译中" : "翻译")
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(width: 132, height: 50)
                .background(qtTheme.qtColor(.qtAirAction))
                .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
                .opacity(qtModel.qtSourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
            }
            .buttonStyle(.plain)
            .disabled(qtModel.qtSourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityIdentifier("translate.action")
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
    }

    private func qtBarButton(_ qtIcon: String, _ qtTitle: String, qtAction: @escaping () -> Void) -> some View {
        Button(action: qtAction) {
            VStack(spacing: 3) {
                Image(systemName: qtIcon)
                    .font(.system(size: 17, weight: .medium))
                Text(qtTitle)
                    .font(.system(size: 9, weight: .medium))
            }
            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
    }

    private func qtTranslate() {
        qtApp.qtWritingDraft = nil
        qtModel.qtTranslate(
            qtApp: qtApp,
            qtSettings: qtSettings,
            qtOffline: qtOffline,
            qtNetwork: qtNetwork
        )
    }

    private func qtSpeak() {
        guard !qtModel.qtOutputText.isEmpty else {
            qtNavigator.qtShowToast("还没有可朗读的译文")
            return
        }
        qtApp.qtSpeech.qtSpeak(
            qtModel.qtOutputText,
            qtLanguageCode: qtSettings.qtTargetLanguage.qtAppleLocale,
            qtSpeed: qtSettings.qtVoiceSpeed
        )
    }

    private func qtExpand() {
        if let qtRecordID = qtModel.qtCurrentRecordID {
            qtNavigator.qtPush(.qtExpandedTranslation(qtRecordID))
        } else {
            qtNavigator.qtShowToast("翻译完成后即可展开")
        }
    }

    private func qtShare() {
        guard !qtModel.qtOutputText.isEmpty else { return }
        qtShareItems = ["\(qtModel.qtSourceText)\n\n\(qtModel.qtOutputText)\n\n\(qtSettings.qtSourceLanguage.qtChineseName) → \(qtSettings.qtTargetLanguage.qtChineseName)\n\n来自便捷翻译"]
        qtShowsShare = true
    }
}

private struct QTContextCategoryBox: Identifiable {
    let qtCategory: QTContextCategory
    var id: String { qtCategory.rawValue }
}
