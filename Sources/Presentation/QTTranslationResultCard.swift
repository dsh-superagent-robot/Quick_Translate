// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTTranslationResultCard: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @ObservedObject var qtModel: QTTranslateViewModel
    let qtApp: QTAppContext
    let qtTargetLanguage: QTLanguage
    let qtOnSpeak: () -> Void
    let qtOnExpand: () -> Void
    let qtOnShare: () -> Void
    let qtOnMore: () -> Void
    let qtOnContext: (QTContextCategory) -> Void
    let qtOnRetryContext: (QTContextCategory) -> Void
    let qtOnAlternative: () -> Void

    @State private var qtShowsAlternativeNotice = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Text(qtTargetLanguage.qtFlag)
                    Text(qtTargetLanguage.qtChineseName)
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                Spacer()
                Button(action: qtOnSpeak) {
                    Image(systemName: qtModel.qtState == .speaking ? "speaker.wave.3.fill" : "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                        .frame(width: 34, height: 34)
                        .background(qtTheme.qtColor(.qtAirAction).opacity(0.1))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("朗读译文")
            }

            if qtModel.qtState.qtIsBusy {
                HStack(spacing: 10) {
                    ProgressView()
                        .tint(qtTheme.qtColor(.qtAirAction))
                    Text("正在翻译…")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
            } else if qtModel.qtOutputText.isEmpty {
                Text("译文将在这里显示")
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 10)
            } else {
                Text(qtModel.qtOutputText)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .textSelection(.enabled)
                    .accessibilityIdentifier("translate.result")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if !qtModel.qtTransliteration.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "character.waveform")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                        .padding(.top, 2)
                    Text(qtModel.qtTransliteration)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .background(qtTheme.qtColor(.qtAirActionPurple).opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if !qtModel.qtMeaning.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "text.quote")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                        .padding(.top, 2)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("含义")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        Text(qtModel.qtMeaning)
                            .font(.system(size: 14))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if qtModel.qtShowsAlternative, !qtModel.qtAlternative.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("AI 替代译文")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                        Spacer()
                        Text("AI 生成内容可能不准确，请核对后使用。")
                            .font(.system(size: 9))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                            .lineLimit(1)
                    }
                    Text(qtModel.qtAlternative)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(qtTheme.qtColor(.qtAirActionPurple).opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if !qtModel.qtContextSections.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(qtModel.qtContextSections.enumerated()), id: \.element.id) { qtIndex, qtSection in
                        Button {
                            qtOnContext(qtSection.qtCategory)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: qtSection.qtCategory.qtIcon)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                                    .frame(width: 26, height: 26)
                                    .background(qtTheme.qtColor(.qtAirActionPurple).opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                Text(qtSection.qtCategory.qtTitle)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                Spacer()
                                if qtSection.qtIsLoading {
                                    ProgressView().scaleEffect(0.7)
                                } else if qtSection.qtError != nil {
                                    Text("加载失败")
                                        .font(.system(size: 11))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
                                    Button("重试") { qtOnRetryContext(qtSection.qtCategory) }
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                                } else {
                                    Text(qtSection.qtRows.first?.joined(separator: " · ") ?? "")
                                        .font(.system(size: 11))
                                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                                        .lineLimit(1)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelQuaternary))
                            }
                            .padding(.vertical, 9)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if qtIndex < qtModel.qtContextSections.count - 1 {
                            Divider()
                                .overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                        }
                    }
                }
                .padding(.horizontal, 10)
                .background(qtTheme.qtColor(.qtAirQuaternaryFill))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            HStack(spacing: 10) {
                Button {
                    qtOnAlternative()
                } label: {
                    HStack(spacing: 5) {
                        if qtModel.qtIsLoadingAlternative {
                            ProgressView().scaleEffect(0.7)
                        } else {
                            Image(systemName: "wand.and.stars")
                        }
                        Text("换个说法")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(qtTheme.qtColor(.qtAirActionPurple).opacity(0.1))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(qtModel.qtOutputText.isEmpty || qtModel.qtIsLoadingAlternative)

                Spacer()

                Button {
                    qtModel.qtLike()
                } label: {
                    Image(systemName: qtModel.qtLiked ? "hand.thumbsup.fill" : "hand.thumbsup")
                        .font(.system(size: 15))
                        .foregroundStyle(qtModel.qtLiked ? qtTheme.qtColor(.qtAirAction) : qtTheme.qtColor(.qtAirLabelTertiary))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("译文有帮助")
                Button {
                    qtModel.qtDislike()
                } label: {
                    Image(systemName: qtModel.qtDisliked ? "hand.thumbsdown.fill" : "hand.thumbsdown")
                        .font(.system(size: 15))
                        .foregroundStyle(qtModel.qtDisliked ? qtTheme.qtColor(.qtAirStatusError) : qtTheme.qtColor(.qtAirLabelTertiary))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("译文需要改进")
            }

            Text("本译文由 AI 提供，可能存在偏差，请酌情参考。")
                .font(.system(size: 10))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .fixedSize(horizontal: false, vertical: true)

            Divider()
                .overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.5))

            HStack(spacing: 0) {
                qtToolbarButton("复制", "doc.on.doc", qtAction: {
                    UIPasteboard.general.string = qtModel.qtOutputText
                })
                qtToolbarButton("展开", "arrow.up.left.and.arrow.down.right", qtAction: qtOnExpand)
                qtToolbarButton("分享", "square.and.arrow.up", qtAction: qtOnShare)
                qtToolbarButton(
                    qtModel.qtIsFavorite ? "已收藏" : "收藏",
                    qtModel.qtIsFavorite ? "star.fill" : "star",
                    qtAction: {
                        qtModel.qtToggleFavorite(qtApp: qtApp)
                    }
                )
                qtToolbarButton("朗读", "play.fill", qtAction: qtOnSpeak)
                qtToolbarButton("更多", "ellipsis", qtAction: qtOnMore)
            }
        }
        .padding(18)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(qtTheme.qtColor(.qtAirSeparator).opacity(0.5), lineWidth: 0.5)
        )
    }

    private func qtToolbarButton(_ qtTitle: String, _ qtIcon: String, qtAction: @escaping () -> Void) -> some View {
        Button(action: qtAction) {
            VStack(spacing: 5) {
                Image(systemName: qtIcon)
                    .font(.system(size: 15, weight: .medium))
                Text(qtTitle)
                    .font(.system(size: 9, weight: .medium))
            }
            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

struct QTContextDetailSheet: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @Environment(\.dismiss) private var qtDismiss
    let qtSection: QTContextualSection
    let qtOnRetry: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                QTAppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 8) {
                            Image(systemName: qtSection.qtCategory.qtIcon)
                                .foregroundStyle(qtTheme.qtColor(.qtAirActionPurple))
                            Text(qtSection.qtCategory.qtTitle)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        }
                        if qtSection.qtIsLoading {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text("正在获取 \(qtSection.qtCategory.qtTitle)…")
                            }
                            .padding(.vertical, 20)
                        } else if let qtError = qtSection.qtError {
                            QTErrorBanner(qtMessage: qtError)
                            Button("重试", action: qtOnRetry)
                                .font(.system(size: 14, weight: .semibold))
                        } else if qtSection.qtRows.isEmpty {
                            Text("暂无内容")
                                .font(.system(size: 14))
                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(qtSection.qtRows.enumerated()), id: \.offset) { qtIndex, qtRow in
                                    HStack(alignment: .top, spacing: 10) {
                                        ForEach(Array(qtRow.prefix(3).enumerated()), id: \.offset) { _, qtColumn in
                                            Text(qtColumn)
                                                .font(.system(size: 13, weight: .regular))
                                                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                    }
                                    .padding(.vertical, 10)
                                    if qtIndex < qtSection.qtRows.count - 1 {
                                        Divider().overlay(qtTheme.qtColor(.qtAirSeparator).opacity(0.35))
                                    }
                                }
                            }
                            .padding(.horizontal, 12)
                            .background(qtTheme.qtColor(.qtAirBackgroundPure))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                    .padding(16)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .overlay(alignment: .topTrailing) {
                Button {
                    qtDismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .frame(width: 34, height: 34)
                        .background(qtTheme.qtColor(.qtAirQuaternaryFill))
                        .clipShape(Circle())
                }
                .padding(16)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
