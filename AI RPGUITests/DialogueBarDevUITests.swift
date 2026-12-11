import XCTest

/// Developer smoke UI tests for spec 006 (dialogue bar at the bottom). QA owns the full blind suite.
final class DialogueBarDevUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func saveScreenshot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? FileManager.default.createDirectory(atPath: "/tmp/airpg-dev-shots", withIntermediateDirectories: true)
        try? data.write(to: URL(fileURLWithPath: "/tmp/airpg-dev-shots/\(name).png"))
    }

    @MainActor
    private func launch(_ stage: String, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-startStage", stage] + extra
        app.launch()
        return app
    }

    /// Criteria 1–6: bubble and Pip in the lower half, side by side, bubble clear of every visible button.
    @MainActor
    private func checkBar(_ app: XCUIApplication, scene: String, file: StaticString = #filePath, line: UInt = #line) {
        let dialogue = app.staticTexts["\(scene).dialogue"]
        let pip = app.descendants(matching: .any)["\(scene).pip"]
        XCTAssertTrue(dialogue.waitForExistence(timeout: 10), file: file, line: line)
        let mid = app.windows.firstMatch.frame.midY
        XCTAssertGreaterThanOrEqual(dialogue.frame.minY, mid, "dialogue in lower half", file: file, line: line)
        XCTAssertGreaterThanOrEqual(pip.frame.minY, mid, "pip in lower half", file: file, line: line)
        XCTAssertTrue(dialogue.frame.minY < pip.frame.maxY && pip.frame.minY < dialogue.frame.maxY,
                      "pip and bubble side by side", file: file, line: line)
        for button in app.buttons.allElementsBoundByIndex where button.exists && button.identifier != "teach.dialogueNext" {
            XCTAssertFalse(button.frame.intersects(dialogue.frame),
                           "\(button.identifier) overlaps the bubble", file: file, line: line)
        }
    }

    @MainActor
    func testTeachBar() {
        let app = launch("teach")
        checkBar(app, scene: "teach")
        saveScreenshot("006-teach-intro")
        let next = app.buttons["teach.dialogueNext"]
        XCTAssertTrue(next.isHittable)
        for _ in 0..<3 { next.tap() }
        XCTAssertEqual(app.staticTexts["teach.dialogue"].label, "Ripe or not yet?")
        checkBar(app, scene: "teach")
        XCTAssertTrue(app.buttons["teach.ripe"].isHittable)
        XCTAssertTrue(app.buttons["teach.notYet"].isHittable)
        XCTAssertTrue(app.buttons["teach.undo"].isHittable)
        XCTAssertTrue(app.buttons["teach.train"].isHittable)
        saveScreenshot("006-teach-sorting")
    }

    @MainActor
    func testTrainBar() {
        let app = launch("train")
        checkBar(app, scene: "train")
        XCTAssertTrue(app.buttons["train.train"].isHittable)
        XCTAssertTrue(app.buttons["train.test"].isHittable)
        saveScreenshot("006-train-start")
        app.buttons["train.train"].tap()
        XCTAssertTrue(app.buttons["train.train"].waitForHittable(timeout: 10))
        checkBar(app, scene: "train")
        saveScreenshot("006-train-trained")
    }

    @MainActor
    func testTestBar() {
        let app = launch("test")
        checkBar(app, scene: "test")
        saveScreenshot("006-test-start")
        XCTAssertTrue(app.buttons["test.reveal"].isHittable)
        app.buttons["test.reveal"].tap()
        XCTAssertTrue(app.buttons["test.next"].waitForExistence(timeout: 3))
        checkBar(app, scene: "test")
        XCTAssertTrue(app.buttons["test.badData"].isHittable)
        saveScreenshot("006-test-revealed")
        app.buttons["test.badData"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["test.badCard.5"].waitForExistence(timeout: 3))
        checkBar(app, scene: "test")
        XCTAssertTrue(app.buttons["test.next"].isHittable)
        saveScreenshot("006-test-bad-data")
    }

    @MainActor
    func testWrapUpBar() {
        let app = launch("wrapUp")
        checkBar(app, scene: "wrap")
        saveScreenshot("006-wrap-line1")
        let next = app.buttons["wrap.next"]
        for _ in 0..<3 {
            XCTAssertTrue(next.isHittable)
            next.tap()
        }
        checkBar(app, scene: "wrap")
        saveScreenshot("006-wrap-words")
        let word = app.buttons["wrap.word.sweet"].exists ? app.buttons["wrap.word.sweet"]
            : app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'wrap.word.'")).firstMatch
        XCTAssertTrue(word.isHittable)
        word.tap()
        XCTAssertTrue(next.waitForExistence(timeout: 3))
        checkBar(app, scene: "wrap")
        saveScreenshot("006-wrap-picked")
        next.tap()
        XCTAssertTrue(app.buttons["wrap.playAgain"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["wrap.playAgain"].isHittable)
        checkBar(app, scene: "wrap")
        saveScreenshot("006-wrap-end")
    }

    /// Criterion 10: largest standard Dynamic Type; the longest lines still sit in the bar, fully on screen.
    @MainActor
    func testLargestTextSize() {
        let app = launch("wrapUp", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"])
        checkBar(app, scene: "wrap")
        let window = app.windows.firstMatch.frame
        XCTAssertLessThanOrEqual(app.staticTexts["wrap.dialogue"].frame.maxY, window.maxY)
        XCTAssertTrue(app.buttons["wrap.next"].isHittable)
        saveScreenshot("006-wrap-line1-xxxl")
    }
}

private extension XCUIElement {
    func waitForHittable(timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if exists && isHittable && isEnabled { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return false
    }
}
