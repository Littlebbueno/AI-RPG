import XCTest

/// Developer smoke UI test for spec 004 (QA owns the full blind suite).
final class TrainDevUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func saveScreenshot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? data.write(to: URL(fileURLWithPath: "/tmp/airpg-dev-shots/\(name).png"))
    }

    private func percent(_ element: XCUIElement) -> Int {
        Int(((element.value as? String) ?? "").replacingOccurrences(of: "%", with: "")) ?? -1
    }

    @MainActor
    func testTrainRound() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-startStage", "train"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["train.screen"].waitForExistence(timeout: 10))
        for i in 0..<6 { XCTAssertTrue(app.buttons["train.example.\(i)"].exists, "example \(i)") }
        XCTAssertFalse(app.buttons["train.example.6"].exists)
        let steps = app.staticTexts["train.steps"]
        let dialogue = app.staticTexts["train.dialogue"]
        let oops = app.descendants(matching: .any)["train.oops"]
        let train = app.buttons["train.train"], test = app.buttons["train.test"]
        XCTAssertEqual(steps.label, "Steps: 0")
        XCTAssertEqual(dialogue.label, "Press Train and watch my brain learn!")
        XCTAssertEqual(oops.label, "Oops meter")
        XCTAssertTrue(app.descendants(matching: .any)["train.brain"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["train.chart"].exists)
        XCTAssertFalse(test.isEnabled)
        XCTAssertTrue(train.isEnabled)
        let before = percent(oops)
        XCTAssertGreaterThan(before, 0)
        saveScreenshot("004-train-start")

        train.tap()
        XCTAssertFalse(train.isEnabled)
        XCTAssertFalse(test.isEnabled)
        sleep(1)
        saveScreenshot("004-train-running")
        XCTAssertTrue(steps.wait(for: \.label, toEqual: "Steps: 300", timeout: 6))
        XCTAssertTrue(test.wait(for: \.isEnabled, toEqual: true, timeout: 2))
        XCTAssertTrue(train.isEnabled)
        XCTAssertLessThan(percent(oops), before)
        XCTAssertEqual(dialogue.label, "I agree with all your examples now!")
        for i in 0..<6 {
            XCTAssertTrue(app.buttons["train.example.\(i)"].label.hasSuffix("Pip agrees"))
        }
        XCTAssertTrue(app.buttons["train.example.0"].label.hasPrefix("Apple: "))
        app.buttons["train.example.3"].tap()
        saveScreenshot("004-train-trained")

        test.tap()
        XCTAssertTrue(app.descendants(matching: .any)["placeholder.test"].waitForExistence(timeout: 5))
    }
}
