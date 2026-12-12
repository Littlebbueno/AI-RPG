//
//  DialogueSpeakersUITests.swift
//  AI RPGUITests
//
//  Spec 013 · Gohan and Wally share the dialogue. Acceptance criteria 2–9.
//  Written blind from docs/specs/013-gohan-wally-dialogue.md.
//

import XCTest

final class DialogueSpeakersUITests: XCTestCase {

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
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: format, argumentArray: args), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func launch(_ stage: String, skipIntros: Bool, screen: String) {
        app.launchArguments = ["-startStage", stage] + (skipIntros ? ["-skipIntros"] : [])
        app.launch()
        XCTAssertTrue(element(screen).waitForExistence(timeout: 10), "\(screen) not shown")
    }

    private func text(_ e: XCUIElement) -> String {
        e.label.isEmpty ? ((e.value as? String) ?? "") : e.label
    }

    /// AC8: the tab and the portrait id agree, the other id is absent.
    @MainActor
    private func assertSpeaker(_ scene: String, _ who: String, _ state: String,
                               file: StaticString = #filePath, line: UInt = #line) {
        let tab = element("\(scene).speaker")
        XCTAssertTrue(waitFor(tab, "label == %@ OR value == %@", who, who),
                      "\(scene).speaker is '\(text(tab))', expected \(who) (\(state))", file: file, line: line)
        let isGohan = who == "GOHAN"
        let present = element("\(scene).\(isGohan ? "gohan" : "wally")")
        let absent = element("\(scene).\(isGohan ? "wally" : "gohan")")
        XCTAssertTrue(present.waitForExistence(timeout: 3), "\(scene).\(isGohan ? "gohan" : "wally") missing (\(state))", file: file, line: line)
        XCTAssertEqual(present.label, isGohan ? "Gohan, an old farmer" : "Wally, a tiny robot", file: file, line: line)
        XCTAssertTrue(waitFor(absent, "exists == false"), "\(scene).\(isGohan ? "wally" : "gohan") should be absent (\(state))",
                      file: file, line: line)
    }

    @MainActor
    private func assertLine(_ scene: String, beginsWith prefix: String, speaker: String,
                            file: StaticString = #filePath, line: UInt = #line) {
        let d = element("\(scene).dialogue")
        XCTAssertTrue(waitFor(d, "label BEGINSWITH %@", prefix, timeout: 8), "\(scene).dialogue: got '\(d.label)', expected '\(prefix)…'",
                      file: file, line: line)
        assertSpeaker(scene, speaker, prefix, file: file, line: line)
    }

    // MARK: AC2, AC3: Teach

    @MainActor
    func testTeachIntroSpeakers() {
        launch("teach", skipIntros: false, screen: "teach.screen")
        assertLine("teach", beginsWith: "Beep! I'm ready to learn.", speaker: "WALLY")
        let next = button("teach.dialogueNext")
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        assertLine("teach", beginsWith: "Look at each tomato", speaker: "GOHAN")
        next.tap()
        assertLine("teach", beginsWith: "Good tomatoes are red, big and have no holes.", speaker: "GOHAN")
    }

    @MainActor
    func testTeachAskAndReadySpeakers() {
        launch("teach", skipIntros: true, screen: "teach.screen")
        // -skipIntros does not hide the Teach intro: walk it first if it is shown.
        let next = button("teach.dialogueNext")
        while next.waitForExistence(timeout: 2) { next.tap() }
        assertLine("teach", beginsWith: "Good or bad?", speaker: "GOHAN")
        let good = button("teach.ripe")
        for _ in 0..<6 {
            XCTAssertTrue(waitFor(good, "enabled == true"), "teach.ripe disabled")
            good.tap()
        }
        assertLine("teach", beginsWith: "I think I've got enough examples.", speaker: "WALLY")
    }

    // MARK: AC4: Train

    @MainActor
    func testTrainSpeakers() {
        launch("train", skipIntros: true, screen: "train.screen")
        assertLine("train", beginsWith: "Press Train and watch Wally's brain learn!", speaker: "GOHAN")
        let train = button("train.train")
        XCTAssertTrue(waitFor(train, "enabled == true"))
        train.tap()
        assertLine("train", beginsWith: "Thinking…", speaker: "WALLY")
        assertLine("train", beginsWith: "I agree with all your examples now!", speaker: "WALLY")
    }

    // MARK: AC5: Train tour and oops help

    @MainActor
    func testTrainHelpLinesAreWally() {
        launch("train", skipIntros: false, screen: "train.screen")
        let next = button("train.dialogueNext")
        XCTAssertTrue(next.waitForExistence(timeout: 5), "train.dialogueNext missing")
        var seen = 0
        for _ in 0..<12 where next.exists {
            let current = element("train.dialogue").label
            assertSpeaker("train", "WALLY", "help line \(seen + 1): \(current)")
            seen += 1
            next.tap()
            _ = waitFor(element("train.dialogue"), "label != %@", current, timeout: 3)
        }
        XCTAssertGreaterThanOrEqual(seen, 8, "expected the 6 brain lines and the oops lines")
    }

    // MARK: AC6: Test

    @MainActor
    func testTestSpeakers() {
        launch("test", skipIntros: true, screen: "test.screen")
        assertLine("test", beginsWith: "New tomatoes I've never seen!", speaker: "WALLY")
        let reveal = button("test.reveal")
        XCTAssertTrue(reveal.waitForExistence(timeout: 5))
        reveal.tap()
        // Perfect ("6 of 6!") or partial ("I got N of 6."): both are Wally.
        let d = element("test.dialogue")
        XCTAssertTrue(waitFor(d, "label BEGINSWITH '6 of 6!' OR label BEGINSWITH 'I got '", timeout: 8), "score line: got '\(d.label)'")
        assertSpeaker("test", "WALLY", "score line")
        let bad = button("test.badData")
        XCTAssertTrue(bad.waitForExistence(timeout: 5))
        bad.tap()
        assertLine("test", beginsWith: "This Wally never saw a tomato with holes.", speaker: "GOHAN")
    }

    // MARK: AC7: Wrap-up

    @MainActor
    func testWrapUpSpeakers() {
        launch("wrapUp", skipIntros: true, screen: "wrap.screen")
        let next = button("wrap.next")
        assertLine("wrap", beginsWith: "You trained a real neural network!", speaker: "GOHAN")
        XCTAssertTrue(waitFor(next, "hittable == true"))
        next.tap()
        assertLine("wrap", beginsWith: "Good, varied examples matter.", speaker: "GOHAN")
        next.tap()
        assertLine("wrap", beginsWith: "Chatbots use the same idea", speaker: "GOHAN")
        next.tap()
        assertLine("wrap", beginsWith: "Your turn! I read a few sentences.", speaker: "WALLY")
        let word = button("wrap.word.big")
        XCTAssertTrue(word.waitForExistence(timeout: 5))
        word.tap()
        assertLine("wrap", beginsWith: "\"big\" came next most often", speaker: "WALLY")
        XCTAssertTrue(waitFor(next, "hittable == true"))
        next.tap()
        assertLine("wrap", beginsWith: "The end. Thanks for teaching me!", speaker: "WALLY")
    }

    // MARK: AC9

    @MainActor
    func testTabDoesNotHideTextAndTargetsAreBigEnough() {
        launch("teach", skipIntros: false, screen: "teach.screen")
        let tab = element("teach.speaker")
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        let dialogue = element("teach.dialogue")
        XCTAssertFalse(tab.frame.intersects(dialogue.frame.insetBy(dx: 1, dy: 1)), "name tab overlaps the bubble text")
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThanOrEqual(dialogue.frame.minY + 0.5, window.midY, "bubble not in the lower half")
        let next = button("teach.dialogueNext").frame
        XCTAssertGreaterThanOrEqual(next.width + 0.5, 44)
        XCTAssertGreaterThanOrEqual(next.height + 0.5, 44)
        XCTAssertFalse(next.intersects(dialogue.frame.insetBy(dx: 1, dy: 1)), "Next arrow overlaps the bubble text")
    }
}
