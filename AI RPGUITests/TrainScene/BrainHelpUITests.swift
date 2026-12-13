//
//  BrainHelpUITests.swift
//  AI RPGUITests
//
//  Spec 008 · Explain Pip's brain diagram. Acceptance criteria 4–10.
//  Updated for specs 018/019 (focus mode, learning lines; intro is 13 lines).
//  Written blind from docs/specs/008-brain-diagram-help.md.
//  AC12–13 (highlight, fit) are visual reviews.
//

import XCTest

final class BrainHelpUITests: XCTestCase {

    private var app: XCUIApplication!

    private let brainLines = [
        "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
        "Left dots: the two numbers I see in an apple, how red and how damaged.",
        "Middle dots: my thinking. The brighter a dot, the bigger its number.",
        "Right dot: my answer, how sure I am it is a best apple. Bright means best!",
        "Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.",
        "Training changes the lines a little at each step, until I pick the same best apples as you.",
    ]
    private let learningLines = [
        "Here is how I learn, in four steps. Watch my brain!",
        "One, I guess. The two numbers of an apple flow along my lines to my answer.",
        "Two, I check. I compare my answer with yours. The gap between them is my oops.",
        "Three, I nudge. Lines that pushed the wrong way get a little weaker, the others a little stronger.",
        "Four, I repeat. Again and again, on all your apples, until the oops is small!",
    ]
    private let oopsLines = [
        "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
        "Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.",
    ]
    private let startLine = "Press Train and watch my brain learn!"
    private let agreeLine = "I agree with all your examples now!"
    private let legend = "Solid line pushes toward best. Dashed line pushes toward not best. Thicker line is stronger. Brighter dot means a bigger number."
    private let helpLabel = "What is Pip's brain?"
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
            // Brain and learning lines run in focus mode (spec 018): the action
            // buttons are hidden then, so the disabled check is for the Oops lines.
            let inFocus = brainLines.contains(current) || learningLines.contains(current)
            for id in helpButtons where !inFocus {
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

    // MARK: AC4, AC5

    @MainActor
    func testColumnLabels() throws {
        launchAtTrain(skipIntros: true)
        let brainElement = element("train.brain")
        XCTAssertTrue(brainElement.waitForExistence(timeout: 5), "train.brain missing")
        XCTAssertEqual(brainElement.label, "Pip's brain: 2 inputs, 4 hidden neurons, 1 output", "train.brain label changed")

        let expected = [("inputs", "What Pip sees"), ("hidden", "Thinking"), ("output", "Answer")]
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
        XCTAssertEqual(shown, brainLines + learningLines + oopsLines)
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
        XCTAssertEqual(walkHelp("brain ?"), brainLines + learningLines)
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
        XCTAssertEqual(walkHelp("brain ? after a round"), brainLines + learningLines)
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
