// Architecture: EventDrivenState
// Layer: Presentation
import SwiftUI
import UIKit
import AVFoundation
import PhotosUI

@MainActor
final class QTCameraController: NSObject, ObservableObject, @unchecked Sendable {
    @Published private(set) var qtIsAuthorized = false
    @Published private(set) var qtIsRunning = false
    @Published private(set) var qtHasDevice = false
    @Published private(set) var qtCapturedImage: UIImage?
    @Published var qtFlashMode: AVCaptureDevice.FlashMode = .off
    @Published var qtIsUsingFrontCamera = false
    @Published var qtError: String?

    nonisolated(unsafe) let qtSession = AVCaptureSession()
    private let qtPhotoOutput = AVCapturePhotoOutput()
    private var qtCurrentInput: AVCaptureDeviceInput?
    private var qtCaptureContinuation: CheckedContinuation<UIImage?, Never>?
    private let qtQueue = DispatchQueue(label: "qt.camera.session")
    private var qtConfigured = false

    func qtCheckAuthorization() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            qtIsAuthorized = true
            qtConfigure()
            qtStart()
        case .notDetermined:
            let qtGranted = await AVCaptureDevice.requestAccess(for: .video)
            qtIsAuthorized = qtGranted
            if qtGranted {
                qtConfigure()
                qtStart()
            }
        default:
            qtIsAuthorized = false
        }
    }

    private func qtConfigure() {
        guard !qtConfigured else { return }
        qtConfigured = true
        qtSession.beginConfiguration()
        qtSession.sessionPreset = .photo
        defer { qtSession.commitConfiguration() }
        guard let qtDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let qtInput = try? AVCaptureDeviceInput(device: qtDevice) else {
            qtHasDevice = false
            return
        }
        qtHasDevice = true
        if qtSession.canAddInput(qtInput) {
            qtSession.addInput(qtInput)
            qtCurrentInput = qtInput
        }
        if qtSession.canAddOutput(qtPhotoOutput) {
            qtSession.addOutput(qtPhotoOutput)
        }
    }

    func qtStart() {
        guard qtIsAuthorized, qtHasDevice, !qtIsRunning else { return }
        qtIsRunning = true
        let qtSession = self.qtSession
        qtQueue.async {
            if !qtSession.isRunning { qtSession.startRunning() }
        }
    }

    func qtStop() {
        guard qtIsRunning else { return }
        qtIsRunning = false
        let qtSession = self.qtSession
        qtQueue.async {
            if qtSession.isRunning { qtSession.stopRunning() }
        }
    }

    func qtCycleFlash() {
        switch qtFlashMode {
        case .off: qtFlashMode = .on
        case .on: qtFlashMode = .auto
        case .auto: qtFlashMode = .off
        @unknown default: qtFlashMode = .off
        }
    }

    var qtFlashIcon: String {
        switch qtFlashMode {
        case .on: "bolt.fill"
        case .auto: "bolt.badge.automatic.fill"
        default: "bolt.slash.fill"
        }
    }

    func qtSwitchCamera() {
        guard let qtCurrent = qtCurrentInput else { return }
        let qtNewPosition: AVCaptureDevice.Position = qtIsUsingFrontCamera ? .back : .front
        guard let qtDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: qtNewPosition),
              let qtNewInput = try? AVCaptureDeviceInput(device: qtDevice) else {
            qtError = "无法切换摄像头"
            return
        }
        qtSession.beginConfiguration()
        qtSession.removeInput(qtCurrent)
        if qtSession.canAddInput(qtNewInput) {
            qtSession.addInput(qtNewInput)
            qtCurrentInput = qtNewInput
            qtIsUsingFrontCamera.toggle()
        } else {
            qtSession.addInput(qtCurrent)
        }
        qtSession.commitConfiguration()
    }

    func qtCapturePhoto() async -> UIImage? {
        guard qtIsAuthorized, qtIsRunning else { return nil }
        return await withCheckedContinuation { qtContinuation in
            qtCaptureContinuation = qtContinuation
            let qtSettings = AVCapturePhotoSettings()
            if qtPhotoOutput.supportedFlashModes.contains(qtFlashMode) {
                qtSettings.flashMode = qtFlashMode
            }
            qtPhotoOutput.capturePhoto(with: qtSettings, delegate: self)
        }
    }
}

extension QTCameraController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let qtImage = photo.fileDataRepresentation().flatMap { UIImage(data: $0) }
        Task { @MainActor in
            self.qtCaptureContinuation?.resume(returning: qtImage)
            self.qtCaptureContinuation = nil
            if let error {
                self.qtError = error.localizedDescription
            }
        }
    }
}

struct QTCameraPreview: UIViewRepresentable {
    let qtSession: AVCaptureSession

    func makeUIView(context: Context) -> QTCameraPreviewView {
        let qtView = QTCameraPreviewView()
        qtView.qtPreviewLayer.session = qtSession
        qtView.qtPreviewLayer.videoGravity = .resizeAspectFill
        qtView.backgroundColor = .black
        return qtView
    }

    func updateUIView(_ uiView: QTCameraPreviewView, context: Context) {}

    final class QTCameraPreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var qtPreviewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

struct QTCameraScreen: View {
    @EnvironmentObject private var qtApp: QTAppContext
    @EnvironmentObject private var qtTheme: QTThemeManager
    @EnvironmentObject private var qtNavigator: QTNavigator
    @EnvironmentObject private var qtSettings: QTAppSettings

    @StateObject private var qtCamera = QTCameraController()
    @State private var qtPhotoItem: PhotosPickerItem?
    @State private var qtEditing: QTEditableImage?
    @State private var qtIsCapturing = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if qtCamera.qtIsAuthorized, qtCamera.qtHasDevice {
                QTCameraPreview(qtSession: qtCamera.qtSession)
                    .ignoresSafeArea()
            }
            LinearGradient(
                colors: [.black.opacity(0.55), .clear, .clear, .black.opacity(0.7)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            VStack {
                qtTopBar
                Spacer()
                if !qtCamera.qtIsAuthorized {
                    qtPermissionOverlay
                } else if !qtCamera.qtHasDevice {
                    qtNoDeviceOverlay
                } else {
                    qtCaptureBar
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .task {
            await qtCamera.qtCheckAuthorization()
        }
        .onDisappear {
            qtCamera.qtStop()
        }
        .onChange(of: qtPhotoItem) { qtItem in
            guard let qtItem else { return }
            Task {
                if let qtData = try? await qtItem.loadTransferable(type: Data.self),
                   let qtImage = UIImage(data: qtData) {
                    qtEditing = QTEditableImage(qtImage: qtImage.qtNormalizedImage(), qtSource: .photoLibrary)
                }
            }
        }
        .fullScreenCover(item: $qtEditing) { qtEditable in
            QTCropScreen(
                qtImage: qtEditable.qtImage,
                qtSource: qtEditable.qtSource,
                qtTarget: qtSettings.qtTargetLanguage
            )
            .environmentObject(qtTheme)
            .environmentObject(qtApp)
            .environmentObject(qtNavigator)
        }
    }

    private var qtTopBar: some View {
        HStack {
            Button {
                qtNavigator.qtPop()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.black.opacity(0.28))
                    .clipShape(Circle())
            }
            .accessibilityIdentifier("camera.close")
            Spacer()
            Button {
                qtCamera.qtCycleFlash()
            } label: {
                Image(systemName: qtCamera.qtFlashIcon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.black.opacity(0.28))
                    .clipShape(Circle())
            }
            Button {
                qtCamera.qtSwitchCamera()
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath.camera")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.black.opacity(0.28))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    private var qtCaptureBar: some View {
        HStack {
            PhotosPicker(selection: $qtPhotoItem, matching: .images) {
                Image(systemName: "photo.on.rectangle")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }
            .accessibilityIdentifier("camera.library")
            Spacer()
            Button {
                guard !qtIsCapturing else { return }
                qtIsCapturing = true
                Task {
                    defer { qtIsCapturing = false }
                    if let qtImage = await qtCamera.qtCapturePhoto() {
                        qtEditing = QTEditableImage(qtImage: qtImage.qtNormalizedImage(), qtSource: .camera)
                    }
                }
            } label: {
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.85), lineWidth: 4)
                        .frame(width: 78, height: 78)
                    Circle()
                        .fill(.white)
                        .frame(width: 62, height: 62)
                    if qtIsCapturing {
                        ProgressView().tint(.black)
                    }
                }
            }
            .accessibilityIdentifier("camera.shutter")
            Spacer()
            VStack(spacing: 4) {
                Image(systemName: "character.bubble")
                    .font(.system(size: 19))
                Text("文字")
                    .font(.system(size: 9, weight: .medium))
            }
            .foregroundStyle(.white)
            .frame(width: 52, height: 52)
            .background(.black.opacity(0.28))
            .clipShape(Circle())
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 28)
    }

    private var qtPermissionOverlay: some View {
        VStack(spacing: 14) {
            Image(systemName: "camera.fill")
                .font(.system(size: 44, weight: .medium))
                .foregroundStyle(.white.opacity(0.8))
            Text("相机权限未开启")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
            Text("请在系统设置中允许便捷翻译使用相机，或从相册选择图片。")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button("前往设置") {
                if let qtURL = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(qtURL)
                }
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 22)
            .frame(height: 40)
            .background(.white)
            .clipShape(Capsule())
            PhotosPicker(selection: $qtPhotoItem, matching: .images) {
                Text("从相册选择")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .frame(height: 40)
                    .background(.white.opacity(0.16))
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }

    private var qtNoDeviceOverlay: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera.fill")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.7))
            Text("相机不可用")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
            Text("当前设备没有可用摄像头，可从相册选择图片进行翻译。")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            PhotosPicker(selection: $qtPhotoItem, matching: .images) {
                Text("从相册选择")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 22)
                    .frame(height: 40)
                    .background(.white)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
}

extension UIImage {
    func qtNormalizedImage() -> UIImage {
        guard imageOrientation != .up else { return self }
        let qtFormat = UIGraphicsImageRendererFormat()
        qtFormat.scale = scale
        qtFormat.opaque = false
        let qtRenderer = UIGraphicsImageRenderer(size: size, format: qtFormat)
        return qtRenderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

struct QTEditableImage: Identifiable {
    let qtId = UUID()
    let qtImage: UIImage
    let qtSource: QTBatchSource
    var id: UUID { qtId }
}
