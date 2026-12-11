// Architecture: EventDrivenState
// Layer: Application
import Foundation
import Network
import CoreTelephony
import os

@MainActor
final class QTSpeechModelManager: ObservableObject {
    enum QTStatus: Equatable {
        case qtNotDownloaded
        case qtDownloading(Double)
        case qtDownloaded
        case qtFailed(String)

        var qtTitle: String {
            switch self {
            case .qtNotDownloaded: "等待下载"
            case .qtDownloading(let qtProgress): "后台下载中 \(Int(qtProgress * 100))%"
            case .qtDownloaded: "已准备"
            case .qtFailed(let qtMessage): qtMessage
            }
        }

        var qtIsDownloading: Bool {
            if case .qtDownloading = self { return true }
            return false
        }
    }

    static let shared = QTSpeechModelManager()

    @Published private(set) var qtStatus: QTStatus = .qtNotDownloaded
    @Published private(set) var qtNetworkAvailable = true

    private let qtRootURL: URL
    private let qtInstalledMarker: URL
    private let qtMonitor = NWPathMonitor()
    private let qtCellular = CTCellularData()
    private let qtQueue = DispatchQueue(label: "qt.speech.model.monitor")
    private let qtLogger = Logger(subsystem: "com.acomia.acomous.aconative", category: "speech-models")
    private var qtDownloadTask: Task<Void, Never>?
    private var qtIsActive = false
    private var qtStatusRefreshTask: Task<Void, Never>?

    private init() {
        let qtSupport = (try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )) ?? FileManager.default.temporaryDirectory
        let qtBundle = Bundle.main.bundleIdentifier ?? "Quick_Translate"
        qtRootURL = qtSupport
            .appendingPathComponent(qtBundle, isDirectory: true)
            .appendingPathComponent("qt-speech-models", isDirectory: true)
            .appendingPathComponent("v1", isDirectory: true)
        qtInstalledMarker = qtRootURL.appendingPathComponent(".installed")
        try? FileManager.default.createDirectory(at: qtRootURL, withIntermediateDirectories: true)
        if let qtItems = try? FileManager.default.contentsOfDirectory(atPath: qtRootURL.path) {
            for qtItem in qtItems where qtItem.hasPrefix("installing-") {
                try? FileManager.default.removeItem(at: qtRootURL.appendingPathComponent(qtItem))
            }
        }
        qtStatus = qtInstalled() ? .qtDownloaded : .qtNotDownloaded
        qtMonitor.pathUpdateHandler = { [weak self] qtPath in
            Task { @MainActor in
                guard let self else { return }
                self.qtNetworkAvailable = qtPath.status == .satisfied
                if self.qtNetworkAvailable {
                    self.qtStartIfNeeded()
                } else {
                    self.qtDownloadTask?.cancel()
                    self.qtDownloadTask = nil
                }
            }
        }
        qtMonitor.start(queue: qtQueue)
    }

    var qtModelRootURL: URL { qtRootURL }

    func qtUpdateScenePhase(active: Bool) {
        qtIsActive = active
        if active {
            qtStartIfNeeded()
        } else {
            qtDownloadTask?.cancel()
            qtDownloadTask = nil
        }
    }

    func qtRetry() {
        qtStatus = .qtNotDownloaded
        qtStartIfNeeded()
    }

    func qtStartIfNeeded() {
        guard qtIsActive, qtNetworkAvailable else { return }
        guard qtDownloadTask == nil else { return }
        if qtInstalled() {
            qtStatus = .qtDownloaded
            return
        }
        qtDownloadTask = Task { [weak self] in
            guard let self else { return }
            await self.qtRunDownload()
            self.qtDownloadTask = nil
        }
    }

    func qtDirectory(for qtLanguageID: String) -> URL? {
        guard qtInstalled() else { return nil }
        let qtSpec = QTSpeechLanguageRoute.qtUsesExtraModel(qtLanguageID)
            ? QTSpeechModelSpec.qtThaiIndonesian
            : QTSpeechModelSpec.qtMultilingual
        return qtRootURL.appendingPathComponent(qtSpec.qtDirectoryName, isDirectory: true)
    }

    func qtIsInstalled(for qtLanguageID: String) -> Bool {
        guard QTSpeechLanguageRoute.qtIsSupported(qtLanguageID) else { return false }
        return qtDirectory(for: qtLanguageID) != nil
    }

    private func qtInstalled() -> Bool {
        guard FileManager.default.fileExists(atPath: qtInstalledMarker.path) else { return false }
        for qtSpec in QTSpeechModelSpec.qtAll {
            let qtDirectory = qtRootURL.appendingPathComponent(qtSpec.qtDirectoryName, isDirectory: true)
            for qtFile in qtSpec.qtFiles.values {
                let qtPath = qtDirectory.appendingPathComponent(qtFile).path
                guard let qtAttributes = try? FileManager.default.attributesOfItem(atPath: qtPath),
                      let qtSize = (qtAttributes[.size] as? NSNumber)?.int64Value,
                      qtSize > 0 else { return false }
            }
        }
        return true
    }

    private func qtRunDownload() async {
        qtStatus = .qtDownloading(qtCurrentProgress())
        do {
            for qtSpec in QTSpeechModelSpec.qtAll {
                try Task.checkCancellation()
                let qtDirectory = qtRootURL.appendingPathComponent(qtSpec.qtDirectoryName, isDirectory: true)
                if qtDirectoryIsValid(qtDirectory, qtSpec: qtSpec) { continue }
                let qtArchiveURL = qtRootURL.appendingPathComponent(qtSpec.qtArchiveName)
                let qtPartURL = qtRootURL.appendingPathComponent(qtSpec.qtArchiveName + ".part")
                try await qtDownloadArchive(qtSpec: qtSpec, qtPartURL: qtPartURL)
                try Task.checkCancellation()
                let qtPartSize = (try? FileManager.default.attributesOfItem(atPath: qtPartURL.path)[.size] as? NSNumber)?.int64Value ?? 0
                guard qtPartSize == qtSpec.qtByteSize else {
                    try? FileManager.default.removeItem(at: qtPartURL)
                    throw QTSpeechModelError.qtSizeMismatch
                }
                let qtHash = try await Task.detached(priority: .utility) {
                    try QTSpeechModelInstaller.qtSHA256(of: qtPartURL)
                }.value
                guard qtHash == qtSpec.qtSHA256 else {
                    try? FileManager.default.removeItem(at: qtPartURL)
                    throw QTSpeechModelError.qtChecksumMismatch
                }
                try await Task.detached(priority: .utility) {
                    try QTTarBzip2Extractor.qtExtract(
                        qtArchiveURL: qtPartURL,
                        qtModelSpec: qtSpec,
                        qtDestination: qtDirectory,
                        qtCancelled: { Task.isCancelled }
                    )
                }.value
                try? FileManager.default.removeItem(at: qtPartURL)
                qtStatus = .qtDownloading(qtCurrentProgress())
            }
            try Data("installed".utf8).write(to: qtInstalledMarker, options: .atomic)
            qtStatus = .qtDownloaded
            qtLogger.error("[QT] offline speech models installed")
        } catch is CancellationError {
            qtStatus = qtInstalled() ? .qtDownloaded : .qtNotDownloaded
        } catch {
            qtStatus = .qtFailed(error.localizedDescription)
            qtLogger.error("[QT] speech model error: \(String(describing: error), privacy: .public)")
        }
    }

    private func qtDownloadArchive(qtSpec: QTSpeechModelSpec, qtPartURL: URL) async throws {
        let qtFileManager = FileManager.default
        var qtStart = (try? qtFileManager.attributesOfItem(atPath: qtPartURL.path)[.size] as? NSNumber)?.int64Value ?? 0
        if qtStart > qtSpec.qtByteSize {
            try? qtFileManager.removeItem(at: qtPartURL)
            qtStart = 0
        }
        if qtStart < qtSpec.qtByteSize, !qtFileManager.fileExists(atPath: qtPartURL.path) {
            qtFileManager.createFile(atPath: qtPartURL.path, contents: nil)
        }
        let qtConfiguration = URLSessionConfiguration.ephemeral
        qtConfiguration.timeoutIntervalForRequest = 45
        qtConfiguration.timeoutIntervalForResource = 60
        let qtSession = URLSession(configuration: qtConfiguration)
        defer { qtSession.invalidateAndCancel() }
        let qtChunkSize: Int64 = 8 * 1_024 * 1_024

        while qtStart < qtSpec.qtByteSize {
            try Task.checkCancellation()
            let qtEnd = min(qtStart + qtChunkSize - 1, qtSpec.qtByteSize - 1)
            var qtRequest = URLRequest(url: qtSpec.qtURL)
            qtRequest.setValue("bytes=\(qtStart)-\(qtEnd)", forHTTPHeaderField: "Range")
            qtRequest.timeoutInterval = 45
            var qtAttempt = 0
            while true {
                do {
                    let (qtData, qtResponse) = try await qtSession.data(for: qtRequest)
                    guard let qtHTTP = qtResponse as? HTTPURLResponse, qtHTTP.statusCode == 206 else {
                        throw QTSpeechModelError.qtHTTPStatus((qtResponse as? HTTPURLResponse)?.statusCode ?? -1)
                    }
                    let qtExpected = Int(qtEnd - qtStart + 1)
                    guard qtData.count == qtExpected else { throw QTSpeechModelError.qtChunkMismatch }
                    let qtHandle = try FileHandle(forWritingTo: qtPartURL)
                    try qtHandle.seekToEnd()
                    try qtHandle.write(contentsOf: qtData)
                    try qtHandle.synchronize()
                    try qtHandle.close()
                    qtStart = qtEnd + 1
                    qtStatus = .qtDownloading(qtCurrentProgress())
                    break
                } catch is CancellationError {
                    throw CancellationError()
                } catch {
                    qtAttempt += 1
                    if qtAttempt >= 6 { throw error }
                    let qtDelay = min(Double(qtAttempt) * 3, 15)
                    try await Task.sleep(nanoseconds: UInt64(qtDelay * 1_000_000_000))
                }
            }
        }
    }

    private func qtCurrentProgress() -> Double {
        var qtDownloaded: Int64 = 0
        for qtSpec in QTSpeechModelSpec.qtAll {
            let qtDirectory = qtRootURL.appendingPathComponent(qtSpec.qtDirectoryName, isDirectory: true)
            if qtDirectoryIsValid(qtDirectory, qtSpec: qtSpec) {
                qtDownloaded += qtSpec.qtByteSize
                continue
            }
            let qtPartURL = qtRootURL.appendingPathComponent(qtSpec.qtArchiveName + ".part")
            let qtSize = (try? FileManager.default.attributesOfItem(atPath: qtPartURL.path)[.size] as? NSNumber)?.int64Value ?? 0
            qtDownloaded += min(qtSize, qtSpec.qtByteSize)
        }
        guard QTSpeechModelSpec.qtTotalBytes > 0 else { return 0 }
        return min(1, max(0, Double(qtDownloaded) / Double(QTSpeechModelSpec.qtTotalBytes)))
    }

    private func qtDirectoryIsValid(_ qtDirectory: URL, qtSpec: QTSpeechModelSpec) -> Bool {
        for qtFile in qtSpec.qtFiles.values {
            let qtPath = qtDirectory.appendingPathComponent(qtFile).path
            guard let qtAttributes = try? FileManager.default.attributesOfItem(atPath: qtPath),
                  let qtSize = (qtAttributes[.size] as? NSNumber)?.int64Value,
                  qtSize > 0 else { return false }
        }
        return true
    }
}
