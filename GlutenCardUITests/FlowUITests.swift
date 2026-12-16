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
        print("UI device=\(ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? "unknown") frame=\(app.frame)")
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
                let frame = target.exists ? target.frame : .zero
                let above = !frame.isEmpty && frame.midY < app.frame.midY
                let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.51, dy: above ? 0.31 : 0.70))
                let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.51, dy: above ? 0.70 : 0.31))
                from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
            }
        }
        if !target.exists || !target.isHittable || !target.isEnabled { recordFailure(id) }
        XCTAssertTrue(target.exists && target.isHittable && target.isEnabled, id, file: file, line: line)
        target.tap()
    }

    private func recordFailure(_ id: String) {
        let text = app.debugDescription
        let tree = XCTAttachment(string: text)
        tree.name = "tree-" + id
        tree.lifetime = .keepAlways
        add(tree)
        print("UI failure \(id): \(text.prefix(4500))")
    }

    private enum Destination: String {
        case card, places, log

        var titles: [String] {
            switch self {
            case .card: return ["Card", "卡片", "カード"]
            case .places: return ["My Places", "我的店", "マイ店"]
            case .log: return ["Log", "记录", "記錄", "記録"]
            }
        }

        var marker: String {
            switch self {
            case .card: return "settings.open"
            case .places: return "places.add"
            case .log: return "log.unwell"
            }
        }
    }

    private func tabControl(_ destination: Destination, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement? {
        let id = "tab." + destination.rawValue
        let predicate = NSPredicate(format: "identifier == %@ OR label IN %@", id, destination.titles as NSArray)
        let matches = app.descendants(matching: .any).matching(predicate)
        _ = matches.firstMatch.waitForExistence(timeout: 6)
        let candidates = matches.allElementsBoundByIndex
        if let button = candidates.first(where: { $0.elementType == .button && $0.isHittable && $0.isEnabled }) {
            return button
        }
        if let control = candidates.first(where: { $0.isHittable && $0.isEnabled }) { return control }
        recordFailure(id)
        XCTFail("Missing actionable tab \(id)", file: file, line: line)
        return nil
    }

    private func selectTab(_ destination: Destination, file: StaticString = #filePath, line: UInt = #line) {
        guard let tab = tabControl(destination, file: file, line: line) else { return }
        tab.tap()
        XCTAssertTrue(element(destination.marker).waitForExistence(timeout: 8),
                      "The \(destination.rawValue) tab did not open", file: file, line: line)
    }

    private func enterImportCode(_ code: String) {
        tap("settings.import.field", scroll: true)
        let field = element("settings.import.field")
        field.typeText(code + "\n")
        XCTAssertEqual(field.value as? String, code, "Import must preserve the exact case and punctuation")
        tap("settings.import", scroll: true)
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
        tap("onboard.make", scroll: true)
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
        selectTab(.places)
        XCTAssertTrue(element("place.Kyoto Soba").waitForExistence(timeout: 5))
    }

    func testMyLanguageCopy() {
        launch()
        tap("lang.ja")
        tap("card.mine", scroll: true)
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
        selectTab(.log)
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
        selectTab(.log)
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

    func testPreviewLegacyCardCancelAndConfirm() {
        launch()
        tap("settings.open")
        let payload = #"{"a":["sesame"],"s":"strict","p":[],"f":"Legacy note"}"#
        enterImportCode("GLUTENCARD1:" + Data(payload.utf8).base64EncodedString())
        let note = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Legacy note")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        tap("import.cancel")
        XCTAssertTrue(element("settings.import").waitForExistence(timeout: 5))
        XCTAssertFalse(element("settings.import.result").exists)
        tap("settings.import", scroll: true)
        XCTAssertTrue(element("import.preview").waitForExistence(timeout: 5))
        tap("import.confirm", scroll: true)
        XCTAssertTrue(element("settings.import.result").waitForExistence(timeout: 5))
        XCTAssertEqual(element("settings.import.result").label, "Card imported.")
        XCTAssertFalse(element("import.preview").exists)
    }

    func testDuoWideCardAndEmergencyLayout() throws {
        let device = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        try XCTSkipUnless(device.contains("Duo"), "Requires a Duo simulator")
        launch()
        let title = element("card.title")
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        let screen = app.windows.firstMatch.frame
        shot("duo-card")
        XCTAssertTrue(screen.insetBy(dx: -1, dy: -1).contains(title.frame))
        tap("card.emergency", scroll: true)
        let emergency = element("emergency.title")
        XCTAssertTrue(emergency.waitForExistence(timeout: 5))
        XCTAssertTrue(screen.insetBy(dx: -1, dy: -1).contains(emergency.frame))
        shot("duo-emergency")
        tap("emergency.close")
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        try XCTSkipUnless(min(screen.width, screen.height) >= 600, "Wide layout unavailable on this display")
    }

    func testShareCodeImportRejectsJunk() {
        launch()
        tap("settings.open")
        enterImportCode("hello")
        XCTAssertTrue(element("settings.import.result").waitForExistence(timeout: 3))
        XCTAssertEqual(element("settings.import.result").label, "That isn't a valid card code.")
        XCTAssertFalse(element("import.preview").exists)
    }

    private func closeSummary() {
        tap("share.close")
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element("share.summary"))
        wait(for: [closed], timeout: 6)
    }

    func testRecapPrivacySwitchAndMilestoneShare() {
        for _ in 0..<2 {
            app?.terminate()
            launch("en", extra: ["-pro", "-isolated-milestone"])
            checkMilestoneShareAndClose()
        }
        checkYearPrivacy()
    }

    private func checkMilestoneShareAndClose() {
        selectTab(.places)
        let share = app.buttons["milestone.share"]
        let dismissMilestone = app.buttons["milestone.close"]
        XCTAssertTrue(share.waitForExistence(timeout: 6))
        XCTAssertTrue(dismissMilestone.exists)
        XCTAssertNotEqual(share.frame, dismissMilestone.frame)
        tap("milestone.share", scroll: true)
        let summary = element("share.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: 6))
        XCTAssertTrue(summary.label.contains("after a meal · 3."))
        closeSummary()
        XCTAssertTrue(share.waitForExistence(timeout: 6), "Sharing must not dismiss the milestone")
        tap("milestone.close")
        let hidden = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: share)
        wait(for: [hidden], timeout: 6)
    }

    private func checkYearPrivacy() {
        selectTab(.card)
        tap("settings.open")
        tap("settings.report")
        let toggle = element("report.showsick")
        XCTAssertTrue(toggle.waitForExistence(timeout: 6))
        for index in 0..<3 {
            if index > 0 {
                toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.91, dy: 0.5)).tap()
            }
            tap("report.shareyear", scroll: true)
            let summary = element("share.summary")
            XCTAssertTrue(summary.waitForExistence(timeout: 6))
            XCTAssertTrue(summary.label.contains("this year"))
            XCTAssertEqual(summary.label.contains("Entries about feeling unwell"), index == 1)
            closeSummary()
        }
    }

    private func checklistViewport() -> CGRect? {
        let screen = app.windows.firstMatch.frame
        let top = app.navigationBars.firstMatch
        let bottom = app.tabBars.firstMatch
        guard screen.height > 2 * screen.width, top.exists, bottom.exists else { return nil }
        let nav = top.frame, tab = bottom.frame
        guard nav.width > nav.height, nav.width > screen.width * 0.65,
              nav.maxY < screen.minY + screen.height * 0.25,
              tab.width > tab.height, tab.width > screen.width * 0.45,
              tab.minY > screen.minY + screen.height * 0.75 else { return nil }
        return CGRect(x: screen.minX, y: nav.maxY, width: screen.width, height: tab.minY - nav.maxY)
    }

    private func checklistReady(_ lang: String) -> Bool {
        let q2 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "2. ")).firstMatch
        let q6 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "6. ")).firstMatch
        let detective = element("detective.open")
        guard detective.waitForExistence(timeout: 5), q2.waitForExistence(timeout: 3),
              let visible = checklistViewport() else {
            print("SHOT01 \(lang) screen=\(app.frame) missing portrait viewport or checklist full=false")
            return false
        }

        let first = ["yes", "no", "unsure"].map { app.buttons["q.0." + $0] }
        let last = ["yes", "no", "unsure"].map { app.buttons["q.5." + $0] }
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline, abs(q2.frame.minY - visible.minY) > 30 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        for _ in 0..<3 {
            let gap = q2.frame.minY - visible.minY
            let remaining = first.filter { $0.exists }.map { $0.frame.maxY - visible.minY }.max() ?? 0
            if gap >= 0 && gap <= 30 && remaining <= 0 { break }
            let delta = min(max(max(gap - 12, remaining + 1), -200), 200)
            guard abs(delta) > 0.5 else { break }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let to = from.withOffset(CGVector(dx: 0, dy: -delta))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.4)
        }
        guard let area = checklistViewport() else { return false }
        let noFirst = first.allSatisfy { !$0.exists || $0.frame.maxY <= area.minY }
        let controls = last + [element("checklist.save"), detective]
        let full = noFirst && q2.frame.minY <= area.minY + 30 &&
            ([q2, q6] + controls).allSatisfy { $0.exists && !$0.frame.isEmpty && area.contains($0.frame) } &&
            controls.allSatisfy { $0.isHittable }
        print("SHOT01 \(lang) viewport=\(area) clearFirst=\(noFirst) q2=\(q2.frame) q6=\(q6.frame) detective=\(detective.frame) full=\(full)")
        return full
    }


    func testStoreShots() {
        XCUIDevice.shared.orientation = .portrait
        for lang in ["en", "zh-Hans", "zh-Hant", "ja"] {
            launch(lang, extra: ["-pro", "-store-shots"])
            tap("lang.ja")
            if lang == "ja" { tap("lang.en") }
            for i in 0..<5 { tap("q.\(i).yes", scroll: true) }
            tap("q.5.unsure", scroll: true)
            guard checklistReady(lang) else {
                recordFailure("checklist-cropped-" + lang)
                shot("diagnostic-cropped-" + lang)
                XCTFail("Checklist incomplete for \(lang). Do not export this storefront set.")
                return
            }
            shot("store-\(lang)-01-checklist")
            app.swipeDown(); app.swipeDown(); app.swipeDown()
            shot("store-\(lang)-02-card")

            selectTab(.log)
            tap("log.unwell")
            tap("symptom.pain")
            tap("symptom.bloating")
            tap("symptom.save")
            XCTAssertTrue(element("detective.blame.0").waitForExistence(timeout: 8))
            shot("store-\(lang)-03-detective")
            tap("symptom.done")

            selectTab(.places)
            XCTAssertTrue(element("places.add").waitForExistence(timeout: 5))
            XCTAssertTrue(element("places.notice").waitForExistence(timeout: 6))
            XCTAssertFalse(app.staticTexts["100%"].exists)
            shot("store-\(lang)-04-places")

            selectTab(.card)
            tap("card.emergency", scroll: true)
            XCTAssertTrue(element("emergency.title").waitForExistence(timeout: 5))
            shot("store-\(lang)-05-emergency")
            tap("emergency.close")
            app.terminate()
        }
    }

    func testReviewDemo() {
        launch("en", seed: false)
        sleep(2)
        tap("allergen.sesame")
        tap("onboard.make", scroll: true)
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
        selectTab(.places)
        sleep(2)
        selectTab(.log)
        tap("log.unwell")
        tap("symptom.pain")
        tap("symptom.save")
        sleep(2)
        tap("symptom.done")
        selectTab(.card)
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
