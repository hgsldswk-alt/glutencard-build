import XCTest

final class FlowUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        executionTimeAllowance = 900
    }

    private func launch(_ language: String = "en", seed: Bool = true, extra: [String] = []) {
        app = XCUIApplication()
        let locales = ["en": "en_US", "zh-Hans": "zh_CN", "zh-Hant": "zh_TW", "ja": "ja_JP"]
        app.launchArguments = ["-ui-testing", "-reset", "-AppleLanguages", "(\(language))", "-AppleLocale", locales[language] ?? "en_US"]
            + (seed ? ["-seed"] : []) + extra
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func tap(_ id: String, scroll: Bool = false, file: StaticString = #filePath, line: UInt = #line) {
        let target = element(id)
        _ = target.waitForExistence(timeout: scroll ? 2 : 7)
        if scroll {
            for _ in 0..<6 {
                if target.exists && target.isHittable { break }
                app.swipeUp()
            }
        }
        XCTAssertTrue(target.exists && target.isHittable, id, file: file, line: line)
        target.tap()
    }

    private func shot(_ name: String) {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let path = ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? ProcessInfo.processInfo.environment["TEST_RUNNER_SHOTS_DIR"] {
            let root = URL(fileURLWithPath: path, isDirectory: true)
            try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            try? screenshot.pngRepresentation.write(to: root.appendingPathComponent(name + ".png"))
        }
    }

    func testOnboardingMakesFirstCard() {
        launch(seed: false)
        tap("allergen.sesame")
        tap("onboard.make")
        XCTAssertTrue(element("card.main").waitForExistence(timeout: 5))
        XCTAssertTrue(element("card.title").exists)
    }

    func testChecklistSaveMealAndPlace() {
        launch(extra: ["-pro"])   // seed already has 8 records > free 4
        tap("lang.ja")
        for i in 0..<6 { tap("q.\(i).yes", scroll: true) }
        XCTAssertTrue(element("checklist.result").waitForExistence(timeout: 3))
        tap("checklist.save", scroll: true)
        let place = element("meal.place")
        XCTAssertTrue(place.waitForExistence(timeout: 5))
        place.tap()
        place.typeText("Kyoto Soba")
        tap("meal.save")
        app.tabBars.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(element("place.Kyoto Soba").waitForExistence(timeout: 5))
    }

    func testMyLanguageCopy() {
        launch()
        tap("lang.ja")
        tap("card.mine")
        XCTAssertTrue(element("card.mine.copy").waitForExistence(timeout: 3))
    }

    func testLockedLanguageOpensPaywall() {
        launch()
        tap("lang.ko")
        tap("lang.free.unlock")
        XCTAssertTrue(element("paywall.title").waitForExistence(timeout: 5))
        tap("paywall.close")
    }

    func testPlusAtLimitOpensPaywallNotForm() {
        launch(extra: ["-full-log"])
        app.tabBars.buttons.element(boundBy: 2).tap()
        tap("log.unwell")
        XCTAssertTrue(element("paywall.limit").waitForExistence(timeout: 5))
        XCTAssertFalse(element("symptom.done").exists, "form must not open")
    }

    func testFreeLanguageSwapThenLocked() {
        launch()
        tap("lang.ko")
        tap("lang.free.confirm")                 // swap 日本語 → 한국어
        tap("lang.ja")                            // second change within 30 days → paywall
        XCTAssertTrue(element("paywall.title").waitForExistence(timeout: 5))
    }

    func testDetectiveBlameFlow() {
        launch(extra: ["-pro"])
        app.tabBars.buttons.element(boundBy: 2).tap()
        tap("log.unwell")
        tap("symptom.pain")
        tap("symptom.save")
        XCTAssertTrue(element("detective.blame.0").waitForExistence(timeout: 8))
        tap("detective.blame.0")
        tap("symptom.done")
    }

    func testEmergencyCardAndShare() {
        launch()
        tap("card.emergency", scroll: true)
        XCTAssertTrue(element("emergency.title").waitForExistence(timeout: 5))
        tap("emergency.close")
        app.swipeDown()
        tap("card.share")
        XCTAssertTrue(element("share.requested").waitForExistence(timeout: 15))
        tap("share.close")
    }

    func testSceneTemplateAndKitchenCard() {
        launch()
        tap("card.edit")
        tap("scene.delivery", scroll: true)
        tap("kitchen.open", scroll: true)
        XCTAssertTrue(element("kitchen.title").waitForExistence(timeout: 5))
    }

    func testShareCodeImportRejectsJunk() {
        launch()
        tap("settings.open")
        let field = element("settings.import.field")
        for _ in 0..<4 where !field.isHittable { app.swipeUp() }
        field.tap()
        field.typeText("hello")
        tap("settings.import")
        XCTAssertTrue(element("settings.import.result").waitForExistence(timeout: 3))
    }

    private func pinQuestionTwoUnderNavBar() {
        let q2 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "2. ")).firstMatch
        for _ in 0..<6 where !q2.exists { app.swipeUp() }
        guard q2.waitForExistence(timeout: 3) else { return }
        let navBottom = app.navigationBars.firstMatch.frame.maxY
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline, abs(q2.frame.minY - navBottom) > 30 { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        if abs(q2.frame.minY - navBottom) <= 30 {
            let q1Yes = app.buttons["q.0.yes"]
            XCTAssertTrue(!q1Yes.exists || q1Yes.frame.maxY <= navBottom + 1, "第 1 题按钮残行 \(q1Yes.frame) nav \(navBottom)")
            return
        }
        for _ in 0..<3 {
            let nav = app.navigationBars.firstMatch.frame.maxY
            var gap = q2.frame.minY - (nav + 10)
            let q1 = app.buttons["q.0.yes"]
            if q1.exists, q1.frame.maxY > nav { gap = max(gap, q1.frame.maxY - nav + 2) }
            if abs(gap) < 2 { break }
            let mid = app.frame.midY
            let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.midX, dy: mid))
            let to = from.withOffset(CGVector(dx: 0, dy: -gap))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.4)
        }
        let q1Yes = app.buttons["q.0.yes"]
        let navBottom2 = app.navigationBars.firstMatch.frame.maxY
        XCTAssertTrue(!q1Yes.exists || q1Yes.frame.maxY <= navBottom2 + 1, "第 1 题按钮残行 \(q1Yes.frame) nav \(navBottom2)")
    }


    func testStoreShots() {
        for lang in ["en", "zh-Hans", "zh-Hant", "ja"] {
            launch(lang, extra: ["-pro", "-store-shots"])
            tap("lang.ja")
            if lang == "ja" { tap("lang.en") }
            for i in 0..<5 { tap("q.\(i).yes", scroll: true) }
            tap("q.5.unsure", scroll: true)
            pinQuestionTwoUnderNavBar()
            _ = element("detective.open").waitForExistence(timeout: 3)
            let det = element("detective.open").frame, tab = app.tabBars.firstMatch.frame
            print("SHOT01 \(lang) detective maxY=\(det.maxY) tabBar minY=\(tab.minY) full=\(det.maxY <= tab.minY)")
            shot("store-\(lang)-01-checklist")
            app.swipeDown(); app.swipeDown(); app.swipeDown()
            shot("store-\(lang)-02-card")

            app.tabBars.buttons.element(boundBy: 2).tap()
            tap("log.unwell")
            tap("symptom.pain")
            tap("symptom.bloating")
            tap("symptom.save")
            _ = element("detective.blame.0").waitForExistence(timeout: 8)
            shot("store-\(lang)-03-detective")
            tap("symptom.done")

            app.tabBars.buttons.element(boundBy: 1).tap()
            _ = element("places.add").waitForExistence(timeout: 5)
            shot("store-\(lang)-04-places")

            app.tabBars.buttons.element(boundBy: 0).tap()
            tap("card.emergency", scroll: true)
            _ = element("emergency.title").waitForExistence(timeout: 5)
            shot("store-\(lang)-05-emergency")
            tap("emergency.close")
            app.terminate()
        }
    }

    func testReviewDemo() {
        launch("en", seed: false)
        sleep(2)
        tap("allergen.sesame")
        tap("onboard.make")
        XCTAssertTrue(element("card.main").waitForExistence(timeout: 7))
        sleep(2)
        tap("lang.ja")
        tap("lang.free.confirm")
        sleep(2)
        for i in 0..<6 { tap("q.\(i).yes", scroll: true) }
        sleep(1)
        tap("checklist.save", scroll: true)
        let place = element("meal.place")
        XCTAssertTrue(place.waitForExistence(timeout: 5))
        place.tap()
        place.typeText("Kyoto Soba")
        tap("meal.save")
        sleep(1)
        app.tabBars.buttons.element(boundBy: 1).tap()
        sleep(2)
        app.tabBars.buttons.element(boundBy: 2).tap()
        tap("log.unwell")
        tap("symptom.pain")
        tap("symptom.save")
        sleep(2)
        tap("symptom.done")
        app.tabBars.buttons.element(boundBy: 0).tap()
        for _ in 0..<3 { app.swipeDown() }
        tap("card.emergency", scroll: true)
        XCTAssertTrue(element("emergency.title").waitForExistence(timeout: 5))
        sleep(2)
        tap("emergency.close")
        tap("settings.open")
        sleep(1)
        tap("settings.unlock")
        XCTAssertTrue(element("paywall.title").waitForExistence(timeout: 5))
        sleep(2)
        tap("paywall.close")
    }

    func testPaywallShot() {
        launch("zh-Hans", extra: ["-paywall"])
        XCTAssertTrue(element("paywall.title").waitForExistence(timeout: 5))
        shot("paid-01-paywall")
    }
}
