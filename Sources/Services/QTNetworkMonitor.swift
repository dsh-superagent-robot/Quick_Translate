// Architecture: EventDrivenState
// Layer: Infrastructure
import Foundation
import Network
import Combine

@MainActor
final class QTNetworkMonitor: ObservableObject {
    @Published private(set) var qtIsConnected = true
    private let qtMonitor = NWPathMonitor()
    private let qtQueue = DispatchQueue(label: "qt.network.monitor")

    init() {
        qtMonitor.pathUpdateHandler = { [weak self] qtPath in
            Task { @MainActor in
                self?.qtIsConnected = qtPath.status == .satisfied
            }
        }
        qtMonitor.start(queue: qtQueue)
    }

    deinit {
        qtMonitor.cancel()
    }
}
