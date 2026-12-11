// Architecture: EventDrivenState
// Layer: SystemIntegration
import AppIntents
import UIKit

struct QTOpenTextIntent: AppIntent {
    static let title: LocalizedStringResource = "文本翻译"
    static let description = IntentDescription("打开便捷翻译的文本翻译页面。")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        await qtOpen("translate")
        return .result()
    }
}

struct QTOpenCameraIntent: AppIntent {
    static let title: LocalizedStringResource = "拍照翻译"
    static let description = IntentDescription("打开便捷翻译的相机翻译页面。")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        await qtOpen("camera")
        return .result()
    }
}

struct QTOpenConversationIntent: AppIntent {
    static let title: LocalizedStringResource = "对话翻译"
    static let description = IntentDescription("打开便捷翻译的对话翻译页面。")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        await qtOpen("conversation")
        return .result()
    }
}

struct QTOpenHistoryIntent: AppIntent {
    static let title: LocalizedStringResource = "翻译历史"
    static let description = IntentDescription("查看便捷翻译的历史记录。")
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        await qtOpen("history")
        return .result()
    }
}

private func qtOpen(_ qtHost: String) async {
    guard let qtURL = URL(string: "\(QTAppConfig.qtDeepLinkScheme)://\(qtHost)") else { return }
    await MainActor.run {
        UIApplication.shared.open(qtURL)
    }
}

struct QTAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: QTOpenTextIntent(),
            phrases: ["用\(.applicationName)翻译文字", "打开\(.applicationName)文本翻译"],
            shortTitle: "文本翻译",
            systemImageName: "text.bubble"
        )
        AppShortcut(
            intent: QTOpenCameraIntent(),
            phrases: ["用\(.applicationName)翻译照片", "打开\(.applicationName)相机"],
            shortTitle: "拍照翻译",
            systemImageName: "camera.viewfinder"
        )
        AppShortcut(
            intent: QTOpenConversationIntent(),
            phrases: ["用\(.applicationName)开始对话", "打开\(.applicationName)对话翻译"],
            shortTitle: "对话翻译",
            systemImageName: "person.2.wave.2"
        )
        AppShortcut(
            intent: QTOpenHistoryIntent(),
            phrases: ["查看\(.applicationName)历史记录"],
            shortTitle: "翻译历史",
            systemImageName: "clock.arrow.circlepath"
        )
    }
}
