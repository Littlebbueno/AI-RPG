import XCTest

/// Developer smoke UI tests for spec 005 (QA owns the full blind suite).
final class TestWrapUpDevUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func saveScreenshot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? FileManager.default.createDirectory(atPath: "/tmp/airpg-dev-shots", withIntermediateDirectories: true)
        try? data.write(to: URL(fileURLWithPath: "/tmp/airpg-dev-shots/\(name).png"))
    }

    private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id]
    }

    @MainActor
    private func walkTestAndWrapUp(_ app: XCUIApplication, shots: Bool) {
        let dialogue = app.staticTexts["test.dialogue"]
        XCTAssertTrue(dialogue.waitForExistence(timeout: 10))
        XCTAssertEqual(dialogue.label, "New apples I've never seen! Let's see what I learned.")
        XCTAssertFalse(any(app, "test.card.0").exists)
        if shots { saveScreenshot("005-test-start") }

        app.buttons["test.reveal"].tap()
        var correct = 0
        for i in 0..<6 {
            let card = any(app, "test.card.\(i)")
            XCTAssertTrue(card.waitForExistence(timeout: 3), "card \(i)")
            XCTAssertTrue(card.label.contains("Pip says"))
            if card.label.hasSuffix("Correct") { correct += 1 }
        }
        XCTAssertEqual(app.staticTexts["test.score"].label, "Pip got \(correct) of 6 right")
        XCTAssertEqual(dialogue.label, correct == 6
                       ? "6 of 6! I learned the idea, not just your examples!"
                       : "I got \(correct) of 6. More good examples would help me learn!")
        if shots { saveScreenshot("005-test-revealed") }

        app.buttons["test.badData"].tap()
        XCTAssertTrue(any(app, "test.badCard.5").waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["test.badScore"].label, "Unvaried Pip got 3 of 6 right")
        let bad1 = any(app, "test.badCard.1").label
        XCTAssertNotNil(bad1.range(of: #"Pip says ripe, \d+% sure\. Wrong$"#, options: .regularExpression), bad1)
        XCTAssertEqual(dialogue.label, "This Pip only ever saw red apples. Now it thinks big means ripe!")
        if shots { saveScreenshot("005-test-bad-data") }

        app.buttons["test.next"].tap()
        let wrap = app.staticTexts["wrap.dialogue"]
        XCTAssertTrue(wrap.waitForExistence(timeout: 5))
        XCTAssertTrue(wrap.label.hasPrefix("You trained a real neural network!"))
        if shots { saveScreenshot("005-wrap-line1") }
        let next = app.buttons["wrap.next"]
        next.tap()
        XCTAssertEqual(wrap.label, "Good, varied examples matter. A robot that never saw a green apple gets fooled.")
        next.tap()
        XCTAssertTrue(wrap.label.hasPrefix("Chatbots use the same idea"))
        next.tap()
        XCTAssertEqual(wrap.label, "Your turn! I read a few sentences. Which word comes next? Ripe apples are red and…")
        XCTAssertFalse(next.exists)
        XCTAssertEqual(any(app, "wrap.bar.big").value as? String, "50%")
        XCTAssertEqual(any(app, "wrap.bar.shiny").value as? String, "25%")
        XCTAssertEqual(any(app, "wrap.bar.sour").value as? String, "25%")
        if shots { saveScreenshot("005-wrap-words") }
        app.buttons["wrap.word.shiny"].tap()
        XCTAssertEqual(wrap.label, "\"big\" came next most often in what I read. That's next-word guessing!")
        XCTAssertTrue(next.waitForExistence(timeout: 2))
        next.tap()
        XCTAssertEqual(wrap.label, "The end. Thanks for teaching me!")
        if shots { saveScreenshot("005-wrap-end") }
        app.buttons["wrap.playAgain"].tap()
        XCTAssertTrue(any(app, "title.screen").waitForExistence(timeout: 5))
    }

    @MainActor
    func testTestAndWrapUpFromLaunchArgument() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-startStage", "test"]
        app.launch()
        XCTAssertTrue(any(app, "test.screen").waitForExistence(timeout: 10))
        walkTestAndWrapUp(app, shots: true)
    }

    @MainActor
    func testFullFlowUnderThreeMinutes() throws {
        let start = Date()
        let app = XCUIApplication()
        app.launch()
        app.buttons["title.start"].tap()
        let next = app.buttons["teach.dialogueNext"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        while next.exists { next.tap() }
        let ripe = app.buttons["teach.ripe"], notYet = app.buttons["teach.notYet"]
        for i in 0..<6 { (i.isMultiple(of: 2) ? ripe : notYet).tap() }
        app.buttons["teach.train"].tap()
        let train = app.buttons["train.train"]
        XCTAssertTrue(train.waitForExistence(timeout: 5))
        train.tap()
        let test = app.buttons["train.test"]
        XCTAssertTrue(test.wait(for: \.isEnabled, toEqual: true, timeout: 10))
        test.tap()
        walkTestAndWrapUp(app, shots: false)
        app.buttons["title.start"].tap()
        XCTAssertTrue(app.staticTexts["teach.dialogue"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["teach.dialogue"].label, "Beep! I'm Pip. My brain is brand new… it knows nothing yet.")
        XCTAssertLessThan(Date().timeIntervalSince(start), 180)
    }
}
