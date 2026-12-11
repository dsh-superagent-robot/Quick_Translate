// Architecture: EventDrivenState
// Layer: Application
import Foundation
import StoreKit

@MainActor
final class QTSubscriptionManager: ObservableObject {
    @Published private(set) var qtProducts: [Product] = []
    @Published private(set) var qtIsPro = false
    @Published private(set) var qtIsLoading = false
    @Published var qtError: String?

    private var qtUpdatesTask: Task<Void, Never>?

    init() {
        qtUpdatesTask = Task { [weak self] in
            for await qtUpdate in Transaction.updates {
                guard let self else { return }
                if case .verified(let qtTransaction) = qtUpdate {
                    await qtTransaction.finish()
                    await self.qtRefreshEntitlements()
                }
            }
        }
        Task {
            await qtLoadProducts()
            await qtRefreshEntitlements()
        }
    }

    var qtWeeklyProduct: Product? {
        qtProducts.first { $0.id == QTAppConfig.qtProductWeekly }
    }

    var qtYearlyProduct: Product? {
        qtProducts.first { $0.id == QTAppConfig.qtProductYearly }
    }

    var qtWeeklyPrice: String {
        qtWeeklyProduct?.displayPrice ?? QTAppConfig.qtFallbackWeeklyPrice
    }

    var qtYearlyPrice: String {
        qtYearlyProduct?.displayPrice ?? QTAppConfig.qtFallbackYearlyPrice
    }

    func qtLoadProducts() async {
        qtIsLoading = true
        defer { qtIsLoading = false }
        do {
            qtProducts = try await Product.products(for: [
                QTAppConfig.qtProductWeekly,
                QTAppConfig.qtProductYearly
            ]).sorted { $0.price < $1.price }
        } catch {
            qtError = "无法连接 App Store，请稍后重试"
        }
    }

    @discardableResult
    func qtPurchase(_ qtProduct: Product) async -> Bool {
        qtIsLoading = true
        qtError = nil
        defer { qtIsLoading = false }
        do {
            let qtResult = try await qtProduct.purchase()
            switch qtResult {
            case .success(let qtVerification):
                guard case .verified(let qtTransaction) = qtVerification else {
                    qtError = "购买校验失败，请联系客服"
                    return false
                }
                await qtTransaction.finish()
                await qtRefreshEntitlements()
                return true
            case .userCancelled:
                return false
            case .pending:
                qtError = "购买正在等待确认"
                return false
            @unknown default:
                return false
            }
        } catch {
            qtError = "购买失败，请稍后重试"
            return false
        }
    }

    func qtRestore() async {
        qtIsLoading = true
        qtError = nil
        defer { qtIsLoading = false }
        do {
            try await AppStore.sync()
            await qtRefreshEntitlements()
            if !qtIsPro {
                qtError = "没有找到可恢复的订阅"
            }
        } catch {
            qtError = "恢复购买失败，请稍后重试"
        }
    }

    func qtRefreshEntitlements() async {
        var qtActive = false
        for await qtResult in Transaction.currentEntitlements {
            guard case .verified(let qtTransaction) = qtResult else { continue }
            if qtTransaction.revocationDate == nil,
               qtTransaction.expirationDate.map({ $0 > Date() }) ?? true {
                qtActive = true
            }
        }
        qtIsPro = qtActive
    }
}
