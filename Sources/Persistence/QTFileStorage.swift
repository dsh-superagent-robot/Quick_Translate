// Architecture: EventDrivenState
// Layer: Data
import Foundation
import os

actor QTFileStorage: QTRepository {
    private let qtUrl: URL
    private var qtCached: QTSnapshot?
    private let qtEncoder: JSONEncoder
    private let qtDecoder: JSONDecoder

    init(qtUrl: URL) {
        self.qtUrl = qtUrl
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.qtEncoder = encoder
        self.qtDecoder = decoder
    }

    func qtLoad() async throws -> QTSnapshot {
        if let qtCached { return qtCached }
        guard FileManager.default.fileExists(atPath: qtUrl.path) else {
            let qtEmpty = QTSnapshot()
            qtCached = qtEmpty
            return qtEmpty
        }
        do {
            let qtData = try Data(contentsOf: qtUrl)
            let qtEnvelope = try qtDecoder.decode(QTDiskEnvelope.self, from: qtData)
            guard qtEnvelope.qtSchemaVersion == 1 else { throw QTAppError.qtCorruptData }
            try QTEditRules.qtValidate(qtEnvelope.qtSnapshot)
            qtCached = qtEnvelope.qtSnapshot
            return qtEnvelope.qtSnapshot
        } catch let error as QTAppError {
            throw error
        } catch {
            Logger(subsystem: "com.acomia.acomous.aconative", category: "storage")
                .error("decode failed: \(String(describing: error), privacy: .public)")
            throw QTAppError.qtCorruptData
        }
    }

    func qtCommit(_ qtCandidate: QTSnapshot, qtExpected qtRevision: Int) async throws -> QTSnapshot {
        let qtSaved = try await qtLoad()
        guard qtSaved.qtRevision == qtRevision, qtCandidate.qtRevision == qtRevision,
              qtRevision < Int.max else { throw QTAppError.qtConflict }
        try QTEditRules.qtValidate(qtCandidate)
        var qtNext = qtCandidate
        qtNext.qtRevision += 1
        let qtPayload = try qtEncoder.encode(
            QTDiskEnvelope(qtSchemaVersion: 1, qtSnapshot: qtNext)
        )
        try FileManager.default.createDirectory(
            at: qtUrl.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try qtPayload.write(to: qtUrl, options: .atomic)
        qtCached = qtNext
        return qtNext
    }
}
