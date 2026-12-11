// Architecture: EventDrivenState
// Layer: DesignSystem
import SwiftUI

struct QTAppBackground: View {
    @EnvironmentObject private var qtTheme: QTThemeManager

    var body: some View {
        qtTheme.qtBackgroundGradient
            .ignoresSafeArea()
    }
}

struct QTPageHeader: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @Environment(\.dismiss) private var qtDismiss
    let qtTitle: String
    var qtSubtitle: String?
    var qtTrailing: AnyView?
    var qtShowsBack: Bool = true
    var qtOnBack: (() -> Void)?

    init(
        qtTitle: String,
        qtSubtitle: String? = nil,
        qtShowsBack: Bool = true,
        qtOnBack: (() -> Void)? = nil,
        @ViewBuilder qtTrailing: () -> some View = { EmptyView() }
    ) {
        self.qtTitle = qtTitle
        self.qtSubtitle = qtSubtitle
        self.qtShowsBack = qtShowsBack
        self.qtOnBack = qtOnBack
        self.qtTrailing = AnyView(qtTrailing())
    }

    var body: some View {
        HStack(spacing: 12) {
            if qtShowsBack {
                Button {
                    if let qtOnBack { qtOnBack() } else { qtDismiss() }
                } label: {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                        .frame(width: 44, height: 44)
                        .background(qtTheme.qtColor(.qtAirBackgroundSecondary).opacity(0.85))
                        .clipShape(Circle())
                }
                .accessibilityIdentifier("qt.back.button")
                .accessibilityLabel("返回")
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(qtTitle)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                    .lineLimit(1)
                if let qtSubtitle {
                    Text(qtSubtitle)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            qtTrailing
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

struct QTScreen<Content: View>: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtTitle: String
    var qtSubtitle: String?
    var qtShowsBack: Bool = true
    var qtOnBack: (() -> Void)?
    var qtTrailing: AnyView?
    @ViewBuilder let qtContent: () -> Content

    init(
        qtTitle: String,
        qtSubtitle: String? = nil,
        qtShowsBack: Bool = true,
        qtOnBack: (() -> Void)? = nil,
        qtTrailing: AnyView? = nil,
        @ViewBuilder qtContent: @escaping () -> Content
    ) {
        self.qtTitle = qtTitle
        self.qtSubtitle = qtSubtitle
        self.qtShowsBack = qtShowsBack
        self.qtOnBack = qtOnBack
        self.qtTrailing = qtTrailing
        self.qtContent = qtContent
    }

    var body: some View {
        ZStack {
            QTAppBackground()
            VStack(spacing: 0) {
                QTPageHeader(
                    qtTitle: qtTitle,
                    qtSubtitle: qtSubtitle,
                    qtShowsBack: qtShowsBack,
                    qtOnBack: qtOnBack,
                    qtTrailing: { qtTrailing ?? AnyView(EmptyView()) }
                )
                qtContent()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }
}

struct QTCard<Content: View>: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    var qtPadding: CGFloat = 16
    var qtRadius: CGFloat = 24
    @ViewBuilder let qtContent: () -> Content

    var body: some View {
        qtContent()
            .padding(qtPadding)
            .background(qtTheme.qtColor(.qtAirBackgroundPure))
            .clipShape(RoundedRectangle(cornerRadius: qtRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: qtRadius, style: .continuous)
                    .stroke(qtTheme.qtColor(.qtAirSeparator).opacity(0.5), lineWidth: 0.5)
            )
    }
}

struct QTPrimaryButton: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtTitle: String
    var qtIcon: String?
    var qtDisabled: Bool = false
    var qtLoading: Bool = false
    let qtAction: () -> Void

    var body: some View {
        Button(action: qtAction) {
            HStack(spacing: 8) {
                if qtLoading {
                    ProgressView().tint(.white)
                } else if let qtIcon {
                    Image(systemName: qtIcon)
                }
                Text(qtTitle)
                    .font(.system(size: 17, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(qtTheme.qtColor(.qtAirAction))
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .opacity(qtDisabled ? 0.45 : 1)
        }
        .buttonStyle(.plain)
        .disabled(qtDisabled || qtLoading)
    }
}

struct QTGlassCircleButton: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtIcon: String
    var qtSize: CGFloat = 44
    var qtSelected: Bool = false
    let qtAction: () -> Void

    var body: some View {
        Button(action: qtAction) {
            Image(systemName: qtIcon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(qtSelected ? Color.white : qtTheme.qtColor(.qtAirLabelSecondary))
                .frame(width: qtSize, height: qtSize)
                .background(
                    qtSelected
                        ? AnyShapeStyle(qtTheme.qtColor(.qtAirAction))
                        : AnyShapeStyle(.ultraThinMaterial)
                )
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

struct QTPillLabel: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtText: String
    var qtColor: Color?

    var body: some View {
        Text(qtText)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(qtColor ?? qtTheme.qtColor(.qtAirAction))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background((qtColor ?? qtTheme.qtColor(.qtAirAction)).opacity(0.12))
            .clipShape(Capsule())
    }
}

struct QTSectionHeader: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtTitle: String
    var qtActionTitle: String?
    var qtAction: (() -> Void)?

    var body: some View {
        HStack {
            Text(qtTitle)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                .textCase(nil)
            Spacer()
            if let qtActionTitle, let qtAction {
                Button(qtActionTitle, action: qtAction)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(qtTheme.qtColor(.qtAirAction))
            }
        }
        .padding(.horizontal, 4)
    }
}

struct QTSegmentedControl: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtItems: [String]
    @Binding var qtSelection: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(qtItems.enumerated()), id: \.offset) { qtIndex, qtItem in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { qtSelection = qtIndex }
                } label: {
                    Text(qtItem)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(
                            qtSelection == qtIndex
                                ? Color.white
                                : qtTheme.qtColor(.qtAirLabelSecondary)
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background(
                            qtSelection == qtIndex
                                ? qtTheme.qtColor(.qtAirAction)
                                : Color.clear
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(qtTheme.qtColor(.qtAirQuaternaryFill))
        .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
    }
}

struct QTEmptyStateView: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtIcon: String
    let qtTitle: String
    var qtSubtitle: String?

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: qtIcon)
                .font(.system(size: 38, weight: .regular))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            Text(qtTitle)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
                .multilineTextAlignment(.center)
            if let qtSubtitle {
                Text(qtSubtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
}

struct QTHUDView: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtMessage: String
    var qtIcon: String = "exclamationmark.circle.fill"

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: qtIcon)
                .font(.system(size: 18, weight: .semibold))
            Text(qtMessage)
                .font(.system(size: 15, weight: .semibold))
                .multilineTextAlignment(.leading)
        }
        .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
        .padding(.horizontal, 24)
    }
}

struct QTSearchBar: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @Binding var qtText: String
    var qtPlaceholder: String = "搜索"

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
            TextField(qtPlaceholder, text: $qtText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(qtTheme.qtColor(.qtAirLabelSecondary))
            if !qtText.isEmpty {
                Button {
                    qtText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(qtTheme.qtColor(.qtAirLabelTertiary))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 42)
        .background(qtTheme.qtColor(.qtAirBackgroundSecondary))
        .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .stroke(qtTheme.qtColor(.qtAirSeparator).opacity(0.5), lineWidth: 0.5)
        )
    }
}

struct QTShareSheet: UIViewControllerRepresentable {
    let qtItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: qtItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct QTErrorBanner: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtMessage: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
            Text(qtMessage)
                .font(.system(size: 13, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(qtTheme.qtColor(.qtAirStatusError))
        .padding(12)
        .background(qtTheme.qtColor(.qtAirStatusError).opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct QTWaveformView: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    let qtLevels: [CGFloat]
    var qtColor: Color?

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            ForEach(Array(qtLevels.enumerated()), id: \.offset) { _, qtLevel in
                Capsule()
                    .fill(qtColor ?? qtTheme.qtColor(.qtAirAction))
                    .frame(width: 4, height: max(4, 6 + qtLevel * 38))
            }
        }
        .frame(height: 44)
        .animation(.easeInOut(duration: 0.16), value: qtLevels)
    }
}
