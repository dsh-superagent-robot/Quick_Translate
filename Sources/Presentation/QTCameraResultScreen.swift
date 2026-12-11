// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTCameraResultScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtNavigator: QTNavigator
    @Environment(\.dismiss) private var qtDismiss

    let qtImage: UIImage
    let qtSource: QTBatchSource
    let qtTarget: QTLanguage
    var qtOnDone: (() -> Void)?

    @State private var qtResult: QTImageTranslationResult?
    @State private var qtIsLoading = false
    @State private var qtError: String?
    @State private var qtHasSaved = false
    @State private var qtTransliteration = ""

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(white: 0.12), Color(white: 0.05)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(qtTarget.qtFlag) \(qtTarget.qtChineseName)")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                        if let qtResult {
                            Text("检测到 \(QTLanguage.qtLanguage(for: qtResult.qtDetectedCode)?.qtChineseName ?? qtResult.qtDetectedCode)")
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.55))
                        } else {
                            Text("图片文字翻译")
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                    }
                    Spacer()
                    Button {
                        if let qtResult {
                            qtApp.qtSpeech.qtSpeak(
                                qtResult.qtTargetText,
                                qtLanguageCode: qtTarget.qtAppleLocale,
                                qtSpeed: 0.5
                            )
                        }
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                    .disabled(qtResult == nil)
                    Button {
                        qtDismiss()
                        qtOnDone?()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                }

                if qtIsLoading {
                    VStack(spacing: 12) {
                        ProgressView().tint(.white)
                        Text("正在识别并翻译图片文字…")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let qtError {
                    VStack(spacing: 14) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
                        Text(qtError)
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                        Button("重试") { qtTranslate() }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 22)
                            .frame(height: 40)
                            .background(.white)
                            .clipShape(Capsule())
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 24)
                } else if let qtResult {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(qtResult.qtTargetText)
                                .font(.system(size: 20, weight: .medium))
                                .foregroundStyle(.white)
                                .textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if !qtTransliteration.isEmpty {
                                Text(qtTransliteration)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.6))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Divider().overlay(.white.opacity(0.15))
                            VStack(alignment: .leading, spacing: 6) {
                                Text("识别到的原文")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.45))
                                Text(qtResult.qtSourceText)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.65))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                }
            }
            .padding(20)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .modifier(QTSheetCornerRadius())
        .task { qtTranslate() }
    }

    private func qtTranslate() {
        guard !qtIsLoading else { return }
        qtIsLoading = true
        qtError = nil
        Task {
            defer { qtIsLoading = false }
            do {
                let qtValue = try await qtApp.qtImageTranslation.qtTranslateImage(qtImage, qtTarget: qtTarget)
                qtResult = qtValue
                qtLoadTransliteration(qtValue: qtValue)
                if !qtHasSaved {
                    qtHasSaved = true
                    let qtDetected = QTLanguage.qtLanguage(for: qtValue.qtDetectedCode)?.qtId ?? "auto"
                    _ = try? await qtApp.qtRecordTranslation(
                        sourceText: qtValue.qtSourceText,
                        targetText: qtValue.qtTargetText,
                        sourceLanguage: qtDetected,
                        targetLanguage: qtTarget.qtId,
                        source: qtSource
                    )
                }
            } catch {
                qtError = QTLocalizedErrors.qtMessage(error)
            }
        }
    }

    private func qtLoadTransliteration(qtValue: QTImageTranslationResult) {
        let qtTarget = qtTarget
        Task {
            if let qtText = try? await qtApp.qtAI.qtTransliteration(
                qtSource: qtValue.qtSourceText,
                qtTranslation: qtValue.qtTargetText,
                qtTargetLanguage: qtTarget.qtEnglishName,
                qtTargetIsLatinScript: qtTarget.qtIsLatinScript
            ) {
                let qtClean = qtText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !qtClean.isEmpty { qtTransliteration = qtClean }
            }
        }
    }
}

private struct QTSheetCornerRadius: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content.presentationCornerRadius(34)
        } else {
            content
        }
    }
}
