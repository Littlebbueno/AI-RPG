//
//  BrainHelpUITests.swift
//  AI RPGUITests
//
//  Spec 008 · Explain Wally's brain diagram. Acceptance criteria 4–10.
//  Written blind from docs/specs/008-brain-diagram-help.md.
//  AC12–13 (highlight, fit) are visual reviews.
//

import XCTest

final class BrainHelpUITests: XCTestCase {

    private var app: XCUIApplication!

    private let brainLines = [
        "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
        "Left dots: what I see in a tomato. How red it is, how big it is and how many holes it has.",
        "Middle dots: my thinking. Each one mixes red, size and holes in its own way.",
        "Right dot: my answer. When it glows, I say good!",
        "Lines are connections. Thicker means stronger. Solid pushes toward good, dashed toward bad.",
        "Training changes the lines a little at each step, until my answers match yours.",
    ]
    private let oopsLines = [
        "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
        "Each time you press Train, I guess, check my mistakes and nudge my brain. The oops should shrink!",
    ]
    private let startLine = "Press Train and watch Wally's brain learn!"
    private let agreeLine = "I agree with all your examples now!"
    private let legend = "Solid line pushes toward good. Dashed line pushes toward bad. Thicker line is stronger."
    private let helpLabel = "What is Wally's brain?"
    private let helpButtons = ["train.train", "train.test", "train.oopsHelp", "train.brainHelp"]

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
    private func waitFor(_ element: XCUIElement, _ format: String, _ args: Any..., timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: format, argumentArray: args)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func launchAtTrain(skipIntros: Bool) {
        app.launchArguments = ["-startStage", "train"] + (skipIntros ? ["-skipIntros"] : [])
        app.launch()
        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 10), "train.screen not shown")
    }

    /// Text of a static text or other element (label, falling back to value).
    @MainActor
    private func text(_ e: XCUIElement) -> String {
        e.label.isEmpty ? (e.value as? String ?? "") : e.label
    }

    /// Taps Next until it goes away, checking AC10 on every line; returns the lines shown.
    @MainActor
    private func walkHelp(_ where_: String, file: StaticString = #filePath, line: UInt = #line) -> [String] {
        let next = button("train.dialogueNext")
        let dialogue = element("train.dialogue")
        XCTAssertTrue(next.waitForExistence(timeout: 5), "train.dialogueNext missing (\(where_))", file: file, line: line)
        var shown: [String] = []
        for _ in 0..<15 {
            guard next.exists else { break }
            let current = dialogue.label
            shown.append(current)
            for id in helpButtons {
                let b = button(id)
                XCTAssertTrue(b.exists, "\(id) missing (\(where_), line \(shown.count))", file: file, line: line)
                XCTAssertFalse(b.isEnabled, "\(id) enabled during help (\(where_), line \(shown.count))",
                               file: file, line: line)
            }
            next.tap()
            _ = waitFor(dialogue, "label != %@", current, timeout: 3)
        }
        XCTAssertTrue(waitFor(next, "exists == false"), "train.dialogueNext still shown after the help (\(where_))",
                      file: file, line: line)
        return shown
    }

    @MainActor
    private func runRound(file: StaticString = #filePath, line: UInt = #line) {
        let train = button("train.train")
        XCTAssertTrue(waitFor(train, "enabled == true"), "train.train not enabled", file: file, line: line)
        train.tap()
        XCTAssertTrue(waitFor(element("train.steps"), "label == %@", "Steps: 300", timeout: 15), "round did not finish",
                      file: file, line: line)
        XCTAssertTrue(waitFor(button("train.test"), "enabled == true"), "train.test not enabled after the round",
                      file: file, line: line)
    }

    // MARK: Spec 011 AC12: three input labels

    @MainActor
    func testInputLabelsRedSizeHoles() throws {
        launchAtTrain(skipIntros: true)
        let names = ["red", "size", "holes"]
        var frames: [CGRect] = []
        for name in names {
            let e = element("train.brainInput.\(name)")
            XCTAssertTrue(e.waitForExistence(timeout: 5), "train.brainInput.\(name) missing")
            XCTAssertEqual(text(e), name, "train.brainInput.\(name) text")
            frames.append(e.frame)
        }
        XCTAssertLessThan(frames[0].midY, frames[1].midY, "red not above size")
        XCTAssertLessThan(frames[1].midY, frames[2].midY, "size not above holes")
        let hidden = element("train.brainLabel.hidden")
        XCTAssertTrue(hidden.waitForExistence(timeout: 5))
        for (name, f) in zip(names, frames) {
            XCTAssertLessThan(f.midX, hidden.frame.midX, "\(name) input label not left of the hidden column")
        }
    }

    // MARK: AC4, AC5

    @MainActor
    func testColumnLabels() throws {
        launchAtTrain(skipIntros: true)
        let brainElement = element("train.brain")
        XCTAssertTrue(brainElement.waitForExistence(timeout: 5), "train.brain missing")
        XCTAssertEqual(brainElement.label, "Wally's brain: 3 inputs, 4 hidden neurons, 1 output", "train.brain label changed")

        let expected = [("inputs", "What Wally sees"), ("hidden", "Thinking"), ("output", "Answer")]
        var frames: [CGRect] = []
        for (part, label) in expected {
            let e = element("train.brainLabel.\(part)")
            XCTAssertTrue(e.waitForExistence(timeout: 5), "train.brainLabel.\(part) missing")
            XCTAssertEqual(text(e), label, "train.brainLabel.\(part)")
            frames.append(e.frame)
        }
        XCTAssertLessThan(frames[0].midX, frames[1].midX, "inputs label not left of hidden label")
        XCTAssertLessThan(frames[1].midX, frames[2].midX, "hidden label not left of output label")

        let brain = brainElement.frame
        for ((part, _), f) in zip(expected, frames) {
            XCTAssertGreaterThanOrEqual(f.minX + 0.5, brain.minX, "\(part) label sticks out left of the brain: \(f) vs \(brain)")
            XCTAssertLessThanOrEqual(f.maxX, brain.maxX + 0.5, "\(part) label sticks out right of the brain: \(f) vs \(brain)")
            XCTAssertLessThan(f.midY, brain.midY, "\(part) label is not above the brain's middle: \(f) vs \(brain)")
        }
    }

    // MARK: AC6, AC7

    @MainActor
    func testLegendAndHelpButton() throws {
        launchAtTrain(skipIntros: true)
        let legendElement = element("train.brainLegend")
        XCTAssertTrue(legendElement.waitForExistence(timeout: 5), "train.brainLegend missing")
        XCTAssertEqual(legendElement.label, legend)

        let help = button("train.brainHelp")
        XCTAssertTrue(help.waitForExistence(timeout: 5), "train.brainHelp missing")
        XCTAssertEqual(help.label, helpLabel)
        XCTAssertGreaterThanOrEqual(help.frame.width + 0.5, 44, "brain help button narrower than 44 pt: \(help.frame)")
        XCTAssertGreaterThanOrEqual(help.frame.height + 0.5, 44, "brain help button shorter than 44 pt: \(help.frame)")
        XCTAssertTrue(help.isEnabled)
        XCTAssertTrue(help.isHittable)
    }

    // MARK: AC8, AC10

    @MainActor
    func testIntroIsBrainTourThenOops() throws {
        launchAtTrain(skipIntros: false)
        let dialogue = element("train.dialogue")
        XCTAssertTrue(waitFor(dialogue, "label == %@", brainLines[0]), "intro does not start at brain line 1: \(dialogue.label)")
        let shown = walkHelp("intro")
        XCTAssertEqual(shown, brainLines + oopsLines)
        XCTAssertTrue(waitFor(dialogue, "label == %@", startLine), "after the intro: got \(dialogue.label)")
        XCTAssertTrue(waitFor(button("train.train"), "enabled == true"), "train.train not enabled after the intro")
        XCTAssertTrue(button("train.brainHelp").isEnabled, "train.brainHelp not enabled after the intro")
        XCTAssertTrue(button("train.oopsHelp").isEnabled, "train.oopsHelp not enabled after the intro")
        XCTAssertFalse(button("train.test").isEnabled, "train.test enabled before any training")
    }

    // MARK: AC9, AC10

    @MainActor
    func testBrainHelpBeforeAnyRound() throws {
        launchAtTrain(skipIntros: true)
        let dialogue = element("train.dialogue")
        XCTAssertTrue(waitFor(dialogue, "label == %@", startLine))
        button("train.brainHelp").tap()
        XCTAssertTrue(waitFor(dialogue, "label == %@", brainLines[0]), "brain help line 1: got \(dialogue.label)")
        XCTAssertEqual(walkHelp("brain ?"), brainLines)
        XCTAssertTrue(waitFor(dialogue, "label == %@", startLine), "after brain help: got \(dialogue.label)")
        XCTAssertTrue(button("train.train").isEnabled)
        XCTAssertTrue(button("train.brainHelp").isEnabled)
        XCTAssertTrue(button("train.oopsHelp").isEnabled)
        XCTAssertEqual(element("train.steps").label, "Steps: 0", "help changed the steps")
    }

    @MainActor
    func testBrainHelpAfterARound() throws {
        launchAtTrain(skipIntros: true)
        runRound()
        let dialogue = element("train.dialogue")
        XCTAssertTrue(waitFor(dialogue, "label == %@", agreeLine), "after round: got \(dialogue.label)")
        button("train.brainHelp").tap()
        XCTAssertEqual(walkHelp("brain ? after a round"), brainLines)
        XCTAssertTrue(waitFor(dialogue, "label == %@", agreeLine), "after brain help: got \(dialogue.label)")
        XCTAssertTrue(button("train.test").isEnabled, "train.test not re-enabled after brain help")
    }

    @MainActor
    func testOopsHelpDisablesBrainHelp() throws {
        launchAtTrain(skipIntros: true)
        button("train.oopsHelp").tap()
        XCTAssertEqual(walkHelp("oops ?"), oopsLines)
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine))
    }

    // MARK: AC10 (round)

    @MainActor
    func testBrainHelpDisabledWhileRoundRuns() throws {
        launchAtTrain(skipIntros: true)
        let help = button("train.brainHelp")
        let steps = element("train.steps")
        XCTAssertTrue(help.waitForExistence(timeout: 5))
        XCTAssertTrue(help.isEnabled)
        button("train.train").tap()
        if steps.label != "Steps: 300" {
            XCTAssertFalse(help.isEnabled, "train.brainHelp enabled while a round runs")
        }
        XCTAssertTrue(waitFor(steps, "label == %@", "Steps: 300", timeout: 15), "round did not finish")
        XCTAssertTrue(waitFor(help, "enabled == true"), "train.brainHelp not enabled after the round")
        XCTAssertFalse(button("train.dialogueNext").exists, "a help sequence started by itself")
    }
}
