import XCTest
@testable import Quick_Translate

final class QTOfflineIntegrationTests: XCTestCase {
    func testTarBzip2ExtractorProducesModelFiles() throws {
        let qtBundle = Bundle(for: QTOfflineIntegrationTests.self)
        guard let qtArchive = qtBundle.url(forResource: "fixture", withExtension: "tar.bz2") else {
            throw XCTSkip("fixture missing")
        }
        let qtDestination = FileManager.default.temporaryDirectory
            .appendingPathComponent("qt-fixture-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: qtDestination) }
        let qtSpec = QTSpeechModelSpec(
            qtArchiveName: "fixture.tar.bz2",
            qtURL: qtArchive,
            qtByteSize: 671,
            qtSHA256: "",
            qtDirectoryName: "fixture",
            qtFiles: [
                "encoder.int8.onnx": "encoder.int8.onnx",
                "decoder.onnx": "decoder.onnx",
                "joiner.int8.onnx": "joiner.int8.onnx",
                "tokens.txt": "tokens.txt"
            ]
        )
        try QTTarBzip2Extractor.qtExtract(
            qtArchiveURL: qtArchive,
            qtModelSpec: qtSpec,
            qtDestination: qtDestination,
            qtCancelled: { false }
        )
        XCTAssertEqual(
            try String(contentsOf: qtDestination.appendingPathComponent("encoder.int8.onnx"), encoding: .utf8)
                .trimmingCharacters(in: .whitespacesAndNewlines),
            "ENCODER"
        )
        XCTAssertEqual(
            try String(contentsOf: qtDestination.appendingPathComponent("tokens.txt"), encoding: .utf8)
                .trimmingCharacters(in: .whitespacesAndNewlines),
            "TOKENS"
        )
    }

    @MainActor
    func testOfflineSpeechModelIsInstalledOrSkipped() throws {
        let qtManager = QTSpeechModelManager.shared
        guard let qtDirectory = qtManager.qtDirectory(for: "en") else {
            throw XCTSkip("offline speech model not downloaded")
        }
        let qtEngine = try QTSherpaEngine(qtModelDirectory: qtDirectory, qtLanguageID: "en")
        let qtUpdates = try qtEngine.qtAccept(qtSamples: [Float](repeating: 0, count: 1_600), qtSampleRate: 16_000)
        XCTAssertTrue(qtUpdates.isEmpty)
        _ = qtEngine.qtFinish()
    }

    @MainActor
    func testMLKitOfflineTranslationEnglishToChinese() async throws {
        let qtOffline = QTOfflineTranslator()
        do {
            try await qtOffline.qtPreparePack(qtFrom: "en", qtTo: "zh")
            let qtText = try await qtOffline.qtTranslate(qtText: "Hello world", qtFrom: "en", qtTo: "zh")
            XCTAssertFalse(qtText.isEmpty)
        } catch QTOfflineError.qtDownloadFailed {
            throw XCTSkip("language pack download unavailable")
        }
    }
}
