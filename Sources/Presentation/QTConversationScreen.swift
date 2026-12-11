// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTConversationItem: Identifiable {
    let id = UUID()
    let qtIsSource: Bool
    let qtSourceText: String
    let qtTranslatedText: String
}

struct QTConversationScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator
    @Environment(\.dismiss) private var qtDismiss

    @StateObject private var qtRecognizer = QTSpeechRecognizer()
    @State private var qtItems: [QTConversationItem] = []
    @State private var qtIsSourceSide = true
    @State private var qtIsTranslating = false
    @State private var qtError: String?
    @State private var qtShowsModePicker = false
    @State private var qtShowsFeedback = false
    @State private var qtDidChooseMode = false
    @State private var qtShouldAutoRestart = false

    @AppStorage("qt.conversation.modeChosen") private var qtModeChosen = false

    private var qtSourceLanguage: QTLanguage { qtSettings.qtSourceLanguage }
    private var qtTargetLanguage: QTLanguage { qtSettings.qtTargetLanguage }

    var body: some View {
        ZStack {
            QTAppBackground()
            VStack(spacing: 0) {
                qtTopBar
                qtPanels
                ScrollViewReader { qtProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 10) {
                            if qtItems.isEmpty {
                                QTEmptyStateView(
                                    qtIcon: "person.2.wave.2",
                                    qtTitle: "开始一段对话",
                                    qtSubtitle: "选择方向后点按麦克风说话，译文会自动朗读。"
                                )
                                .padding(.top, 30)
                            }
                            ForEach(qtItems) { qtItem in
                                qtConversationRow(qtItem)
                                    .id(qtItem.id)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                    .onChange(of: qtItems.count) { _ in
                        if let qtLast = qtItems.last {
                            withAnimation { qtProxy.scrollTo(qtLast.id, anchor: .bottom) }
                        }
                    }
                }
                qtMicBar
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .onAppear {
            qtDidChooseMode = qtModeChosen
            if !qtModeChosen {
                qtShowsModePicker = true
            }
        }
        .onDisappear {
            qtRecognizer.qtStop()
        }
        .onChange(of: qtRecognizer.qtIsRecording) { qtRecording in
            if !qtRecording, !qtRecognizer.qtTranscript.isEmpty, !qtIsTranslating {
                qtHandleTranscript()
            }
        }
        .sheet(isPresented: $qtShowsModePicker) {
            qtModeSelection
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("喜欢这次对话吗？", isPresented: $qtShowsFeedback) {
            Button("满意") { qtFinishFeedback() }
            Button("还需要改进") { qtFinishFeedback() }
            Button("结束", role: .cancel) { qtDismiss() }
        } message: {
            Text("你的反馈会帮助我们改进对话翻译体验。")
        }
    }

    private var qtTopBar: some View {
        HStack(spacing: 10) {
            Button {
                qtClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            Spacer()
            VStack(spacing: 2) {
                Text("对话翻译")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                Text(qtSettings.qtConversationMode == "handsfree" ? "免提模式" : "手动模式")
                    .font(.system(size: 10))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            }
            Spacer()
            Button {
                qtShowsModePicker = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var qtPanels: some View {
        HStack(spacing: 10) {
            qtLanguagePanel(qtSourceLanguage, qtIsActive: qtIsSourceSide) {
                qtIsSourceSide = true
            }
            Button {
                qtIsSourceSide.toggle()
            } label: {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                    .frame(width: 32, height: 32)
                    .background(qtTheme.qtColor(.qtAirAction).opacity(0.1))
                    .clipShape(Circle())
            }
            qtLanguagePanel(qtTargetLanguage, qtIsActive: !qtIsSourceSide) {
                qtIsSourceSide = false
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }

    private func qtLanguagePanel(_ qtLanguage: QTLanguage, qtIsActive: Bool, qtAction: @escaping () -> Void) -> some View {
        Button(action: qtAction) {
            VStack(spacing: 3) {
                Text(qtLanguage.qtFlag)
                    .font(.system(size: 22))
                Text(qtLanguage.qtChineseName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(
                        qtIsActive
                            ? Color.white
                            : qtTheme.qtColor(.qtAirLabelSecondary)
                    )
                    .lineLimit(1)
                Text(qtIsActive ? "正在聆听" : "点按切换")
                    .font(.system(size: 9))
                    .foregroundStyle(qtIsActive ? Color.white.opacity(0.8) : qtTheme.qtColor(.qtAirLabelTertiary))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                qtIsActive
                    ? qtTheme.qtColor(.qtAirAction)
                    : qtTheme.qtColor(.qtAirBackgroundPure)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func qtConversationRow(_ qtItem: QTConversationItem) -> some View {
        VStack(alignment: qtItem.qtIsSource ? .leading : .trailing, spacing: 5) {
            Text(qtItem.qtSourceText)
                .font(.system(size: 13))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .padding(.horizontal, 6)
            VStack(alignment: .leading, spacing: 6) {
                Text(qtItem.qtTranslatedText)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(
                        qtItem.qtIsSource
                            ? qtTheme.qtColor(.qtAirLabelSecondary)
                            : Color.white
                    )
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button {
                        let qtLanguage = qtItem.qtIsSource ? qtTargetLanguage : qtSourceLanguage
                        qtApp.qtSpeech.qtSpeak(qtItem.qtTranslatedText, qtLanguageCode: qtLanguage.qtAppleLocale, qtSpeed: qtSettings.qtVoiceSpeed)
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(
                        qtItem.qtIsSource
                            ? qtTheme.qtColor(.qtAirAction)
                            : Color.white.opacity(0.8)
                    )
                    Button {
                        UIPasteboard.general.string = qtItem.qtTranslatedText
                        qtNavigator.qtShowToast("已复制")
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 11))
                    }
                    .foregroundStyle(
                        qtItem.qtIsSource
                            ? qtTheme.qtColor(.qtAirLabelTertiary)
                            : Color.white.opacity(0.8)
                    )
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                qtItem.qtIsSource
                    ? AnyShapeStyle(qtTheme.qtColor(.qtAirBackgroundPure))
                    : AnyShapeStyle(qtTheme.qtColor(.qtAirAction))
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: qtItem.qtIsSource ? .leading : .trailing)
        .padding(qtItem.qtIsSource ? .trailing : .leading, 44)
    }

    private var qtMicBar: some View {
        VStack(spacing: 8) {
            QTWaveformView(qtLevels: qtRecognizer.qtLevels, qtColor: qtTheme.qtColor(.qtAirAction))
                .opacity(qtRecognizer.qtIsRecording ? 1 : 0.35)
            HStack(spacing: 18) {
                Button {
                    qtShowsModePicker = true
                } label: {
                    Image(systemName: qtSettings.qtConversationMode == "handsfree" ? "wave.3.right" : "hand.tap")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .frame(width: 44, height: 44)
                        .background(qtTheme.qtColor(.qtAirBackgroundPure))
                        .clipShape(Circle())
                }
                Button {
                    qtToggleRecording()
                } label: {
                    ZStack {
                        Circle()
                            .fill(qtRecognizer.qtIsRecording ? qtTheme.qtColor(.qtAirStatusError) : qtTheme.qtColor(.qtAirAction))
                            .frame(width: 66, height: 66)
                        if qtIsTranslating {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: qtRecognizer.qtIsRecording ? "stop.fill" : "mic.fill")
                                .font(.system(size: 24, weight: .medium))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .accessibilityIdentifier("conversation.mic")
                Button {
                    qtIsSourceSide.toggle()
                } label: {
                    Image(systemName: "arrow.uturn.left")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .frame(width: 44, height: 44)
                        .background(qtTheme.qtColor(.qtAirBackgroundPure))
                        .clipShape(Circle())
                }
            }
            Text(qtIsTranslating ? "正在翻译…" : (qtRecognizer.qtIsRecording ? "正在聆听…再次点按结束" : "点按麦克风开始说话"))
                .font(.system(size: 10))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            if let qtError {
                Text(qtError)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
            }
        }
        .padding(.top, 6)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
    }

    private var qtModeSelection: some View {
        ZStack {
            QTAppBackground()
            VStack(spacing: 16) {
                Text("选择对话模式")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                qtModeCard(
                    "handsfree",
                    title: "免提模式",
                    detail: "无需反复点按，说完一句自动继续聆听。",
                    icon: "wave.3.right"
                )
                qtModeCard(
                    "default",
                    title: "手动模式",
                    detail: "点按开始、再次点按结束，完全掌控对话节奏。",
                    icon: "hand.tap"
                )
                Button("稍后选择") { qtShowsModePicker = false }
                    .font(.system(size: 12))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    .padding(.top, 2)
                Spacer(minLength: 10)
            }
            .padding(20)
        }
    }

    private func qtModeCard(_ qtMode: String, title: String, detail: String, icon: String) -> some View {
        Button {
            qtSettings.qtConversationMode = qtMode
            qtModeChosen = true
            qtShowsModePicker = false
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                    .frame(width: 48, height: 48)
                    .background(qtTheme.qtColor(.qtAirAction).opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        if qtSettings.qtConversationMode == qtMode {
                            QTPillLabel(qtText: "当前", qtColor: qtTheme.qtColor(.qtAirActionGreen))
                        }
                    }
                    Text(detail)
                        .font(.system(size: 12))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
            }
            .padding(16)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func qtToggleRecording() {
        if qtRecognizer.qtIsRecording {
            qtRecognizer.qtStop()
        } else {
            qtError = nil
            let qtLocale = qtIsSourceSide ? qtSourceLanguage.qtAppleLocale : qtTargetLanguage.qtAppleLocale
            Task {
                do {
                    try await qtRecognizer.qtStart(localeIdentifier: qtLocale)
                } catch {
                    qtError = QTLocalizedErrors.qtMessage(error)
                }
            }
        }
    }

    private func qtHandleTranscript() {
        let qtText = qtRecognizer.qtTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtText.isEmpty, !qtIsTranslating else { return }
        qtIsTranslating = true
        qtError = nil
        let qtFrom = qtIsSourceSide ? qtSourceLanguage : qtTargetLanguage
        let qtTo = qtIsSourceSide ? qtTargetLanguage : qtSourceLanguage
        Task {
            defer { qtIsTranslating = false }
            do {
                let qtValue = try await qtApp.qtTranslation.qtTranslate(
                    qtText: qtText,
                    qtFrom: qtFrom.qtApiCode,
                    qtTo: qtTo.qtApiCode,
                    qtModel: qtSettings.qtSelectedModel.id
                )
                qtItems.append(QTConversationItem(qtIsSource: qtIsSourceSide, qtSourceText: qtText, qtTranslatedText: qtValue))
                _ = try? await qtApp.qtRecordTranslation(
                    sourceText: qtText,
                    targetText: qtValue,
                    sourceLanguage: qtFrom.qtId,
                    targetLanguage: qtTo.qtId,
                    source: .conversation
                )
                qtApp.qtSpeech.qtSpeak(qtValue, qtLanguageCode: qtTo.qtAppleLocale, qtSpeed: qtSettings.qtVoiceSpeed)
                if qtSettings.qtConversationMode == "handsfree" {
                    qtShouldAutoRestart = true
                    try? await Task.sleep(nanoseconds: 2_200_000_000)
                    if qtShouldAutoRestart, qtItems.count < 60 {
                        qtRecognizer.qtClearTranscript()
                        try? await qtRecognizer.qtStart(localeIdentifier: qtIsSourceSide ? qtSourceLanguage.qtAppleLocale : qtTargetLanguage.qtAppleLocale)
                    }
                }
            } catch {
                qtError = QTLocalizedErrors.qtMessage(error)
            }
        }
    }

    private func qtClose() {
        qtShouldAutoRestart = false
        qtRecognizer.qtStop()
        if !qtItems.isEmpty, !qtSettings.qtFeedbackAppeared {
            qtShowsFeedback = true
        } else {
            qtDismiss()
        }
    }

    private func qtFinishFeedback() {
        qtSettings.qtFeedbackAppeared = true
        qtShowsFeedback = false
        qtDismiss()
    }
}
