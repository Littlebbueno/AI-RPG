//
//  OopsHelpUITests.swift
//  AI RPGUITests
//
//  Spec 007 · Explain the Oops meter. Acceptance criteria 4–12.
//  Written blind from docs/specs/007-oops-meter-help.md.
//
//  UI tests cannot read TrainHelp.introLines, so the intro is walked until the Next
//  arrow goes away. Unit tests pin introLines; here the walk must start with the
//  first line shown on arrival and contain the two .oops lines in order (spec 008
//  may add brain lines before them).
//

import XCTest

final class OopsHelpUITests: XCTestCase {

    private var app: XCUIApplication!

    private let oopsLines = [
        "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
        "Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.",
    ]
    private let startLine = "Press Train and watch my brain learn!"
    private let agreeLine = "I agree with all your examples now!"
    private let caption = "Oops = how wrong Pip is"
    private let helpLabel = "What is the Oops meter?"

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

    /// AC10: while a help line shows, Train, Test and "?" are disabled and Next is there.
    @MainActor
    private func assertHelpState(_ where_: String, file: StaticString = #filePath, line: UInt = #line) {
        let next = button("train.dialogueNext")
        XCTAssertTrue(next.exists, "train.dialogueNext missing (\(where_))", file: file, line: line)
        XCTAssertEqual(next.label, "Next", file: file, line: line)
        // Brain and learning lines run in focus mode (specs 018/019): Train, Test and "?"
        // are hidden then. Only the Oops lines keep the normal screen.
        guard oopsLines.contains(element("train.dialogue").label) else { return }
        XCTAssertFalse(button("train.train").isEnabled, "train.train enabled during help (\(where_))", file: file, line: line)
        XCTAssertFalse(button("train.test").isEnabled, "train.test enabled during help (\(where_))", file: file, line: line)
        XCTAssertFalse(button("train.oopsHelp").isEnabled, "train.oopsHelp enabled during help (\(where_))", file: file, line: line)
    }

    /// Taps Next until it goes away; returns every line shown, starting with the current one.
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
            assertHelpState("\(where_), line \(shown.count)", file: file, line: line)
            next.tap()
            _ = waitFor(dialogue, "label != %@", current, timeout: 3)
        }
        XCTAssertTrue(waitFor(next, "exists == false"), "train.dialogueNext still shown after the help (\(where_))",
                      file: file, line: line)
        return shown
    }

    @MainActor
    private func assertContainsOopsLines(_ shown: [String], _ where_: String,
                                         file: StaticString = #filePath, line: UInt = #line) {
        guard let i = shown.firstIndex(of: oopsLines[0]) else {
            return XCTFail("oops line 1 not shown (\(where_)): \(shown)", file: file, line: line)
        }
        XCTAssertTrue(i + 1 < shown.count && shown[i + 1] == oopsLines[1],
                      "oops line 2 does not follow line 1 (\(where_)): \(shown)", file: file, line: line)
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

    // MARK: AC4, AC5, AC10

    @MainActor
    func testFirstArrivalShowsIntro() throws {
        launchAtTrain(skipIntros: false)
        let dialogue = element("train.dialogue")
        let next = button("train.dialogueNext")
        XCTAssertTrue(next.waitForExistence(timeout: 5), "no intro Next arrow on first arrival")
        XCTAssertTrue(waitFor(button("train.train"), "exists == false"), "train.train shown in focus mode")
        XCTAssertFalse(button("train.test").exists, "train.test shown in focus mode")
        let first = dialogue.label
        XCTAssertNotEqual(first, startLine, "intro not shown: dialogue is the normal line")

        let shown = walkHelp("intro")
        XCTAssertEqual(shown.first, first)
        assertContainsOopsLines(shown, "intro")
        XCTAssertEqual(Set(shown).count, shown.count, "an intro line was shown twice: \(shown)")
        XCTAssertNotNil(shown.last, "no intro lines")

        XCTAssertTrue(waitFor(dialogue, "label == %@", startLine), "after the intro: got \(dialogue.label)")
        XCTAssertTrue(waitFor(button("train.train"), "enabled == true"), "train.train not enabled after the intro")
        XCTAssertFalse(button("train.test").isEnabled, "train.test enabled before any training")
        XCTAssertTrue(waitFor(button("train.oopsHelp"), "enabled == true"), "train.oopsHelp not enabled after the intro")
    }

    // MARK: AC6

    @MainActor
    func testSkipIntros() throws {
        launchAtTrain(skipIntros: true)
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine),
                      "dialogue: got \(element("train.dialogue").label)")
        XCTAssertFalse(button("train.dialogueNext").exists, "train.dialogueNext shown with -skipIntros")
        XCTAssertTrue(button("train.train").isEnabled)
        XCTAssertEqual(element("train.steps").label, "Steps: 0")
    }

    // MARK: AC7, AC8

    @MainActor
    func testCaptionAndHelpButton() throws {
        launchAtTrain(skipIntros: true)
        let cap = element("train.oopsCaption")
        XCTAssertTrue(cap.waitForExistence(timeout: 5), "train.oopsCaption missing")
        XCTAssertEqual(cap.label, caption)
        XCTAssertTrue(cap.isHittable, "caption not on screen")

        let meter = element("train.oops").frame
        let c = cap.frame
        let verticalOverlap = c.minY < meter.maxY && meter.minY < c.maxY
        let horizontalOverlap = c.minX < meter.maxX && meter.minX < c.maxX
        let gap = max(c.minY - meter.maxY, meter.minY - c.maxY)
        XCTAssertTrue(verticalOverlap || (horizontalOverlap && gap <= 24),
                      "caption \(c) is not next to the meter \(meter)")

        let help = button("train.oopsHelp")
        XCTAssertTrue(help.waitForExistence(timeout: 5), "train.oopsHelp missing")
        XCTAssertEqual(help.label, helpLabel)
        XCTAssertGreaterThanOrEqual(help.frame.width + 0.5, 44, "help button narrower than 44 pt: \(help.frame)")
        XCTAssertGreaterThanOrEqual(help.frame.height + 0.5, 44, "help button shorter than 44 pt: \(help.frame)")
        XCTAssertTrue(help.isEnabled)
        XCTAssertTrue(help.isHittable)
    }

    @MainActor
    func testCaptionStaysDuringHelpAndRound() throws {
        launchAtTrain(skipIntros: false)
        _ = walkHelp("intro")
        XCTAssertTrue(waitFor(element("train.oopsCaption"), "label == %@", caption), "caption missing after the intro")
        runRound()
        XCTAssertEqual(element("train.oopsCaption").label, caption, "caption changed after a round")
    }

    // MARK: AC9, AC10

    @MainActor
    func testHelpButtonBeforeAnyRound() throws {
        launchAtTrain(skipIntros: true)
        let dialogue = element("train.dialogue")
        XCTAssertTrue(waitFor(dialogue, "label == %@", startLine))
        button("train.oopsHelp").tap()
        XCTAssertTrue(waitFor(dialogue, "label == %@", oopsLines[0]), "help line 1: got \(dialogue.label)")
        let shown = walkHelp("? before a round")
        XCTAssertEqual(shown, oopsLines)
        XCTAssertTrue(waitFor(dialogue, "label == %@", startLine), "after help: got \(dialogue.label)")
        XCTAssertTrue(button("train.train").isEnabled)
        XCTAssertFalse(button("train.test").isEnabled, "train.test enabled before any training")
        XCTAssertTrue(button("train.oopsHelp").isEnabled)
        XCTAssertEqual(element("train.steps").label, "Steps: 0", "help changed the steps")
    }

    @MainActor
    func testHelpButtonAfterARound() throws {
        launchAtTrain(skipIntros: true)
        runRound()
        let dialogue = element("train.dialogue")
        XCTAssertTrue(waitFor(dialogue, "label == %@", agreeLine), "after round: got \(dialogue.label)")
        let stepsBefore = element("train.steps").label

        button("train.oopsHelp").tap()
        XCTAssertTrue(waitFor(dialogue, "label == %@", oopsLines[0]), "help line 1: got \(dialogue.label)")
        let shown = walkHelp("? after a round")
        XCTAssertEqual(shown, oopsLines)
        XCTAssertTrue(waitFor(dialogue, "label == %@", agreeLine), "after help: got \(dialogue.label)")
        XCTAssertTrue(button("train.train").isEnabled)
        XCTAssertTrue(button("train.test").isEnabled, "train.test not re-enabled after help")
        XCTAssertEqual(element("train.steps").label, stepsBefore, "help changed the steps")
    }

    @MainActor
    func testHelpButtonAfterIntro() throws {
        launchAtTrain(skipIntros: false)
        _ = walkHelp("intro")
        let dialogue = element("train.dialogue")
        XCTAssertTrue(waitFor(dialogue, "label == %@", startLine))
        XCTAssertTrue(waitFor(button("train.oopsHelp"), "enabled == true"))
        button("train.oopsHelp").tap()
        XCTAssertEqual(walkHelp("? after intro"), oopsLines)
        XCTAssertTrue(waitFor(dialogue, "label == %@", startLine), "after help: got \(dialogue.label)")
    }

    // MARK: AC11

    @MainActor
    func testHelpDisabledWhileRoundRuns() throws {
        launchAtTrain(skipIntros: true)
        let train = button("train.train")
        let help = button("train.oopsHelp")
        let steps = element("train.steps")
        XCTAssertTrue(help.isEnabled)
        train.tap()
        if steps.label != "Steps: 300" {
            XCTAssertFalse(help.isEnabled, "train.oopsHelp enabled while a round runs")
        }
        XCTAssertTrue(waitFor(steps, "label == %@", "Steps: 300", timeout: 15), "round did not finish")
        XCTAssertTrue(waitFor(help, "enabled == true"), "train.oopsHelp not enabled after the round")
        XCTAssertFalse(button("train.dialogueNext").exists, "a help sequence started by itself")
    }

    // MARK: AC12

    @MainActor
    func testPlayAgainDoesNotReplayIntro() throws {
        launchAtTrain(skipIntros: false)
        _ = walkHelp("intro")
        runRound()
        button("train.test").tap()

        let reveal = button("test.reveal")
        XCTAssertTrue(reveal.waitForExistence(timeout: 5), "test.reveal missing")
        reveal.tap()
        let testNext = button("test.next")
        XCTAssertTrue(testNext.waitForExistence(timeout: 5), "test.next missing")
        testNext.tap()

        XCTAssertTrue(element("wrap.screen").waitForExistence(timeout: 5), "wrap.screen not shown")
        let wrapNext = button("wrap.next")
        for _ in 0..<3 {
            XCTAssertTrue(waitFor(wrapNext, "hittable == true"), "wrap.next missing")
            wrapNext.tap()
        }
        let word = button("wrap.word.clean")
        XCTAssertTrue(word.waitForExistence(timeout: 5), "wrap.word.clean missing")
        word.tap()
        XCTAssertTrue(waitFor(wrapNext, "hittable == true"), "wrap.next missing after the word")
        wrapNext.tap()
        let again = button("wrap.playAgain")
        XCTAssertTrue(again.waitForExistence(timeout: 5), "wrap.playAgain missing")
        again.tap()

        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 5), "title not shown after Play again")
        start.tap()
        let teachNext = button("teach.dialogueNext")
        for _ in 0..<3 {
            XCTAssertTrue(teachNext.waitForExistence(timeout: 5), "teach.dialogueNext missing")
            teachNext.tap()
        }
        let best = button("teach.best")
        for _ in 0..<6 {
            XCTAssertTrue(waitFor(best, "enabled == true"), "teach.best disabled")
            best.tap()
        }
        let teachTrain = button("teach.train")
        XCTAssertTrue(waitFor(teachTrain, "enabled == true"), "teach.train not enabled")
        teachTrain.tap()

        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 5), "train.screen not shown the second time")
        XCTAssertTrue(waitFor(element("train.dialogue"), "label == %@", startLine),
                      "second arrival: got \(element("train.dialogue").label)")
        XCTAssertFalse(button("train.dialogueNext").exists, "intro replayed after Play again")
        XCTAssertTrue(button("train.train").isEnabled)
    }
}
