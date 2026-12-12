//
//  NeuronReadabilityUITests.swift
//  AI RPGUITests
//
//  Spec 010 (round 4) · Readable neurons. Acceptance criteria 5–7, 9.
//  Written blind from docs/specs/010-neuron-readability.md.
//  AC8 is a visual review (Design).
//

import XCTest

final class NeuronReadabilityUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    @MainActor
    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor
    private func launchAtTrain() {
        app.launchArguments = ["-startStage", "train", "-skipIntros"]
        app.launch()
        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 10), "train.screen not shown")
        XCTAssertTrue(element("train.example.0").waitForExistence(timeout: 5))
    }

    @MainActor
    private func waitFor(_ e: XCUIElement, _ format: String, _ args: CVarArg..., timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: format, argumentArray: args)
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: e)], timeout: timeout) == .completed
    }

    @MainActor
    private func text(_ e: XCUIElement) -> String {
        if !e.label.isEmpty { return e.label }
        return (e.value as? String) ?? ""
    }

    // MARK: AC5

    @MainActor
    func testReadoutsExist() {
        launchAtTrain()
        for id in ["train.brainInput.red", "train.brainInput.size", "train.brainOutput"] {
            XCTAssertTrue(element(id).waitForExistence(timeout: 5), "\(id) missing")
        }
        XCTAssertEqual(element("train.brain").label, "Pip's brain: 2 inputs, 4 hidden neurons, 1 output")
    }

    @MainActor
    func testRednessAndSizeFollowTheSelectedApple() throws {
        launchAtTrain()
        let apples = Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed)
        var i = 0
        while element("train.example.\(i)").exists { i += 1 }
        XCTAssertGreaterThan(i, 0)
        for index in 0..<i {
            element("train.example.\(index)").tap()
            let apple = apples[index]
            let red = "redness \(BrainReadout.percent(apple.redness))%"
            let size = "size \(BrainReadout.percent(apple.size))%"
            XCTAssertTrue(waitFor(element("train.brainInput.red"), "label == %@", red),
                          "apple \(index): expected '\(red)', got '\(text(element("train.brainInput.red")))'")
            XCTAssertTrue(waitFor(element("train.brainInput.size"), "label == %@", size),
                          "apple \(index): expected '\(size)', got '\(text(element("train.brainInput.size")))'")
        }
    }

    // MARK: AC6

    @MainActor
    func testOutputBeforeAndAfterTraining() throws {
        launchAtTrain()
        let apples = Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed)
        let initial = GameFlow().brain

        var teaching = TeachingSession(apples: apples)
        for _ in 0..<6 { teaching.label(ripe: teaching.currentApple!.isRipe) }
        var session = TrainingSession(network: initial, examples: teaching.examples)
        session.trainRound()

        let apple = apples[0]
        let before = "ripe? \(BrainReadout.percent(initial.predict(apple.features)[0]))%"
        let after = "ripe? \(BrainReadout.percent(session.network.predict(apple.features)[0]))%"

        element("train.example.0").tap()
        XCTAssertTrue(waitFor(element("train.brainOutput"), "label == %@", before),
                      "before training: expected '\(before)', got '\(text(element("train.brainOutput")))'")

        let train = app.buttons["train.train"]
        XCTAssertTrue(train.waitForExistence(timeout: 5))
        train.tap()
        XCTAssertTrue(waitFor(element("train.steps"), "label == %@", "Steps: 300", timeout: 60))
        XCTAssertTrue(waitFor(element("train.brainOutput"), "label == %@", after, timeout: 15),
                      "after training: expected '\(after)', got '\(text(element("train.brainOutput")))'")
    }

    // MARK: AC7

    @MainActor
    func testReadoutLayout() throws {
        launchAtTrain()
        let brain = element("train.brain").frame
        let red = element("train.brainInput.red").frame
        let size = element("train.brainInput.size").frame
        let output = element("train.brainOutput").frame
        XCTAssertLessThan(red.midY, size.midY, "redness readout must be above size readout")
        XCTAssertLessThan(red.midX, output.midX, "input readouts must be left of the output readout")
        XCTAssertLessThan(size.midX, output.midX)
        for (name, f) in [("red", red), ("size", size), ("output", output)] {
            XCTAssertTrue(brain.insetBy(dx: -1, dy: -1).contains(f), "\(name) readout \(f) outside train.brain \(brain)")
        }
    }

    // MARK: AC9

    @MainActor
    func testHelpLegendStillThere() throws {
        launchAtTrain()
        XCTAssertTrue(element("train.brainHelp").waitForExistence(timeout: 5))
        XCTAssertTrue(element("train.brainLegend").exists)
        XCTAssertTrue(element("train.oops").exists)
    }
}
