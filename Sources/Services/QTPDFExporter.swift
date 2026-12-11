// Architecture: EventDrivenState
// Layer: Application
import Foundation
import UIKit

struct QTPDFExporter {
    struct Group {
        let qtLanguagePairTitle: String
        let qtPDFTranslations: [String]
        let qtSourceText: [String]
        let qtTargetText: [String]
    }

    static func qtMakePDF(_ qtRecords: [QTTranslationRecord], qtName: String) throws -> URL {
        guard !qtRecords.isEmpty else { throw QTAppError.qtEmptyText }
        let qtFirst = qtRecords[0]
        let qtGroup = Group(
            qtLanguagePairTitle: qtFirst.qtLanguagePairTitle,
            qtPDFTranslations: qtRecords.map(\.sourceText),
            qtSourceText: qtRecords.map(\.sourceText),
            qtTargetText: qtRecords.map(\.targetText)
        )
        let qtPage = CGRect(x: 0, y: 0, width: 595, height: 842)
        let qtFormat = UIGraphicsPDFRendererFormat()
        qtFormat.documentInfo = [
            kCGPDFContextCreator as String: "便捷翻译",
            kCGPDFContextAuthor as String: "便捷翻译",
            kCGPDFContextTitle as String: qtName
        ]
        let qtRenderer = UIGraphicsPDFRenderer(bounds: qtPage, format: qtFormat)
        let qtData = qtRenderer.pdfData { qtContext in
            qtContext.beginPage()
            let qtTitleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: UIColor.black
            ]
            let qtBodyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 14, weight: .regular),
                .foregroundColor: UIColor.darkGray
            ]
            let qtLabelAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
                .foregroundColor: UIColor.gray
            ]
            var qtY: CGFloat = 64
            let qtMargin: CGFloat = 48
            let qtWidth = qtPage.width - qtMargin * 2
            let qtTitle = "便捷翻译"
            qtTitle.draw(in: CGRect(x: qtMargin, y: qtY, width: qtWidth, height: 34), withAttributes: qtTitleAttributes)
            qtY += 42
            qtGroup.qtLanguagePairTitle.draw(
                in: CGRect(x: qtMargin, y: qtY, width: qtWidth, height: 22),
                withAttributes: qtLabelAttributes
            )
            qtY += 30
            for (qtIndex, qtRecord) in qtRecords.enumerated() {
                if qtY > qtPage.height - 140 {
                    qtContext.beginPage()
                    qtY = 64
                }
                let qtHeading = "\(qtIndex + 1). \(qtRecord.qtLanguagePairTitle)"
                qtHeading.draw(in: CGRect(x: qtMargin, y: qtY, width: qtWidth, height: 20), withAttributes: qtLabelAttributes)
                qtY += 24
                qtY = qtDrawText("原文", qtRecord.sourceText, qtMargin: qtMargin, qtWidth: qtWidth, qtY: qtY, attributes: qtBodyAttributes, labelAttributes: qtLabelAttributes)
                qtY = qtDrawText("译文", qtRecord.targetText, qtMargin: qtMargin, qtWidth: qtWidth, qtY: qtY, attributes: qtBodyAttributes, labelAttributes: qtLabelAttributes)
                qtY += 12
            }
        }
        let qtFolder = try FileManager.default.url(
            for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        let qtSafeName = qtName.replacingOccurrences(of: "/", with: "-")
        let qtURL = qtFolder.appendingPathComponent(qtSafeName + ".pdf")
        try qtData.write(to: qtURL, options: .atomic)
        return qtURL
    }

    private static func qtDrawText(
        _ qtLabel: String,
        _ qtText: String,
        qtMargin: CGFloat,
        qtWidth: CGFloat,
        qtY: CGFloat,
        attributes: [NSAttributedString.Key: Any],
        labelAttributes: [NSAttributedString.Key: Any]
    ) -> CGFloat {
        var qtY = qtY
        qtLabel.draw(in: CGRect(x: qtMargin, y: qtY, width: qtWidth, height: 18), withAttributes: labelAttributes)
        qtY += 20
        let qtBounding = (qtText as NSString).boundingRect(
            with: CGSize(width: qtWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes,
            context: nil
        )
        (qtText as NSString).draw(
            with: CGRect(x: qtMargin, y: qtY, width: qtWidth, height: ceil(qtBounding.height)),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes,
            context: nil
        )
        qtY += ceil(qtBounding.height) + 10
        return qtY
    }
}
