// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTVoiceScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtSettings: QTAppSettings
    @EnvironmentObject private var qtNavigator: QTNavigator

    @StateObject private var qtRecognizer = QTSpeechRecognizer()
    @State private var qtTranslatedText = ""
    @State private var qtIsTranslating = false
    @State private var qtError: String?
    @State private var qtHasSaved = false

    var body: some View {
        QTScreen(qtTitle: "语音翻译", qtSubtitle: "开口说话，自动识别并翻译") {
            ScrollView {
                VStack(spacing: 18) {
                    qtLanguagePair
                    qtMicArea
                    if let qtError {
                        QTErrorBanner(qtMessage: qtError)
                    }
                    if !qtRecognizer.qtTranscript.isEmpty {
                        qtTextCard(title: "识别结果", text: qtRecognizer.qtTranscript, icon: "waveform")
                    }
                    if qtIsTranslating {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("正在翻译…")
                                .font(.system(size: 14))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        }
                    }
                    if !qtTranslatedText.isEmpty {
                        qtResultCard
                    }
                    Spacer(minLength: 30)
                }
                .padding(16)
            }
        }
        .onChange(of: qtRecognizer.qtIsRecording) { qtRecording in
            if !qtRecording, !qtRecognizer.qtTranscript.isEmpty {
                qtTranslateTranscript()
            }
        }
    }

    private var qtLanguagePair: some View {
        HStack(spacing: 10) {
            Text("\(qtSettings.qtSourceLanguage.qtFlag) \(qtSettings.qtSourceLanguage.qtChineseName)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            Image(systemName: "arrow.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            Text("\(qtSettings.qtTargetLanguage.qtFlag) \(qtSettings.qtTargetLanguage.qtChineseName)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            Spacer()
            Button("切换") {
                qtNavigator.qtPush(.qtLanguagePicker(.qtSource))
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
        }
        .padding(14)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var qtMicArea: some View {
        VStack(spacing: 14) {
            ZStack {
                ForEach(0..<3, id: \.self) { qtRing in
                    Circle()
                        .stroke(qtTheme.qtColor(.qtAirAction).opacity(0.12), lineWidth: 1.5)
                        .frame(width: CGFloat(120 + qtRing * 26), height: CGFloat(120 + qtRing * 26))
                        .scaleEffect(qtRecognizer.qtIsRecording ? 1.04 : 0.96)
                        .animation(
                            qtRecognizer.qtIsRecording
                                ? .easeInOut(duration: 1.3).repeatForever(autoreverses: true)
                                : .default,
                            value: qtRecognizer.qtIsRecording
                        )
                }
                Button {
                    if qtRecognizer.qtIsRecording {
                        qtRecognizer.qtStop()
                    } else {
                        qtTranslatedText = ""
                        qtError = nil
                        qtHasSaved = false
                        Task {
                            do {
                                try await qtRecognizer.qtStart(localeIdentifier: qtSpeechLocale)
                            } catch {
                                qtError = QTLocalizedErrors.qtMessage(error)
                            }
                        }
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                qtRecognizer.qtIsRecording
                                    ? qtTheme.qtColor(.qtAirStatusError)
                                    : qtTheme.qtColor(.qtAirAction)
                            )
                            .frame(width: 104, height: 104)
                        Image(systemName: qtRecognizer.qtIsRecording ? "stop.fill" : "mic.fill")
                            .font(.system(size: 36, weight: .medium))
                            .foregroundStyle(.white)
                    }
                }
                .accessibilityIdentifier("voice.mic")
            }
            .frame(height: 200)
            QTWaveformView(qtLevels: qtRecognizer.qtLevels)
            Text(qtRecognizer.qtIsRecording ? "正在聆听…再次点按结束" : "点按麦克风开始说话")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            if qtSettings.qtSourceLanguage.qtIsAuto {
                Text("自动检测模式下将按设备语言识别")
                    .font(.system(size: 10))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }

    private var qtSpeechLocale: String {
        qtSettings.qtSourceLanguage.qtIsAuto
            ? (Locale.current.language.languageCode?.identifier == "zh" ? "zh-CN" : "en-US")
            : qtSettings.qtSourceLanguage.qtAppleLocale
    }

    private func qtTextCard(title: String, text: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                Spacer()
            }
            Text(text)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var qtResultCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("译文")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                Spacer()
                Button {
                    qtApp.qtSpeech.qtSpeak(
                        qtTranslatedText,
                        qtLanguageCode: qtSettings.qtTargetLanguage.qtAppleLocale,
                        qtSpeed: qtSettings.qtVoiceSpeed
                    )
                } label: {
                    Image(systemName: "play.fill")
                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                }
            }
            Text(qtTranslatedText)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .fixedSize(horizontal: false, vertical: true)
            Text("AI 生成内容可能不准确，请核对后使用。")
                .font(.system(size: 9))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func qtTranslateTranscript() {
        let qtText = qtRecognizer.qtTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtText.isEmpty, !qtIsTranslating else { return }
        qtIsTranslating = true
        qtError = nil
        Task {
            defer { qtIsTranslating = false }
            do {
                let qtSource = qtSettings.qtSourceLanguage
                let qtTarget = qtSettings.qtTargetLanguage
                let qtValue = try await qtApp.qtTranslation.qtTranslate(
                    qtText: qtText,
                    qtFrom: qtSource.qtApiCode,
                    qtTo: qtTarget.qtApiCode,
                    qtModel: qtSettings.qtSelectedModel.id
                )
                qtTranslatedText = qtValue
                if !qtHasSaved {
                    qtHasSaved = true
                    _ = try? await qtApp.qtRecordTranslation(
                        sourceText: qtText,
                        targetText: qtValue,
                        sourceLanguage: qtSource.qtIsAuto ? (QTLanguage.qtDetect(qtText)?.qtId ?? "auto") : qtSource.qtId,
                        targetLanguage: qtTarget.qtId,
                        source: .voice
                    )
                }
                qtApp.qtSpeech.qtSpeak(qtValue, qtLanguageCode: qtTarget.qtAppleLocale, qtSpeed: qtSettings.qtVoiceSpeed)
            } catch {
                qtError = QTLocalizedErrors.qtMessage(error)
            }
        }
    }
}
