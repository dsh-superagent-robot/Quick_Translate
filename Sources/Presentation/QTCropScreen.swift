// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

struct QTCropScreen: View {
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtNavigator: QTNavigator
    @Environment(\.dismiss) private var qtDismiss

    let qtImage: UIImage
    let qtSource: QTBatchSource
    let qtTarget: QTLanguage

    @State private var qtCorners: [CGPoint] = [
        CGPoint(x: 0.06, y: 0.06),
        CGPoint(x: 0.94, y: 0.06),
        CGPoint(x: 0.06, y: 0.94),
        CGPoint(x: 0.94, y: 0.94)
    ]
    @State private var qtResult: QTCropResult?
    @State private var qtIsCropping = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button {
                        qtDismiss()
                    } label: {
                        Image(systemName: "chevron.backward")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                    Spacer()
                    VStack(spacing: 2) {
                        Text("调整裁剪区域")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("拖动四角，只翻译选中的文字")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    Spacer()
                    Button {
                        qtCorners = [
                            CGPoint(x: 0.06, y: 0.06),
                            CGPoint(x: 0.94, y: 0.06),
                            CGPoint(x: 0.06, y: 0.94),
                            CGPoint(x: 0.94, y: 0.94)
                        ]
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(.white.opacity(0.14))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                HStack(spacing: 8) {
                    Text("\(qtApp.qtSettings.qtSourceLanguage.qtFlag) \(qtApp.qtSettings.qtSourceLanguage.qtChineseName)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text("\(qtTarget.qtFlag) \(qtTarget.qtChineseName)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .padding(.top, 10)

                GeometryReader { qtProxy in
                    let qtRect = qtFittedRect(in: qtProxy.size)
                    ZStack {
                        Image(uiImage: qtImage)
                            .resizable()
                            .scaledToFit()
                            .frame(width: qtProxy.size.width, height: qtProxy.size.height)
                        qtQuadOverlay(qtRect)
                    }
                }
                .padding(.vertical, 16)

                Button {
                    qtCropAndTranslate()
                } label: {
                    HStack(spacing: 7) {
                        if qtIsCropping {
                            ProgressView().tint(.white).scaleEffect(0.8)
                        }
                        Text(qtIsCropping ? "处理中" : "翻译")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(qtTheme.qtColor(.qtAirAction))
                    .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
                }
                .disabled(qtIsCropping)
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $qtResult) { qtPayload in
            QTCameraResultScreen(
                qtImage: qtPayload.qtImage,
                qtSource: qtSource,
                qtTarget: qtTarget
            ) {
                qtDismiss()
            }
            .environmentObject(qtTheme)
            .environmentObject(qtApp)
            .environmentObject(qtNavigator)
        }
    }

    private func qtQuadOverlay(_ qtRect: CGRect) -> some View {
        ZStack {
            Path { qtPath in
                let qtPoints = qtCorners.map {
                    CGPoint(x: qtRect.minX + $0.x * qtRect.width, y: qtRect.minY + $0.y * qtRect.height)
                }
                guard qtPoints.count == 4 else { return }
                qtPath.move(to: qtPoints[0])
                qtPath.addLine(to: qtPoints[1])
                qtPath.addLine(to: qtPoints[3])
                qtPath.addLine(to: qtPoints[2])
                qtPath.closeSubpath()
            }
            .fill(qtTheme.qtColor(.qtAirAction).opacity(0.12))
            Path { qtPath in
                let qtPoints = qtCorners.map {
                    CGPoint(x: qtRect.minX + $0.x * qtRect.width, y: qtRect.minY + $0.y * qtRect.height)
                }
                guard qtPoints.count == 4 else { return }
                qtPath.move(to: qtPoints[0])
                qtPath.addLine(to: qtPoints[1])
                qtPath.addLine(to: qtPoints[3])
                qtPath.addLine(to: qtPoints[2])
                qtPath.closeSubpath()
            }
            .stroke(qtTheme.qtColor(.qtAirAction), lineWidth: 2)
            ForEach(Array(qtCorners.enumerated()), id: \.offset) { qtIndex, qtCorner in
                Circle()
                    .fill(.white)
                    .overlay(Circle().stroke(qtTheme.qtColor(.qtAirAction), lineWidth: 2))
                    .frame(width: 22, height: 22)
                    .position(
                        x: qtRect.minX + qtCorner.x * qtRect.width,
                        y: qtRect.minY + qtCorner.y * qtRect.height
                    )
                    .gesture(
                        DragGesture()
                            .onChanged { qtValue in
                                let qtX = min(1, max(0, (qtValue.location.x - qtRect.minX) / max(1, qtRect.width)))
                                let qtY = min(1, max(0, (qtValue.location.y - qtRect.minY) / max(1, qtRect.height)))
                                qtCorners[qtIndex] = CGPoint(x: qtX, y: qtY)
                            }
                    )
            }
        }
    }

    private func qtFittedRect(in qtSize: CGSize) -> CGRect {
        let qtImageSize = qtImage.size
        guard qtImageSize.width > 0, qtImageSize.height > 0 else {
            return CGRect(origin: .zero, size: qtSize)
        }
        let qtScale = min(qtSize.width / qtImageSize.width, qtSize.height / qtImageSize.height)
        let qtWidth = qtImageSize.width * qtScale
        let qtHeight = qtImageSize.height * qtScale
        return CGRect(
            x: (qtSize.width - qtWidth) / 2,
            y: (qtSize.height - qtHeight) / 2,
            width: qtWidth,
            height: qtHeight
        )
    }

    private func qtCropAndTranslate() {
        guard !qtIsCropping else { return }
        qtIsCropping = true
        Task {
            defer { qtIsCropping = false }
            guard let qtCropped = qtRenderCrop() else {
                qtNavigator.qtShowToast("裁剪失败，请调整选区后重试")
                return
            }
            qtResult = QTCropResult(qtImage: qtCropped)
        }
    }

    private func qtRenderCrop() -> UIImage? {
        guard let qtCGImage = qtImage.cgImage else { return nil }
        let qtWidth = CGFloat(qtCGImage.width)
        let qtHeight = CGFloat(qtCGImage.height)
        let qtPoints = qtCorners.map {
            CGPoint(x: $0.x * qtWidth, y: (1 - $0.y) * qtHeight)
        }
        let qtMinX = qtPoints.map(\.x).min() ?? 0
        let qtMaxX = qtPoints.map(\.x).max() ?? 0
        let qtMinY = qtPoints.map(\.y).min() ?? 0
        let qtMaxY = qtPoints.map(\.y).max() ?? 0
        if qtMaxX - qtMinX <= 10 || qtMaxY - qtMinY <= 10 {
            return qtImage
        }
        let qtCIImage = CIImage(cgImage: qtCGImage)
        let qtFilter = CIFilter.perspectiveCorrection()
        qtFilter.inputImage = qtCIImage
        qtFilter.topLeft = qtPoints[0]
        qtFilter.topRight = qtPoints[1]
        qtFilter.bottomLeft = qtPoints[2]
        qtFilter.bottomRight = qtPoints[3]
        guard let qtOutput = qtFilter.outputImage else { return nil }
        let qtContext = CIContext()
        guard let qtRendered = qtContext.createCGImage(qtOutput, from: qtOutput.extent) else { return nil }
        let qtResultImage = UIImage(cgImage: qtRendered)
        let qtMaxSide = max(qtResultImage.size.width, qtResultImage.size.height)
        guard qtMaxSide > 1000 else { return qtResultImage }
        let qtScale = 1000 / qtMaxSide
        let qtNewSize = CGSize(width: qtResultImage.size.width * qtScale, height: qtResultImage.size.height * qtScale)
        let qtRenderer = UIGraphicsImageRenderer(size: qtNewSize)
        return qtRenderer.image { _ in
            qtResultImage.draw(in: CGRect(origin: .zero, size: qtNewSize))
        }
    }
}

struct QTCropResult: Identifiable {
    let qtId = UUID()
    let qtImage: UIImage
    var id: UUID { qtId }
}
