// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTExpandedTranslationScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator
    @Environment(\.dismiss) private var qtDismiss

    let qtRecordID: UUID
    @State private var qtShowsShare = false
    @State private var qtShareItems: [Any] = []

    private var qtRecord: QTTranslationRecord? { qtApp.qtRecord(qtRecordID) }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black, qtTheme.qtColor(.qtAirAction).opacity(0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            if let qtRecord {
                VStack(spacing: 0) {
                    HStack {
                        Button {
                            qtDismiss()
                        } label: {
                            Image(systemName: "chevron.backward")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(.white.opacity(0.14))
                                .clipShape(Circle())
                        }
                        Spacer()
                        Text(qtRecord.qtLanguagePairTitle)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                        Spacer()
                        Menu {
                            Button("复制译文") { UIPasteboard.general.string = qtRecord.targetText }
                            Button("分享") { qtShare(qtRecord) }
                            Button("导出 PDF") { qtExportPDF(qtRecord) }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(.white.opacity(0.14))
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("原文")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.55))
                                Text(qtRecord.sourceText)
                                    .font(.system(size: 17, weight: .regular))
                                    .foregroundStyle(.white.opacity(0.72))
                                    .textSelection(.enabled)
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                Text("译文")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.55))
                                Text(qtRecord.targetText)
                                    .font(.system(size: 28, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                                if !qtRecord.transliteration.isEmpty {
                                    Text(qtRecord.transliteration)
                                        .font(.system(size: 15))
                                        .foregroundStyle(.white.opacity(0.65))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(24)
                    }

                    HStack(spacing: 14) {
                        qtAction("doc.on.doc", "复制") { UIPasteboard.general.string = qtRecord.targetText }
                        qtAction("square.and.arrow.up", "分享") { qtShare(qtRecord) }
                        qtAction("star", qtRecord.isFavorite ? "取消收藏" : "收藏") {
                            Task { await qtApp.qtToggleFavorite(qtRecord) }
                        }
                        qtAction("speaker.wave.2.fill", "朗读") {
                            qtApp.qtSpeech.qtSpeak(qtRecord.targetText, qtLanguageCode: QTLanguage.qtLanguage(for: qtRecord.targetLanguageCode)?.qtAppleLocale ?? "en-US", qtSpeed: 0.5)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            } else {
                Text("记录已不存在")
                    .foregroundStyle(.white)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $qtShowsShare) {
            QTShareSheet(qtItems: qtShareItems)
        }
        .accessibilityIdentifier("expanded.screen")
    }

    private func qtAction(_ qtIcon: String, _ qtTitle: String, qtAction: @escaping () -> Void) -> some View {
        Button(action: qtAction) {
            VStack(spacing: 5) {
                Image(systemName: qtIcon)
                    .font(.system(size: 18, weight: .medium))
                Text(qtTitle)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(.white.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func qtShare(_ qtRecord: QTTranslationRecord) {
        qtShareItems = [qtApp.qtShareText(qtRecord)]
        qtShowsShare = true
    }

    private func qtExportPDF(_ qtRecord: QTTranslationRecord) {
        do {
            let qtURL = try QTPDFExporter.qtMakePDF([qtRecord], qtName: "便捷翻译-译文")
            qtShareItems = [qtURL]
            qtShowsShare = true
        } catch {
            qtNavigator.qtShowToast(QTLocalizedErrors.qtMessage(error))
        }
    }
}
