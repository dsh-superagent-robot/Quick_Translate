import XCTest

final class QTRouteUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(_ route: String, seedDemo: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        var args = ["-qt-ui-test", "-qt-route", route]
        if seedDemo { args += ["-qt-seed-demo", "YES"] }
        app.launchArguments = args
        app.launch()
        return app
    }

    func testHomeEntryToTranslateAndBack() {
        let app = launch("home")
        XCTAssertTrue(app.staticTexts["今天想翻译什么？"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["home.camera"].exists)
        XCTAssertTrue(app.buttons["home.chat"].exists)
        app.buttons["home.translate"].tap()
        XCTAssertTrue(app.textViews["translate.input"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["translate.action"].exists)
        XCTAssertTrue(app.buttons["translate.sourceLanguage"].exists)
        XCTAssertTrue(app.buttons["translate.targetLanguage"].exists)
        app.buttons["translate.back"].tap()
        XCTAssertTrue(app.staticTexts["今天想翻译什么？"].waitForExistence(timeout: 5))
    }

    func testTranslationAgainstLiveService() {
        let app = launch("translate", seedDemo: false)
        let input = app.textViews["translate.input"]
        XCTAssertTrue(input.waitForExistence(timeout: 10))
        input.tap()
        input.typeText("Hello world")
        app.buttons["translate.action"].tap()
        let result = app.staticTexts["translate.result"]
        XCTAssertTrue(result.waitForExistence(timeout: 45), "翻译结果未返回")
        XCTAssertFalse(result.label.isEmpty)
    }

    func testHistoryAndFavoritesRoutes() {
        let app = launch("history")
        XCTAssertTrue(app.staticTexts["历史记录"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["history.more"].exists)
        app.terminate()

        let favorites = launch("favorites")
        XCTAssertTrue(favorites.staticTexts["我的收藏"].waitForExistence(timeout: 10))
    }

    func testChatCameraVoiceConversationRoutes() {
        var app = launch("chat")
        XCTAssertTrue(app.staticTexts["我能帮你做什么？"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.textFields["chat.input"].exists)
        app.terminate()

        app = launch("camera")
        XCTAssertTrue(app.staticTexts["相机不可用"].exists ||
                      app.staticTexts["相机权限未开启"].exists ||
                      app.buttons["camera.shutter"].exists, app.debugDescription)
        app.terminate()

        app = launch("voice")
        XCTAssertTrue(app.buttons["voice.mic"].waitForExistence(timeout: 10))
        app.terminate()

        app = launch("conversation")
        XCTAssertTrue(app.staticTexts["对话翻译"].waitForExistence(timeout: 10) ||
                      app.staticTexts["选择对话模式"].waitForExistence(timeout: 5))
    }

    func testSettingsAndFullScreenPaywall() {
        let app = launch("settings")
        XCTAssertTrue(app.staticTexts["翻译设置"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["外观与声音"].exists)
        app.terminate()

        let paywall = launch("paywall", seedDemo: false)
        XCTAssertTrue(paywall.buttons["paywall.close"].waitForExistence(timeout: 10))
        XCTAssertTrue(paywall.staticTexts["解锁全部功能"].exists)
        paywall.buttons["paywall.close"].tap()
        XCTAssertTrue(paywall.staticTexts["今天想翻译什么？"].waitForExistence(timeout: 5))
    }

    func testSecondaryRoutes() {
        var app = launch("theme")
        XCTAssertTrue(app.staticTexts["主题与外观"].waitForExistence(timeout: 10))
        app.terminate()

        app = launch("language")
        XCTAssertTrue(app.staticTexts["选择目标语言"].waitForExistence(timeout: 10))
        app.terminate()

        app = launch("model")
        XCTAssertTrue(app.staticTexts["选择翻译模型"].waitForExistence(timeout: 10))
        app.terminate()

        app = launch("writing")
        XCTAssertTrue(app.staticTexts["AI 写作工具"].waitForExistence(timeout: 10))
        app.terminate()

        app = launch("reading")
        XCTAssertTrue(app.staticTexts["阅读模式"].waitForExistence(timeout: 10), app.debugDescription)
    }

    func testOnboardingAndPaywallRoutes() {
        var app = launch("onboarding", seedDemo: false)
        XCTAssertTrue(app.staticTexts["欢迎使用便捷翻译"].waitForExistence(timeout: 10))
        app.terminate()

        app = launch("paywall", seedDemo: false)
        XCTAssertTrue(app.buttons["paywall.close"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["解锁全部功能"].exists)
    }
}
