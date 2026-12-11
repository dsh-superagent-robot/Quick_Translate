// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTReadingModeScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator
    @Environment(\.dismiss) private var qtDismiss

    let qtRecordID: UUID
    @State private var qtShowsShare = false
    @State private var qtShareItems: [Any] = []
    @State private var qtMeaning = ""
    @State private var qtIsLoadingMeaning = false
    @State private var qtMeaningError: String?

    private var qtRecord: QTTranslationRecord? { qtApp.qtRecord(qtRecordID) }

    var body: some View {
        ZStack {
            QTAppBackground()
            if let qtRecord {
                VStack(spacing: 0) {
                    QTPageHeader(
                        qtTitle: "阅读模式",
                        qtSubtitle: qtRecord.qtLanguagePairTitle
                    )
                    ScrollView {
                        VStack(spacing: 14) {
                            qtContentCard(qtRecord, qtIsSource: true)
                            qtContentCard(qtRecord, qtIsSource: false)
                            qtMeaningCard
                            qtActions(qtRecord)
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                }
            } else {
                VStack(spacing: 12) {
                    Text("记录已不存在")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    Button("返回") { qtDismiss() }
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .task { await qtLoadMeaning() }
        .sheet(isPresented: $qtShowsShare) { QTShareSheet(qtItems: qtShareItems) }
    }

    private func qtContentCard(_ qtRecord: QTTranslationRecord, qtIsSource: Bool) -> some View {
        let qtText = qtIsSource ? qtRecord.sourceText : qtRecord.targetText
        let qtLanguage = QTLanguage.qtLanguage(for: qtIsSource ? qtRecord.sourceLanguageCode : qtRecord.targetLanguageCode)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(qtIsSource ? "原文" : "译文")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                Spacer()
                HStack(spacing: 5) {
                    Text(qtLanguage?.qtFlag ?? "🌐")
                    Text(qtLanguage?.qtChineseName ?? "自动检测")
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                if !qtIsSource {
                    Button {
                        qtApp.qtSpeech.qtSpeak(
                            qtRecord.targetText,
                            qtLanguageCode: qtLanguage?.qtAppleLocale ?? "en-US",
                            qtSpeed: 0.5
                        )
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                    }
                }
            }
            Text(qtText)
                .font(.system(size: qtIsSource ? 17 : 20, weight: qtIsSource ? .regular : .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            if !qtIsSource, !qtRecord.transliteration.isEmpty {
                Text(qtRecord.transliteration)
                    .font(.system(size: 13))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var qtMeaningCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("含义")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                Spacer()
                if qtIsLoadingMeaning {
                    ProgressView().scaleEffect(0.7)
                } else if qtMeaningError != nil {
                    Button("重试") { Task { await qtLoadMeaning(qtForce: true) } }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                }
            }
            Text(qtMeaning.isEmpty ? (qtMeaningError ?? "正在获取含义…") : qtMeaning)
                .font(.system(size: 15))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(qtTheme.qtColor(.qtAirBackgroundPure))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func qtActions(_ qtRecord: QTTranslationRecord) -> some View {
        HStack(spacing: 10) {
            qtActionButton("doc.on.doc", "复制") {
                UIPasteboard.general.string = qtRecord.targetText
                qtNavigator.qtShowToast("已复制译文")
            }
            qtActionButton(qtRecord.isFavorite ? "star.fill" : "star", qtRecord.isFavorite ? "取消收藏" : "收藏") {
                Task { await qtApp.qtToggleFavorite(qtRecord) }
            }
            qtActionButton("square.and.arrow.up", "分享") {
                qtShareItems = [qtApp.qtShareText(qtRecord)]
                qtShowsShare = true
            }
            qtActionButton("trash", "删除") {
                Task {
                    await qtApp.qtDelete(qtRecord)
                    qtDismiss()
                }
            }
        }
    }

    private func qtActionButton(_ qtIcon: String, _ qtTitle: String, qtAction: @escaping () -> Void) -> some View {
        Button(action: qtAction) {
            VStack(spacing: 4) {
                Image(systemName: qtIcon)
                    .font(.system(size: 16, weight: .medium))
                Text(qtTitle)
                    .font(.system(size: 9, weight: .medium))
            }
            .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func qtLoadMeaning(qtForce: Bool = false) async {
        guard let qtRecord else { return }
        if !qtForce, !qtRecord.meaning.isEmpty {
            qtMeaning = qtRecord.meaning
            return
        }
        guard !qtIsLoadingMeaning else { return }
        qtIsLoadingMeaning = true
        qtMeaningError = nil
        defer { qtIsLoadingMeaning = false }
        do {
            let qtValue = try await qtApp.qtAI.qtMeaning(
                qtSource: qtRecord.sourceText,
                qtTargetLanguage: qtRecord.targetLanguageCode,
                qtTranslation: qtRecord.targetText
            )
            qtMeaning = qtValue
            var qtUpdated = qtRecord
            qtUpdated.meaning = qtValue
            try? await qtApp.qtApply(.qtSave(qtUpdated))
        } catch {
            qtMeaningError = "含义获取失败，请重试"
        }
    }
}
