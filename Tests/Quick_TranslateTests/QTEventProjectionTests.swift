import CommonCrypto
import XCTest
@testable import Quick_Translate

final class QTEventProjectionTests: XCTestCase {
    func testProjectionRebuildsRecords() throws {
        let qtRecord = QTTranslationRecord(
            sourceText: "Hello",
            targetText: "你好",
            sourceLanguageCode: "en",
            targetLanguageCode: "zh",
            source: .text
        )
        let qtEvents = [
            QTDomainEvent(qtChange: .qtSave(qtRecord)),
            QTDomainEvent(qtChange: .qtSetFavorite(qtRecord.id, true))
        ]
        let qtRecords = try QTEventProjection.qtRebuild(qtEvents)
        XCTAssertEqual(qtRecords.count, 1)
        XCTAssertTrue(qtRecords[0].isFavorite)
    }

    func testDeleteMissingRecordThrows() {
        let qtSnapshot = QTSnapshot()
        XCTAssertThrowsError(try QTEditRules.qtApply(.qtDelete(UUID()), qtTo: qtSnapshot))
    }

    func testProjectionPreservesRecordDates() throws {
        let qtDate = Date(timeIntervalSince1970: 1_700_000_000)
        let qtRecord = QTTranslationRecord(
            id: UUID(uuidString: "11111111-2222-3333-4444-555555555555")!,
            sourceText: "Hello",
            targetText: "你好",
            sourceLanguageCode: "en",
            targetLanguageCode: "zh",
            isFavorite: false,
            source: .text,
            createdAt: qtDate,
            updatedAt: qtDate
        )
        let qtRebuilt = try QTEventProjection.qtRebuild([
            QTDomainEvent(qtChange: .qtSave(qtRecord))
        ])
        XCTAssertEqual(qtRebuilt, [qtRecord])
    }

    func testClearHistoryKeepsFoldersEmpty() throws {
        let qtRecord = QTTranslationRecord(
            sourceText: "A",
            targetText: "B",
            sourceLanguageCode: "en",
            targetLanguageCode: "zh",
            source: .text
        )
        let qtSnapshot = try QTEditRules.qtApply(.qtSave(qtRecord), qtTo: QTSnapshot(qtRevision: 0))
        let qtCleared = try QTEditRules.qtApply(.qtClearHistory, qtTo: qtSnapshot)
        XCTAssertTrue(qtCleared.qtRecords.isEmpty)
    }

    func testSplitKeepsShortText() {
        XCTAssertEqual(QTTranslationClient.qtSplit("hello"), ["hello"])
    }

    func testSplitLongTextProducesMultipleChunks() {
        let qtText = String(repeating: "这是一句用于测试分片的长文本。", count: 200)
        let qtChunks = QTTranslationClient.qtSplit(qtText)
        XCTAssertGreaterThan(qtChunks.count, 1)
        XCTAssertEqual(qtChunks.joined(), qtText)
    }

    func testMD5KnownValue() {
        XCTAssertEqual(QTCrypto.qtMD5("abc"), "900150983cd24fb0d6963f7d28e17f72")
    }

    func testLanguageFallback() {
        XCTAssertEqual(QTLanguage.qtFallbackTarget("unknown").qtId, "es")
        XCTAssertEqual(QTLanguage.qtFallbackSource("unknown").qtId, "en")
    }

    func testBuildGatewayKeyDecryptRoundTrip() throws {
        let qtPlain = Data(#"{"code":0}"#.utf8)
        let qtKey = "0123456789abcdef0123456789abcdef"
        let qtIv = String(qtKey.prefix(16))
        var qtEncrypted = Data(count: qtPlain.count + kCCBlockSizeAES128)
        var qtEncryptedLength = 0
        let qtStatus = qtPlain.withUnsafeBytes { qtPlainBytes in
            qtEncrypted.withUnsafeMutableBytes { qtOutputBytes in
                qtKey.data(using: .utf8)!.withUnsafeBytes { qtKeyBytes in
                    qtIv.data(using: .utf8)!.withUnsafeBytes { qtIvBytes in
                        CCCrypt(
                            CCOperation(kCCEncrypt),
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            qtKeyBytes.baseAddress,
                            32,
                            qtIvBytes.baseAddress,
                            qtPlainBytes.baseAddress,
                            qtPlain.count,
                            qtOutputBytes.baseAddress,
                            qtOutputBytes.count,
                            &qtEncryptedLength
                        )
                    }
                }
            }
        }
        XCTAssertEqual(Int(qtStatus), Int(kCCSuccess))
        qtEncrypted = Data(qtEncrypted.prefix(qtEncryptedLength))
        let qtResponse = qtKey + qtEncrypted.base64EncodedString()
        let qtDecrypted = try QTCrypto.qtAES256CBCDecrypt(qtResponse: qtResponse)
        XCTAssertEqual(qtDecrypted, qtPlain)
    }
}
