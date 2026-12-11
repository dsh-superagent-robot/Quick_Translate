// Architecture: EventDrivenState
// Layer: Application
import Foundation

enum QTLocalizedErrors {
    static func qtMessage(_ qtError: Error) -> String {
        if let qtLocalized = qtError as? LocalizedError,
           let qtDescription = qtLocalized.errorDescription,
           qtDescription.range(of: "\\p{Han}", options: .regularExpression) != nil {
            return qtDescription
        }
        let qtNSError = qtError as NSError
        if qtNSError.domain == NSURLErrorDomain {
            return "网络连接异常，请检查网络后重试"
        }
        if qtNSError.domain.lowercased().contains("mlkit") {
            return "语言包处理失败，请稍后重试"
        }
        return "操作失败，请稍后重试"
    }
}
