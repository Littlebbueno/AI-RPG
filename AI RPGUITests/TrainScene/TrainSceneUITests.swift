//
//  TrainSceneUITests.swift
//  AI RPGUITests
//
//  Spec 004 · Train scene. Acceptance criteria 10–14.
//  Written blind from docs/specs/004-train-scene.md.
//

import XCTest

final class TrainSceneUITests: XCTestCase {

    private var app: XCUIApplication!

    private let startLine = "Press Train and watch Wally's brain learn!"
    private let agreeLine = "I agree with all your examples now!"
    private let mixLine = "I still mix some up. Train me again?"

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    @MainActor
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func button(_ identifier: String) -> XCUIElement {
        app.buttons.matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func waitFor(_ element: XCUIElement, _ format: String, _ args: CVarArg..., timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: format, argumentArray: args)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        waitFor(element, "exists == false", timeout: timeout)
    }

    /// The percent shown by the oops meter's accessibility value, e.g. "73%" → 73.
    @MainActor
    private func oopsPercent(file: StaticString = #filePath, line: UInt = #line) -> Int? {
        let oops = element("train.oops")
        guard let value = oops.value as? String else {
            XCTFail("train.oops has no string value", file: file, line: line)
            return nil
        }
        guard value.hasSuffix("%"), let n = Int(value.dropLast()) else {
            XCTFail("train.oops value \"\(value)\" is not \"<n>%\"", file: file, line: line)
            return nil
        }
        return n
    }

    @MainActor
    private func launchAtTrain() {
        app.launchArguments = ["-startStage", "train", "-skipIntros"]
        app.launch()
        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 10), "train.screen not shown")
    }

    @MainActor
    private func exampleCount() -> Int {
        var count = 0
        while element("train.example.\(count)").exists { count += 1 }
        return count
    }

    private let examplePattern = NSPredicate(
        format: "SELF MATCHES %@",
        "^Tomato: (green|orange|red), (small|medium|big), (no|some|many) holes, taught (good|bad), Wally (agrees|disagrees)$")

    // MARK: AC10

    @MainActor
    func testStartStateFromLaunchArgument() throws {
        launchAtTrain()
        XCTAssertTrue(element("train.example.0").waitForExistence(timeout: 5))
        XCTAssertEqual(exampleCount(), 6, "expected 6 taught tomatoes")
        for i in 0..<6 {
            let label = element("train.example.\(i)").label
            XCTAssertTrue(examplePattern.evaluate(with: label), "unexpected tomato label: \(label)")
        }

        XCTAssertEqual(element("train.steps").label, "Steps: 0")
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine))

        let train = button("train.train")
        let test = button("train.test")
        XCTAssertTrue(train.exists)
        XCTAssertEqual(train.label, "Train")
        XCTAssertTrue(train.isEnabled)
        XCTAssertTrue(test.exists)
        XCTAssertEqual(test.label, "Test Wally")
        XCTAssertFalse(test.isEnabled, "Test enabled before any training")
    }

    @MainActor
    func testStaticLabels() throws {
        launchAtTrain()
        XCTAssertEqual(element("train.gohan").label, "Gohan, an old farmer")
        XCTAssertEqual(element("train.brain").label, "Wally's brain: 3 inputs, 4 hidden neurons, 1 output")
        XCTAssertEqual(element("train.oops").label, "Oops meter")
        XCTAssertTrue(element("train.chart").exists, "train.chart missing")
        let percent = try XCTUnwrap(oopsPercent())
        XCTAssertTrue((0...100).contains(percent))
    }

    // MARK: AC11, AC12

    @MainActor
    func testTrainRound() throws {
        launchAtTrain()
        let train = button("train.train")
        let test = button("train.test")
        let steps = element("train.steps")
        XCTAssertTrue(train.waitForExistence(timeout: 5))
        let before = try XCTUnwrap(oopsPercent())

        train.tap()
        // While the round runs (steps not yet 300) both buttons are disabled.
        if steps.label != "Steps: 300" {
            XCTAssertFalse(train.isEnabled, "Train enabled while a round runs")
            XCTAssertFalse(test.isEnabled, "Test enabled while a round runs")
        }

        XCTAssertTrue(waitFor(steps, "label == %@", "Steps: 300", timeout: 6), "round did not end within 6 s")
        XCTAssertTrue(waitFor(test, "enabled == true", timeout: 2), "Test not enabled after the round")
        XCTAssertTrue(waitFor(train, "enabled == true", timeout: 2), "Train not enabled after the round")
        let after = try XCTUnwrap(oopsPercent())
        XCTAssertLessThan(after, before, "oops meter did not drop (\(before)% → \(after)%)")

        // AC12: truthful examples (topped up automatically) are all learned.
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", agreeLine))
        for i in 0..<exampleCount() {
            let label = element("train.example.\(i)").label
            XCTAssertTrue(label.hasSuffix("Wally agrees"), "train.example.\(i): \(label)")
        }
    }

    @MainActor
    func testSecondRoundAddsSteps() throws {
        launchAtTrain()
        let train = button("train.train")
        let steps = element("train.steps")
        train.tap()
        XCTAssertTrue(waitFor(steps, "label == %@", "Steps: 300", timeout: 6))
        XCTAssertTrue(waitFor(train, "enabled == true", timeout: 2))
        train.tap()
        XCTAssertTrue(waitFor(steps, "label == %@", "Steps: 600", timeout: 6))
        let dialogue = element("train.dialogue").label
        XCTAssertTrue(dialogue == agreeLine || dialogue == mixLine, "unexpected dialogue: \(dialogue)")
    }

    @MainActor
    func testSelectingAnTomatoKeepsScreen() throws {
        launchAtTrain()
        let tomato = element("train.example.3")
        XCTAssertTrue(tomato.waitForExistence(timeout: 5))
        tomato.tap()
        XCTAssertTrue(element("train.screen").exists)
        XCTAssertTrue(element("train.brain").exists)
    }

    // MARK: AC13

    @MainActor
    func testComingFromTeachUsesSortedTomatoes() throws {
        app.launchArguments = ["-startStage", "teach", "-skipIntros"]
        app.launch()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 10))
        let next = button("teach.dialogueNext")
        for _ in 0..<3 {
            XCTAssertTrue(next.waitForExistence(timeout: 5))
            next.tap()
        }
        XCTAssertTrue(waitForDisappearance(next))
        let ripe = button("teach.ripe")
        for _ in 0..<7 {
            XCTAssertTrue(waitFor(ripe, "enabled == true"))
            ripe.tap()
        }
        let teachTrain = button("teach.train")
        XCTAssertTrue(waitFor(teachTrain, "enabled == true"))
        teachTrain.tap()

        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 5), "train.screen not shown")
        XCTAssertTrue(element("train.example.0").waitForExistence(timeout: 5))
        XCTAssertEqual(exampleCount(), 7, "expected one train.example per sorted tomato")
        for i in 0..<7 {
            let label = element("train.example.\(i)").label
            XCTAssertTrue(examplePattern.evaluate(with: label), "unexpected tomato label: \(label)")
            XCTAssertTrue(label.contains(", taught good, "), "tomato \(i) was sorted as Good: \(label)")
        }
    }

    // MARK: AC14

    @MainActor
    func testTestButtonMovesToTestStage() throws {
        launchAtTrain()
        let train = button("train.train")
        train.tap()
        let test = button("train.test")
        XCTAssertTrue(waitFor(test, "enabled == true", timeout: 6))
        test.tap()
        XCTAssertTrue(waitForDisappearance(element("train.screen")), "train.screen still shown after Test")
        let placeholder = element("placeholder.test")
        let realScene = element("test.screen")
        XCTAssertTrue(placeholder.waitForExistence(timeout: 5) || realScene.exists, "test stage not shown")
    }
}
