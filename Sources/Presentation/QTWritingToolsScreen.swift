// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTWritingToolsScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtSettings: QTAppSettings

    @State private var qtText = ""
    @State private var qtAction: QTWritingAction = .qtRewrite
    @State private var qtOption: QTWritingOption = .qtProfessional
    @State private var qtResult = ""
    @State private var qtHistory: [String] = []
    @State private var qtUndoStack: [String] = []
    @State private var qtRedoStack: [String] = []
    @State private var qtIsLoading = false
    @State private var qtError: String?
    @State private var qtHUD: String?

    var body: some View {
        QTScreen(qtTitle: "AI 写作工具", qtSubtitle: "改写、润色与回复，写回翻译输入框") {
            ScrollView {
                VStack(spacing: 14) {
                    QTSegmentedControl(
                        qtItems: QTWritingAction.allCases.map(\.qtTitle),
                        qtSelection: Binding(
                            get: { QTWritingAction.allCases.firstIndex(of: qtAction) ?? 0 },
                            set: { qtAction = QTWritingAction.allCases[$0] }
                        )
                    )
                    VStack(alignment: .leading, spacing: 8) {
                        Text("原始文本")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        TextEditor(text: $qtText)
                            .font(.system(size: 16))
                            .frame(minHeight: 110)
                            .scrollContentBackground(.hidden)
                            .padding(10)
                            .background(qtTheme.qtColor(.qtAirBackgroundPure))
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("语气与长度")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 8)], spacing: 8) {
                            ForEach(QTWritingOption.allCases) { qtValue in
                                Button {
                                    qtOption = qtValue
                                } label: {
                                    Text(qtValue.qtTitle)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(
                                            qtOption == qtValue
                                                ? Color.white
                                                : qtTheme.qtColor(.qtAirLabelSecondary)
                                        )
                                        .padding(.horizontal, 10)
                                        .frame(height: 32)
                                        .frame(maxWidth: .infinity)
                                        .background(
                                            qtOption == qtValue
                                                ? qtTheme.qtColor(.qtAirAction)
                                                : qtTheme.qtColor(.qtAirBackgroundPure)
                                        )
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    QTPrimaryButton(
                        qtTitle: qtIsLoading ? "正在生成" : "生成改写",
                        qtLoading: qtIsLoading
                    ) {
                        qtGenerate()
                    }
                    if let qtError {
                        QTErrorBanner(qtMessage: qtError)
                    }
                    if !qtResult.isEmpty {
                        qtResultCard
                    }
                    Spacer(minLength: 20)
                }
                .padding(16)
            }
        }
        .onAppear {
            if qtText.isEmpty, let qtDraft = qtApp.qtWritingDraft { qtText = qtDraft }
        }
        .overlay(alignment: .top) {
            if let qtHUD {
                QTHUDView(qtMessage: qtHUD)
                    .padding(.top, 8)
                    .transition(.opacity)
            }
        }
    }

    private var qtResultCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("生成结果")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                Spacer()
                Button {
                    UIPasteboard.general.string = qtResult
                    qtNavigator.qtShowToast("已复制")
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                Button {
                    guard let qtPrevious = qtUndoStack.last else { return }
                    qtRedoStack.append(qtResult)
                    qtResult = qtPrevious
                    qtUndoStack.removeLast()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                .disabled(qtUndoStack.isEmpty)
                Button {
                    guard let qtNext = qtRedoStack.last else { return }
                    qtUndoStack.append(qtResult)
                    qtResult = qtNext
                    qtRedoStack.removeLast()
                } label: {
                    Image(systemName: "arrow.uturn.forward")
                }
                .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                .disabled(qtRedoStack.isEmpty)
            }
            Text(qtResult)
                .font(.system(size: 16))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button("重试") {
                    qtGenerate()
                }
                .font(.system(size: 13, weight: .semibold))
                Button("再生成") {
                    qtGenerate(qtPrevious: qtResult)
                }
                .font(.system(size: 13, weight: .semibold))
                Spacer()
                QTPrimaryButton(qtTitle: "写回翻译输入") {
                    qtApp.qtWritingDraft = qtResult
                    qtNavigator.qtPop()
                }
                .frame(width: 160)
            }
        }
        .padding(16)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func qtGenerate(qtPrevious: String? = nil) {
        let qtTrimmed = qtText.trimmingCharacters(in: .whitespacesAndNewlines)
        let qtWordCount = qtTrimmed.split(whereSeparator: { $0.isWhitespace }).count
        let qtCJKCount = qtTrimmed.unicodeScalars.filter {
            (0x4E00...0x9FFF).contains($0.value) || (0x3040...0x30FF).contains($0.value)
        }.count
        guard qtWordCount >= 2 || qtCJKCount >= 2 else {
            qtHUD = "至少需要 2 个词才能进行改写"
            Task {
                try? await Task.sleep(nanoseconds: 2_200_000_000)
                qtHUD = nil
            }
            return
        }
        guard qtIsLoading == false else { return }
        qtIsLoading = true
        qtError = nil
        let qtAI = qtApp.qtAI
        let qtGrammar = qtApp.qtGrammar
        Task {
            defer { qtIsLoading = false }
            do {
                let qtValue: String
                if qtAction == .qtProofread || qtOption == .qtFixGrammar {
                    do {
                        qtValue = try await qtGrammar.qtCorrect(qtTrimmed)
                    } catch {
                        qtValue = try await qtAI.qtWriting(
                            qtText: qtTrimmed,
                            qtOption: qtOption,
                            qtAction: .qtProofread,
                            qtPrevious: qtPrevious
                        )
                    }
                } else {
                    qtValue = try await qtAI.qtWriting(
                        qtText: qtTrimmed,
                        qtOption: qtOption,
                        qtAction: qtAction,
                        qtPrevious: qtPrevious
                    )
                }
                if !qtResult.isEmpty {
                    qtUndoStack.append(qtResult)
                    qtRedoStack.removeAll()
                }
                qtResult = qtValue
                qtHistory.append(qtValue)
            } catch {
                qtError = QTLocalizedErrors.qtMessage(error)
            }
        }
    }
}
