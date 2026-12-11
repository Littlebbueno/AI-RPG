import XCTest

/// Developer smoke UI test for spec 003 (QA owns the full blind suite).
final class TeachDevUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Saves a PNG to /tmp/airpg-dev-shots for delivery notes (simulator only, best effort).
    @MainActor
    private func saveScreenshot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let url = URL(fileURLWithPath: "/tmp/airpg-dev-shots/\(name).png")
        try? data.write(to: url)
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testTeachFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-startStage", "teach"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["teach.screen"].waitForExistence(timeout: 10))
        let dialogue = app.staticTexts["teach.dialogue"]
        XCTAssertEqual(dialogue.label, "Beep! I'm Pip. My brain is brand new… it knows nothing yet.")
        let ripe = app.buttons["teach.ripe"], notYet = app.buttons["teach.notYet"]
        let undo = app.buttons["teach.undo"], train = app.buttons["teach.train"]
        XCTAssertFalse(ripe.isEnabled)
        XCTAssertFalse(notYet.isEnabled)
        let next = app.buttons["teach.dialogueNext"]
        next.tap()
        XCTAssertEqual(dialogue.label, "Can you teach me which apples are ripe?")
        next.tap()
        XCTAssertEqual(dialogue.label, "Tip: ripe apples are red and big. Drop each apple in a basket!")
        next.tap()
        XCTAssertFalse(next.exists)
        XCTAssertEqual(dialogue.label, "Ripe or not yet?")
        XCTAssertTrue(ripe.isEnabled)
        XCTAssertFalse(undo.isEnabled)
        XCTAssertFalse(train.isEnabled)

        let progress = app.staticTexts["teach.progress"]
        XCTAssertEqual(progress.label, "0 of 12 apples sorted")
        XCTAssertTrue(app.descendants(matching: .any)["teach.apple"].label.hasPrefix("Apple: "))
        ripe.tap()
        XCTAssertEqual(progress.label, "1 of 12 apples sorted")
        undo.tap()
        XCTAssertEqual(progress.label, "0 of 12 apples sorted")
        for i in 0..<6 { (i.isMultiple(of: 2) ? ripe : notYet).tap() }
        XCTAssertEqual(progress.label, "6 of 12 apples sorted")
        XCTAssertTrue(train.isEnabled)
        XCTAssertEqual(dialogue.label, "I think I've got enough examples. Let's train!")
        saveScreenshot("003-teach-sorting")
        for _ in 6..<12 { ripe.tap() }
        XCTAssertFalse(app.descendants(matching: .any)["teach.apple"].exists)
        XCTAssertFalse(ripe.isEnabled)
        XCTAssertFalse(notYet.isEnabled)
        saveScreenshot("003-teach-finished")
        train.tap()
        XCTAssertTrue(app.descendants(matching: .any)["train.screen"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["train.example.11"].exists)
        XCTAssertFalse(app.buttons["train.example.12"].exists)
    }
}
