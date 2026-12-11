// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit

struct QTHistoryScreen: View {
    enum QTTab: Int {
        case qtHistory = 0
        case qtFavorites = 1
    }

    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator

    let qtInitialTab: QTTab
    @State private var qtTab: QTTab
    @State private var qtSearch = ""
    @State private var qtIsSelecting = false
    @State private var qtSelected: Set<UUID> = []
    @State private var qtShowsDeleteAll = false
    @State private var qtShowsDeleteSelected = false
    @State private var qtShowsShare = false
    @State private var qtShareItems: [Any] = []
    @State private var qtIsExporting = false

    init(qtInitialTab: QTTab) {
        self.qtInitialTab = qtInitialTab
        _qtTab = State(initialValue: qtInitialTab)
    }

    private var qtAllItems: [QTTranslationRecord] {
        qtTab == .qtHistory ? qtApp.qtHistory : qtApp.qtFavorites
    }

    private var qtItems: [QTTranslationRecord] {
        let qtQuery = qtSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtQuery.isEmpty else { return qtAllItems }
        return qtAllItems.filter {
            $0.sourceText.localizedCaseInsensitiveContains(qtQuery) ||
            $0.targetText.localizedCaseInsensitiveContains(qtQuery)
        }
    }

    var body: some View {
        ZStack {
            QTAppBackground()
            VStack(spacing: 0) {
                QTPageHeader(
                    qtTitle: qtTab == .qtHistory ? "历史记录" : "我的收藏",
                    qtSubtitle: "\(qtAllItems.count) 条记录",
                    qtTrailing: { qtMoreMenu }
                )
                Picker("", selection: $qtTab) {
                    Text("历史").tag(QTTab.qtHistory)
                    Text("收藏").tag(QTTab.qtFavorites)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)

                QTSearchBar(qtText: $qtSearch, qtPlaceholder: "搜索原文或译文")
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)

                if qtItems.isEmpty {
                    Spacer()
                    QTEmptyStateView(
                        qtIcon: qtTab == .qtFavorites ? "star" : "clock.arrow.circlepath",
                        qtTitle: qtEmptyTitle,
                        qtSubtitle: qtEmptySubtitle
                    )
                    Spacer()
                } else {
                    List {
                        ForEach(qtItems) { qtRecord in
                            qtRow(qtRecord)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        Task { await qtApp.qtDelete(qtRecord) }
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                    Button {
                                        Task { await qtApp.qtToggleFavorite(qtRecord) }
                                    } label: {
                                        Label(qtRecord.isFavorite ? "取消收藏" : "收藏", systemImage: qtRecord.isFavorite ? "star.slash" : "star")
                                    }
                                    .tint(qtTheme.qtColor(.qtAirStatusWarning))
                                }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if qtIsSelecting {
                qtSelectionBar
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .confirmationDialog("删除全部记录？", isPresented: $qtShowsDeleteAll, titleVisibility: .visible) {
            Button("清空", role: .destructive) {
                Task { await qtApp.qtClearHistory() }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("此操作不可撤销。")
        }
        .confirmationDialog("删除选中的 \(qtSelected.count) 条记录？", isPresented: $qtShowsDeleteSelected, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                Task {
                    for qtID in qtSelected {
                        if let qtRecord = qtApp.qtRecord(qtID) {
                            await qtApp.qtDelete(qtRecord)
                        }
                    }
                    qtSelected.removeAll()
                    qtIsSelecting = false
                }
            }
            Button("取消", role: .cancel) {}
        }
        .sheet(isPresented: $qtShowsShare) {
            QTShareSheet(qtItems: qtShareItems)
        }
        .overlay {
            if qtIsExporting {
                QTHUDView(qtMessage: "正在生成 PDF…", qtIcon: "doc.badge.arrow.up")
            }
        }
        .onChange(of: qtTab) { _ in
            qtSelected.removeAll()
            qtIsSelecting = false
        }
    }

    private var qtEmptyTitle: String {
        if !qtSearch.isEmpty { return "没有找到相关翻译" }
        return qtTab == .qtFavorites
            ? "收藏的翻译会显示在这里"
            : "完成第一次翻译后，记录会显示在这里"
    }

    private var qtEmptySubtitle: String {
        if !qtSearch.isEmpty { return "换个关键词再试试" }
        return qtTab == .qtFavorites
            ? "在译文卡片上点按星标即可收藏"
            : "文本、拍照、语音与对话翻译都会自动保存"
    }

    private var qtMoreMenu: some View {
        Menu {
            Button(qtIsSelecting ? "完成选择" : "选择记录") {
                qtIsSelecting.toggle()
                if !qtIsSelecting { qtSelected.removeAll() }
            }
            Button("导出全部 PDF") { qtExportPDF(qtAllItems) }
            Button("删除全部", role: .destructive) { qtShowsDeleteAll = true }
        } label: {
            Image(systemName: "ellipsis.circle.fill")
                .font(.system(size: 21))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
        }
        .accessibilityIdentifier("history.more")
    }

    private func qtRow(_ qtRecord: QTTranslationRecord) -> some View {
        Button {
            if qtIsSelecting {
                if qtSelected.contains(qtRecord.id) {
                    qtSelected.remove(qtRecord.id)
                } else {
                    qtSelected.insert(qtRecord.id)
                }
            } else {
                qtNavigator.qtPush(.qtReadingMode(qtRecord.id))
            }
        } label: {
            HStack(spacing: 12) {
                if qtIsSelecting {
                    Image(systemName: qtSelected.contains(qtRecord.id) ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(qtRecord.qtLanguagePairTitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        Text(qtRecord.source.qtTitle)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(qtTheme.qtColor(.qtAirAction))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(qtTheme.qtColor(.qtAirAction).opacity(0.09))
                            .clipShape(Capsule())
                        Spacer()
                        if qtRecord.isFavorite {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(qtTheme.qtColor(.qtAirStatusWarning))
                        }
                    }
                    Text(qtRecord.sourceText)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .lineLimit(1)
                    Text(qtRecord.targetText)
                        .font(.system(size: 14))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .lineLimit(1)
                }
            }
            .padding(14)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                UIPasteboard.general.string = qtRecord.targetText
                qtNavigator.qtShowToast("已复制译文")
            } label: {
                Label("复制译文", systemImage: "doc.on.doc")
            }
            Button {
                qtShareItems = [qtApp.qtShareText(qtRecord)]
                qtShowsShare = true
            } label: {
                Label("分享", systemImage: "square.and.arrow.up")
            }
            Button(role: .destructive) {
                Task { await qtApp.qtDelete(qtRecord) }
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
        .accessibilityIdentifier("history.row.\(qtRecord.id.uuidString)")
    }

    private var qtSelectionBar: some View {
        HStack(spacing: 10) {
            Text("已选 \(qtSelected.count) 条")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            Spacer()
            Button("导出") {
                qtExportPDF(qtAllItems.filter { qtSelected.contains($0.id) })
            }
            .disabled(qtSelected.isEmpty)
            Button("删除") { qtShowsDeleteSelected = true }
                .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
                .disabled(qtSelected.isEmpty)
            Button("取消") {
                qtSelected.removeAll()
                qtIsSelecting = false
            }
        }
        .font(.system(size: 14, weight: .semibold))
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, ignoresSafeAreaEdges: .bottom)
    }

    private func qtExportPDF(_ qtRecords: [QTTranslationRecord]) {
        guard !qtRecords.isEmpty else {
            qtNavigator.qtShowToast("没有可导出的记录")
            return
        }
        qtIsExporting = true
        Task {
            defer { qtIsExporting = false }
            do {
                let qtURL = try QTPDFExporter.qtMakePDF(qtRecords, qtName: "便捷翻译-记录")
                qtShareItems = [qtURL]
                qtShowsShare = true
            } catch {
                qtNavigator.qtShowToast(QTLocalizedErrors.qtMessage(error))
            }
        }
    }
}
