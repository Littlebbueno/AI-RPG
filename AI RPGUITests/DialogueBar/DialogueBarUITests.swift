//
//  DialogueBarUITests.swift
//  AI RPGUITests
//
//  Spec 006 · Wally's speech bubble at the bottom of the screen. Acceptance criteria 1–7.
//  Written blind from docs/specs/006-speech-bubble-bottom.md (and the identifiers of
//  specs 003–005). AC8 is covered by the existing tests; AC9–10 are visual reviews.
//  The Train launch adds `-skipIntros` (spec 007) so the Train help intro does not block `train.train`.
//

import XCTest

final class DialogueBarUITests: XCTestCase {

    private var app: XCUIApplication!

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
    private func launch(_ stage: String, screen: String) {
        app.launchArguments = ["-startStage", stage] + (stage == "train" ? ["-skipIntros"] : [])
        app.launch()
        XCTAssertTrue(element(screen).waitForExistence(timeout: 10), "\(screen) not shown for -startStage \(stage)")
    }

    /// AC1–AC6 for one scene in its current state.
    /// - Lower half: `frame.minY >= window.midY` for the bubble text and Wally.
    /// - Side by side: the vertical ranges of Wally and the bubble text overlap.
    /// - No on-screen button intersects the bubble text, except `<scene>.dialogueNext`
    ///   and a button that wraps the whole bubble (the tappable bubble itself).
    @MainActor
    private func assertDialogueBar(_ scene: String, _ state: String,
                                   file: StaticString = #filePath, line: UInt = #line) {
        let dialogue = element("\(scene).dialogue")
        // Spec 013: the portrait is Gohan's or Wally's; only the current speaker's id exists.
        let gohanPortrait = element("\(scene).gohan")
        _ = gohanPortrait.waitForExistence(timeout: 5)
        let wally = gohanPortrait.exists ? gohanPortrait : element("\(scene).wally")
        XCTAssertTrue(dialogue.waitForExistence(timeout: 5), "\(scene).dialogue missing (\(state))", file: file, line: line)
        XCTAssertTrue(wally.waitForExistence(timeout: 5), "\(scene).wally missing (\(state))", file: file, line: line)

        let window = app.windows.firstMatch.frame
        let d = dialogue.frame
        let p = wally.frame
        let tolerance: CGFloat = 0.5

        XCTAssertGreaterThanOrEqual(d.minY + tolerance, window.midY,
            "\(scene).dialogue not in the lower half (\(state)): minY \(d.minY), window midY \(window.midY)",
            file: file, line: line)
        XCTAssertGreaterThanOrEqual(p.minY + tolerance, window.midY,
            "\(scene).wally not in the lower half (\(state)): minY \(p.minY), window midY \(window.midY)",
            file: file, line: line)
        XCTAssertLessThanOrEqual(d.maxY, window.maxY + tolerance,
            "\(scene).dialogue runs off the bottom of the window (\(state))", file: file, line: line)

        XCTAssertTrue(p.minY < d.maxY && d.minY < p.maxY,
            "\(scene).wally \(p) and \(scene).dialogue \(d) are not side by side (\(state))", file: file, line: line)

        let inner = d.insetBy(dx: 1, dy: 1)
        for b in app.buttons.allElementsBoundByIndex where b.exists && b.isHittable {
            let id = b.identifier
            if id == "\(scene).dialogueNext" || id == "\(scene).dialogue" { continue }
            let f = b.frame
            if f.insetBy(dx: -1, dy: -1).contains(d) { continue } // the tappable bubble itself
            XCTAssertFalse(f.intersects(inner),
                "button '\(id)' (\(b.label)) \(f) overlaps \(scene).dialogue \(d) (\(state))", file: file, line: line)
        }
    }

    @MainActor
    private func assertHittable(_ identifier: String, _ state: String,
                                file: StaticString = #filePath, line: UInt = #line) {
        let b = button(identifier)
        XCTAssertTrue(b.waitForExistence(timeout: 5), "\(identifier) missing (\(state))", file: file, line: line)
        XCTAssertTrue(waitFor(b, "hittable == true"), "\(identifier) not hittable without scrolling (\(state))",
                      file: file, line: line)
    }

    // MARK: Teach (AC1, AC5–7)

    @MainActor
    func testTeachDialogueBar() throws {
        launch("teach", screen: "teach.screen")
        assertDialogueBar("teach", "intro line 1")
        assertHittable("teach.dialogueNext", "intro line 1")

        let next = button("teach.dialogueNext")
        for i in 0..<3 {
            assertHittable("teach.dialogueNext", "intro tap \(i + 1)")
            next.tap()
        }
        XCTAssertTrue(waitFor(element("teach.dialogue"), "label == %@", "Good or bad?"), "ask line not shown")
        assertDialogueBar("teach", "sorting")
        assertHittable("teach.ripe", "sorting")
        assertHittable("teach.notYet", "sorting")

        let ripe = button("teach.ripe")
        let notYet = button("teach.notYet")
        for i in 0..<6 {
            let basket = i.isMultiple(of: 2) ? ripe : notYet
            XCTAssertTrue(waitFor(basket, "enabled == true"), "basket disabled while sorting")
            basket.tap()
        }
        XCTAssertTrue(waitFor(button("teach.train"), "enabled == true"), "teach.train not enabled after 6 tomatoes")
        assertDialogueBar("teach", "6 tomatoes sorted")
        assertHittable("teach.train", "6 tomatoes sorted")
        assertHittable("teach.undo", "6 tomatoes sorted")

        for i in 6..<12 {
            let basket = i.isMultiple(of: 2) ? ripe : notYet
            XCTAssertTrue(waitFor(basket, "enabled == true"), "basket disabled while sorting")
            basket.tap()
        }
        XCTAssertTrue(waitFor(element("teach.progress"), "label == %@", "12 of 12 tomatoes sorted"))
        assertDialogueBar("teach", "12 tomatoes sorted")
        assertHittable("teach.train", "12 tomatoes sorted")
    }

    // MARK: Train (AC2, AC5–7)

    @MainActor
    func testTrainDialogueBar() throws {
        launch("train", screen: "train.screen")
        assertDialogueBar("train", "start")
        assertHittable("train.train", "start")

        button("train.train").tap()
        XCTAssertTrue(waitFor(element("train.steps"), "label == %@", "Steps: 300", timeout: 15), "round did not finish")
        let test = button("train.test")
        XCTAssertTrue(waitFor(test, "enabled == true"), "train.test not enabled after a round")
        assertDialogueBar("train", "after a round")
        assertHittable("train.train", "after a round")
        assertHittable("train.test", "after a round")
    }

    // MARK: Test (AC3, AC5–7)

    @MainActor
    func testTestSceneDialogueBar() throws {
        launch("test", screen: "test.screen")
        assertDialogueBar("test", "before reveal")
        assertHittable("test.reveal", "before reveal")

        button("test.reveal").tap()
        XCTAssertTrue(waitFor(element("test.score"), "exists == true"), "test.score not shown after reveal")
        assertDialogueBar("test", "after reveal")
        assertHittable("test.next", "after reveal")
        assertHittable("test.badData", "after reveal")

        button("test.badData").tap()
        XCTAssertTrue(waitFor(element("test.badScore"), "exists == true"), "bad-data demo not shown")
        assertDialogueBar("test", "bad-data demo")
        assertHittable("test.next", "bad-data demo")
    }

    // MARK: Wrap-up (AC4, AC5–7)

    @MainActor
    func testWrapUpDialogueBar() throws {
        launch("wrapUp", screen: "wrap.screen")
        XCTAssertTrue(waitFor(element("wrap.dialogue"), "label BEGINSWITH %@", "You trained a real neural network!"),
                      "wrap line 1 not shown")
        assertDialogueBar("wrap", "line 1")

        let next = button("wrap.next")
        for i in 0..<3 {
            assertHittable("wrap.next", "line \(i + 1)")
            next.tap()
        }
        XCTAssertTrue(waitFor(element("wrap.dialogue"), "label BEGINSWITH %@", "Your turn! I read a few sentences."),
                      "word line not shown")
        for word in ["big", "shiny", "sour"] {
            assertHittable("wrap.word.\(word)", "word line")
        }
        assertDialogueBar("wrap", "word line")

        button("wrap.word.big").tap()
        XCTAssertTrue(waitFor(element("wrap.dialogue"), "label BEGINSWITH %@", "\"big\" came next"),
                      "line after the word tap not shown")
        assertDialogueBar("wrap", "after the word tap")
        assertHittable("wrap.next", "after the word tap")

        next.tap()
        assertHittable("wrap.playAgain", "last line")
        assertDialogueBar("wrap", "last line")
    }
}
