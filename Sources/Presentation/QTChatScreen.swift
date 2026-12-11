// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTChatMessage: Identifiable, Equatable {
    enum Role: Equatable {
        case qtUser
        case qtAssistant
    }

    let id: UUID
    var role: Role
    var text: String
    var reasoning: String
    var isStreaming: Bool
    var error: String?
    var liked: Bool = false
    var disliked: Bool = false
    var isCollapsed: Bool = false
    var followUps: [String] = []
}

@MainActor
final class QTChatViewModel: ObservableObject {
    @Published var qtMessages: [QTChatMessage] = []
    @Published var qtInput = ""
    @Published var qtIsStreaming = false
    @Published var qtDeepThinking = false
    @Published var qtLimitReached = false
    @Published var qtErrorMessage: String?

    private var qtTask: Task<Void, Never>?
    private let qtAI = QTAIClient()

    private var qtUsedFollowUps: Set<String> = []
    private let qtFollowUpPool = [
        "帮我再解释得简单一点",
        "能给我一个例子吗？",
        "这句话还有更自然的说法吗？",
        "请把这句翻译成英语",
        "我应该如何回应对方？",
        "这个表达适合正式场合吗？"
    ]

    func qtSend(
        _ qtRawText: String? = nil,
        qtApp: QTAppContext,
        qtIsPro: Bool,
        qtAppendUser: Bool = true
    ) {
        let qtText = (qtRawText ?? qtInput).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtText.isEmpty, !qtIsStreaming else { return }
        if !qtIsPro, !qtApp.qtQuota.qtConsume(.qtChat, qtLimit: QTAppConfig.qtDailyChatLimit) {
            qtLimitReached = true
            return
        }
        qtLimitReached = false
        qtErrorMessage = nil
        if qtAppendUser {
            qtMessages.append(QTChatMessage(id: UUID(), role: .qtUser, text: qtText, reasoning: "", isStreaming: false))
        }
        qtInput = ""
        let qtAssistantID = UUID()
        qtMessages.append(QTChatMessage(id: qtAssistantID, role: .qtAssistant, text: "", reasoning: "", isStreaming: true))
        qtIsStreaming = true
        let qtHistory = qtMessages
            .filter { $0.error == nil && !$0.text.isEmpty }
            .map { QTAIChatMessage(role: $0.role == .qtUser ? "user" : "assistant", content: $0.text) }

        qtTask = Task { [weak self] in
            guard let self else { return }
            do {
                let qtStream = try await qtAI.qtChat(qtMessages: qtHistory, qtDeepThinking: qtDeepThinking)
                var qtContent = ""
                var qtReasoning = ""
                for try await qtEvent in qtStream {
                    try Task.checkCancellation()
                    switch qtEvent {
                    case .qtReasoning(let qtDelta):
                        qtReasoning += qtDelta
                        self.qtUpdate(qtAssistantID) { $0.reasoning = qtReasoning }
                    case .qtContent(let qtDelta):
                        qtContent += qtDelta
                        self.qtUpdate(qtAssistantID) { $0.text = qtContent }
                    case .qtFinished:
                        break
                    }
                }
                self.qtUpdate(qtAssistantID) { qtMessage in
                    qtMessage.isStreaming = false
                    if qtMessage.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        qtMessage.error = "回答似乎没有成功生成，请再试一次。"
                    } else {
                        qtMessage.followUps = self.qtMakeFollowUps()
                    }
                }
            } catch is CancellationError {
                self.qtUpdate(qtAssistantID) { $0.isStreaming = false }
            } catch {
                let qtMessage: String
                if let qtError = error as? QTNetworkError {
                    qtMessage = qtError.errorDescription ?? "服务暂时不可用，请稍后再试。"
                } else {
                    qtMessage = QTLocalizedErrors.qtMessage(error)
                }
                self.qtUpdate(qtAssistantID) { qtMessage in
                    qtMessage.isStreaming = false
                    qtMessage.error = "出了点问题，要我重试吗？\n\(qtMessage)"
                }
                self.qtErrorMessage = qtMessage
            }
            self.qtIsStreaming = false
        }
    }

    func qtRetryLast(qtApp: QTAppContext, qtIsPro: Bool) {
        guard !qtIsStreaming else { return }
        if let qtLastUser = qtMessages.last(where: { $0.role == .qtUser }) {
            while let qtLast = qtMessages.last, qtLast.role == .qtAssistant {
                qtMessages.removeLast()
            }
            qtSend(qtLastUser.text, qtApp: qtApp, qtIsPro: qtIsPro, qtAppendUser: false)
        }
    }

    func qtRegenerate(_ qtMessageID: UUID, qtApp: QTAppContext, qtIsPro: Bool) {
        guard !qtIsStreaming else { return }
        if let qtIndex = qtMessages.firstIndex(where: { $0.id == qtMessageID }) {
            qtMessages.remove(at: qtIndex)
        }
        qtRetryLast(qtApp: qtApp, qtIsPro: qtIsPro)
    }

    func qtStop() {
        qtTask?.cancel()
        qtTask = nil
        qtIsStreaming = false
        for qtIndex in qtMessages.indices where qtMessages[qtIndex].isStreaming {
            qtMessages[qtIndex].isStreaming = false
            if qtMessages[qtIndex].text.isEmpty {
                qtMessages[qtIndex].error = "已停止生成"
            }
        }
    }

    func qtReset() {
        qtStop()
        qtMessages.removeAll()
        qtInput = ""
        qtLimitReached = false
        qtErrorMessage = nil
    }

    func qtToggleLike(_ qtID: UUID) {
        qtUpdate(qtID) {
            $0.liked.toggle()
            if $0.liked { $0.disliked = false }
        }
    }

    func qtToggleDislike(_ qtID: UUID) {
        qtUpdate(qtID) {
            $0.disliked.toggle()
            if $0.disliked { $0.liked = false }
        }
    }

    func qtToggleFold(_ qtID: UUID) {
        qtUpdate(qtID) { $0.isCollapsed.toggle() }
    }

    private func qtUpdate(_ qtID: UUID, qtMutation: (inout QTChatMessage) -> Void) {
        guard let qtIndex = qtMessages.firstIndex(where: { $0.id == qtID }) else { return }
        qtMutation(&qtMessages[qtIndex])
    }

    private func qtMakeFollowUps() -> [String] {
        let qtAvailable = qtFollowUpPool.filter { !qtUsedFollowUps.contains($0) }
        let qtSource = qtAvailable.isEmpty ? qtFollowUpPool : qtAvailable
        if qtAvailable.isEmpty { qtUsedFollowUps.removeAll() }
        let qtChosen = Array(qtSource.shuffled().prefix(3))
        qtUsedFollowUps.formUnion(qtChosen)
        return qtChosen
    }
}

struct QTChatScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtSubscription: QTSubscriptionManager

    @StateObject private var qtModel = QTChatViewModel()
    @State private var qtShowsReset = false
    @State private var qtShowsShare = false
    @State private var qtShareItems: [Any] = []
    @FocusState private var qtInputFocused: Bool

    private let qtPromptIdeas = [
        "解释一下这句话的语境",
        "帮我把这段话写得更礼貌",
        "中英互译时有哪些常见误区？",
        "给我三个日常英语表达"
    ]

    var body: some View {
        ZStack {
            QTAppBackground()
            VStack(spacing: 0) {
                qtTopBar
                ScrollViewReader { qtProxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            if qtModel.qtMessages.isEmpty {
                                qtEmptyState
                                    .padding(.top, 30)
                            }
                            ForEach(qtModel.qtMessages) { qtMessage in
                                qtMessageView(qtMessage)
                                    .id(qtMessage.id)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                    .onChange(of: qtModel.qtMessages.count) { _ in
                        qtScroll(qtProxy)
                    }
                    .onChange(of: qtModel.qtMessages.last?.text) { _ in
                        qtScroll(qtProxy)
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            qtComposer
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .confirmationDialog("重置对话？", isPresented: $qtShowsReset, titleVisibility: .visible) {
            Button("重置", role: .destructive) { qtModel.qtReset() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("当前对话内容将被清空。")
        }
        .sheet(isPresented: $qtShowsShare) {
            QTShareSheet(qtItems: qtShareItems)
        }
    }

    private var qtTopBar: some View {
        HStack(spacing: 10) {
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
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                Text("灵犀 AI")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                if qtModel.qtDeepThinking {
                    QTPillLabel(qtText: "深度思考", qtColor: qtTheme.qtColor(.qtAirActionPurple))
                }
            }
            Spacer()
            Button {
                qtShowsReset = true
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            .accessibilityLabel("重置对话")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var qtEmptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [qtTheme.qtColor(.qtAirActionPurple).opacity(0.2), qtTheme.qtColor(.qtAirAction).opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 84, height: 84)
                Text("🦊")
                    .font(.system(size: 42))
            }
            Text("我能帮你做什么？")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            Text("翻译、解释、润色、对话练习，都可以交给我。")
                .font(.system(size: 13))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .multilineTextAlignment(.center)
            VStack(spacing: 8) {
                ForEach(qtPromptIdeas, id: \.self) { qtIdea in
                    Button {
                        qtModel.qtInput = qtIdea
                        qtInputFocused = true
                    } label: {
                        HStack {
                            Text(qtIdea)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        }
                        .padding(12)
                        .background(qtTheme.qtColor(.qtAirBackgroundPure))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 4)
        }
    }

    private func qtMessageView(_ qtMessage: QTChatMessage) -> some View {
        VStack(alignment: qtMessage.role == .qtUser ? .trailing : .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                if qtMessage.role == .qtAssistant {
                    Text("🦊")
                        .font(.system(size: 20))
                        .frame(width: 34, height: 34)
                        .background(qtTheme.qtColor(.qtAirBackgroundPure))
                        .clipShape(Circle())
                }
                if qtMessage.role == .qtUser {
                    Spacer(minLength: 40)
                }
                VStack(alignment: .leading, spacing: 8) {
                    if !qtMessage.reasoning.isEmpty, qtModel.qtDeepThinking {
                        DisclosureGroup("思考过程") {
                            Text(qtMessage.reasoning)
                                .font(.system(size: 12))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                    }
                    if let qtError = qtMessage.error {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(qtError)
                                .font(.system(size: 14))
                                .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
                                .fixedSize(horizontal: false, vertical: true)
                            Button("再试一次") {
                                qtModel.qtRetryLast(qtApp: qtApp, qtIsPro: qtSubscription.qtIsPro)
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                        }
                    } else if qtMessage.text.isEmpty, qtMessage.isStreaming {
                        QTTypingIndicator()
                    } else {
                        Text(qtMessage.text)
                            .font(.system(size: 15))
                            .foregroundStyle(
                                qtMessage.role == .qtUser
                                    ? Color.white
                                    : qtTheme.qtColor(.qtAirLabelSecondary)
                            )
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineLimit(qtMessage.isCollapsed ? 6 : nil)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(
                    qtMessage.role == .qtUser
                        ? AnyShapeStyle(qtTheme.qtColor(.qtAirAction))
                        : AnyShapeStyle(qtTheme.qtColor(.qtAirBackgroundPure))
                )
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                if qtMessage.role == .qtAssistant {
                    Spacer(minLength: 40)
                }
            }

            if qtMessage.role == .qtAssistant, qtMessage.error == nil, !qtMessage.text.isEmpty {
                HStack(spacing: 14) {
                    qtMessageAction("doc.on.doc") {
                        UIPasteboard.general.string = qtMessage.text
                        qtNavigator.qtShowToast("已复制")
                    }
                    qtMessageAction("square.and.arrow.up") {
                        qtShareItems = [qtMessage.text]
                        qtShowsShare = true
                    }
                    qtMessageAction("speaker.wave.2.fill") {
                        qtApp.qtSpeech.qtSpeak(qtMessage.text, qtLanguageCode: "zh-CN", qtSpeed: 0.5)
                    }
                    qtMessageAction(qtMessage.liked ? "hand.thumbsup.fill" : "hand.thumbsup") {
                        qtModel.qtToggleLike(qtMessage.id)
                    }
                    qtMessageAction(qtMessage.disliked ? "hand.thumbsdown.fill" : "hand.thumbsdown") {
                        qtModel.qtToggleDislike(qtMessage.id)
                    }
                    qtMessageAction(qtMessage.isCollapsed ? "chevron.down" : "chevron.up") {
                        qtModel.qtToggleFold(qtMessage.id)
                    }
                    qtMessageAction("arrow.counterclockwise") {
                        qtModel.qtRegenerate(qtMessage.id, qtApp: qtApp, qtIsPro: qtSubscription.qtIsPro)
                    }
                }
                .padding(.leading, 42)

                if !qtMessage.followUps.isEmpty, !qtModel.qtIsStreaming {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(qtMessage.followUps, id: \.self) { qtFollowUp in
                                Button {
                                    qtModel.qtSend(qtFollowUp, qtApp: qtApp, qtIsPro: qtSubscription.qtIsPro)
                                } label: {
                                    Text(qtFollowUp)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(qtTheme.qtColor(.qtAirAction).opacity(0.09))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.leading, 42)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: qtMessage.role == .qtUser ? .trailing : .leading)
    }

    private func qtMessageAction(_ qtIcon: String, qtAction: @escaping () -> Void) -> some View {
        Button(action: qtAction) {
            Image(systemName: qtIcon)
                .font(.system(size: 13))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .frame(width: 26, height: 26)
        }
        .buttonStyle(.plain)
    }

    private var qtComposer: some View {
        VStack(spacing: 8) {
            if qtModel.qtLimitReached {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                        Text("今日免费对话次数已用完")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        Spacer()
                    }
                    Text("升级会员后可无限对话，继续和我练习语言。")
                        .font(.system(size: 12))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    HStack {
                        Spacer()
                        Button("升级会员") {
                            qtNavigator.qtShowPaywall()
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 36)
                        .background(qtTheme.qtColor(.qtAirAction))
                        .clipShape(Capsule())
                    }
                }
                .padding(12)
                .background(qtTheme.qtColor(.qtAirBackgroundPure))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 12)
            } else {
                HStack(spacing: 8) {
                    Button {
                        qtModel.qtDeepThinking.toggle()
                    } label: {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(
                                qtModel.qtDeepThinking
                                    ? qtTheme.qtColor(.qtAirActionPurple)
                                    : qtTheme.qtColor(.qtAirLabelTertiary)
                            )
                            .frame(width: 38, height: 38)
                    }
                    .accessibilityLabel("深度思考")
                    TextField("问我任何语言问题…", text: $qtModel.qtInput, axis: .vertical)
                        .font(.system(size: 15))
                        .lineLimit(1...5)
                        .focused($qtInputFocused)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(qtTheme.qtColor(.qtAirBackgroundPure))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .accessibilityIdentifier("chat.input")
                    Button {
                        if qtModel.qtIsStreaming {
                            qtModel.qtStop()
                        } else {
                            qtModel.qtSend(qtApp: qtApp, qtIsPro: qtSubscription.qtIsPro)
                        }
                    } label: {
                        Image(systemName: qtModel.qtIsStreaming ? "stop.fill" : "arrow.up")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 38, height: 38)
                            .background(qtTheme.qtColor(.qtAirAction))
                            .clipShape(Circle())
                            .opacity(qtModel.qtInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !qtModel.qtIsStreaming ? 0.4 : 1)
                    }
                    .disabled(qtModel.qtInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !qtModel.qtIsStreaming)
                    .accessibilityIdentifier("chat.send")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            if !qtSubscription.qtIsPro {
                Text("今日剩余 \(qtApp.qtQuota.qtRemaining(.qtChat, qtLimit: QTAppConfig.qtDailyChatLimit)) 次免费对话")
                    .font(.system(size: 9))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
                    .padding(.bottom, 2)
            }
        }
        .padding(.top, 6)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
    }

    private func qtScroll(_ qtProxy: ScrollViewProxy) {
        guard let qtLast = qtModel.qtMessages.last else { return }
        withAnimation(.easeOut(duration: 0.15)) {
            qtProxy.scrollTo(qtLast.id, anchor: .bottom)
        }
    }
}

struct QTTypingIndicator: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @State private var qtPhase = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { qtIndex in
                Circle()
                    .fill(qtTheme.qtColor(.qtAirLabelTertiary))
                    .frame(width: 6, height: 6)
                    .opacity(qtPhase == qtIndex ? 1 : 0.3)
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 280_000_000)
                qtPhase = (qtPhase + 1) % 3
            }
        }
    }
}
