//
//  TeachSceneUITests.swift
//  AI RPGUITests
//
//  Spec 003 · Teach scene. Acceptance criteria 12–19.
//  Written blind from docs/specs/003-teach-scene.md.
//

import XCTest

final class TeachSceneUITests: XCTestCase {

    private var app: XCUIApplication!

    private let intro = [
        "Beep! I'm ready to learn. Which tomatoes are good?",
        "Look at each tomato: how red it is, how big it is, and whether it has holes.",
        "Good tomatoes are red, big and have no holes. Drop each tomato in a basket!",
    ]
    private let askLine = "Good or bad?"
    private let enoughLine = "I think I've got enough examples. Let's train!"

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
    private func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    @MainActor
    private func waitForLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval = 5) -> Bool {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        return XCTWaiter().wait(for: [match], timeout: timeout) == .completed
    }

    @MainActor
    private func waitForEnabled(_ element: XCUIElement, _ enabled: Bool, timeout: TimeInterval = 5) -> Bool {
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == %@", NSNumber(value: enabled)),
                                              object: element)
        return XCTWaiter().wait(for: [match], timeout: timeout) == .completed
    }

    @MainActor
    private func launchAtTeach() {
        app.launchArguments = ["-startStage", "teach"]
        app.launch()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 10), "teach.screen not shown")
    }

    @MainActor
    private func finishIntro(file: StaticString = #filePath, line: UInt = #line) {
        let next = button("teach.dialogueNext")
        for _ in 0..<3 {
            XCTAssertTrue(next.waitForExistence(timeout: 5), "teach.dialogueNext missing", file: file, line: line)
            next.tap()
        }
        XCTAssertTrue(waitForDisappearance(next), "teach.dialogueNext still shown after the intro", file: file, line: line)
        XCTAssertTrue(waitForLabel(element("teach.dialogue"), askLine), file: file, line: line)
    }

    @MainActor
    private func sort(_ count: Int, ripe: Bool = true, file: StaticString = #filePath, line: UInt = #line) {
        let basket = button(ripe ? "teach.ripe" : "teach.notYet")
        for _ in 0..<count {
            XCTAssertTrue(waitForEnabled(basket, true), "basket disabled while sorting", file: file, line: line)
            basket.tap()
        }
    }

    @MainActor
    private func progress(_ n: Int) -> String { "\(n) of 12 tomatoes sorted" }

    // MARK: AC12

    @MainActor
    func testLaunchArgumentTeachShowsTeachScreen() throws {
        launchAtTeach()
        XCTAssertFalse(element("title.screen").exists, "title shown despite -startStage teach")
        let wally = element("teach.wally")
        XCTAssertTrue(wally.waitForExistence(timeout: 5))
        XCTAssertEqual(wally.label, "Wally, a tiny robot")
    }

    @MainActor
    func testLaunchArgumentTrainShowsTrainStage() throws {
        app.launchArguments = ["-startStage", "train"]
        app.launch()
        let placeholder = element("placeholder.train")
        let realScene = element("train.screen")
        XCTAssertTrue(placeholder.waitForExistence(timeout: 10) || realScene.exists, "train stage not shown")
        XCTAssertFalse(element("title.screen").exists)
        XCTAssertFalse(element("teach.screen").exists)
    }

    @MainActor
    func testNoLaunchArgumentStartsAtTitle() throws {
        app.launch()
        XCTAssertTrue(element("title.screen").waitForExistence(timeout: 10))
    }

    // MARK: AC13

    @MainActor
    func testStartFromTitleShowsTeachWithIntroLine1() throws {
        // Spec 012/013: -skipIntros would also skip the Teach intro, so reach Teach through the story's Skip.
        app.launch()
        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()
        let skip = button("story.skip")
        XCTAssertTrue(skip.waitForExistence(timeout: 5), "story.skip missing")
        skip.tap()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 5), "teach.screen not shown after Start")
        XCTAssertTrue(waitForLabel(element("teach.dialogue"), intro[0]), "dialogue is not intro line 1")
    }

    // MARK: AC14

    @MainActor
    func testIntroDialogueAndDisabledBaskets() throws {
        launchAtTeach()
        let dialogue = element("teach.dialogue")
        let next = button("teach.dialogueNext")
        let ripe = button("teach.ripe")
        let notYet = button("teach.notYet")

        XCTAssertTrue(waitForLabel(dialogue, intro[0]))
        XCTAssertTrue(ripe.waitForExistence(timeout: 5))
        XCTAssertTrue(notYet.waitForExistence(timeout: 5))
        XCTAssertEqual(ripe.label, "Good")
        XCTAssertEqual(notYet.label, "Bad")
        XCTAssertTrue(next.exists)
        XCTAssertEqual(next.label, "Next")

        for lineIndex in 1...2 {
            XCTAssertFalse(ripe.isEnabled, "Good enabled during intro")
            XCTAssertFalse(notYet.isEnabled, "Bad enabled during intro")
            next.tap()
            XCTAssertTrue(waitForLabel(dialogue, intro[lineIndex]), "intro line \(lineIndex + 1) not shown")
        }
        XCTAssertFalse(ripe.isEnabled)
        XCTAssertFalse(notYet.isEnabled)
        next.tap()

        XCTAssertTrue(waitForDisappearance(next), "teach.dialogueNext still shown after intro")
        XCTAssertTrue(waitForLabel(dialogue, askLine))
        XCTAssertTrue(waitForEnabled(ripe, true))
        XCTAssertTrue(waitForEnabled(notYet, true))
    }

    @MainActor
    func testTappingBubbleAlsoAdvancesIntro() throws {
        launchAtTeach()
        let dialogue = element("teach.dialogue")
        XCTAssertTrue(waitForLabel(dialogue, intro[0]))
        dialogue.tap()
        XCTAssertTrue(waitForLabel(dialogue, intro[1]), "tapping the bubble did not advance the intro")
    }

    // MARK: AC15

    @MainActor
    func testSortingUpdatesProgressAndTomato() throws {
        launchAtTeach()
        finishIntro()
        let progressText = element("teach.progress")
        let tomato = element("teach.tomato")
        XCTAssertTrue(progressText.waitForExistence(timeout: 5))
        XCTAssertEqual(progressText.label, progress(0))
        XCTAssertTrue(tomato.waitForExistence(timeout: 5))

        let pattern = NSPredicate(format: "SELF MATCHES %@",
                                  "^Tomato: (green|orange|red), (small|medium|big), (no|some|many) holes$")
        var seenLabels: [String] = [tomato.label]
        XCTAssertTrue(pattern.evaluate(with: tomato.label), "unexpected tomato label: \(tomato.label)")

        for n in 1...11 {
            let basket = button(n.isMultiple(of: 2) ? "teach.notYet" : "teach.ripe")
            XCTAssertTrue(waitForEnabled(basket, true))
            basket.tap()
            XCTAssertTrue(waitForLabel(progressText, progress(n)), "progress not \(progress(n))")
            XCTAssertTrue(tomato.waitForExistence(timeout: 3))
            XCTAssertTrue(pattern.evaluate(with: tomato.label), "unexpected tomato label: \(tomato.label)")
            seenLabels.append(tomato.label)
        }
        XCTAssertGreaterThan(Set(seenLabels).count, 1, "the tomato description never changed")
    }

    // MARK: AC16

    @MainActor
    func testTrainUnlocksAfterSixTomatoes() throws {
        launchAtTeach()
        let train = button("teach.train")
        XCTAssertTrue(train.waitForExistence(timeout: 5))
        XCTAssertEqual(train.label, "Train Wally")
        XCTAssertFalse(train.isEnabled, "Train enabled during intro")

        finishIntro()
        let dialogue = element("teach.dialogue")
        for n in 1...5 {
            sort(1, ripe: n.isMultiple(of: 2))
            XCTAssertTrue(waitForLabel(element("teach.progress"), progress(n)))
            XCTAssertFalse(train.isEnabled, "Train enabled after only \(n) tomatoes")
            XCTAssertEqual(dialogue.label, askLine)
        }
        sort(1)
        XCTAssertTrue(waitForLabel(element("teach.progress"), progress(6)))
        XCTAssertTrue(waitForEnabled(train, true), "Train not enabled after 6 tomatoes")
        XCTAssertTrue(waitForLabel(dialogue, enoughLine))
    }

    // MARK: AC17

    @MainActor
    func testUndo() throws {
        launchAtTeach()
        finishIntro()
        let undo = button("teach.undo")
        let progressText = element("teach.progress")
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        XCTAssertEqual(undo.label, "Undo")
        XCTAssertFalse(undo.isEnabled, "Undo enabled with nothing sorted")

        let firstTomato = element("teach.tomato").label
        sort(3)
        XCTAssertTrue(waitForLabel(progressText, progress(3)))
        XCTAssertTrue(waitForEnabled(undo, true))
        undo.tap()
        XCTAssertTrue(waitForLabel(progressText, progress(2)), "Undo did not decrement progress")
        undo.tap()
        undo.tap()
        XCTAssertTrue(waitForLabel(progressText, progress(0)))
        XCTAssertTrue(waitForEnabled(undo, false), "Undo still enabled at 0 sorted")
        XCTAssertEqual(element("teach.tomato").label, firstTomato, "first tomato not current again after undoing all")
    }

    @MainActor
    func testUndoRelocksTrain() throws {
        launchAtTeach()
        finishIntro()
        sort(6)
        let train = button("teach.train")
        XCTAssertTrue(waitForEnabled(train, true))
        button("teach.undo").tap()
        XCTAssertTrue(waitForLabel(element("teach.progress"), progress(5)))
        XCTAssertTrue(waitForEnabled(train, false), "Train still enabled after undo to 5")
        XCTAssertTrue(waitForLabel(element("teach.dialogue"), askLine))
    }

    // MARK: AC18

    @MainActor
    func testAfterTwelveTomatoGoneAndBasketsDisabled() throws {
        launchAtTeach()
        finishIntro()
        let ripe = button("teach.ripe")
        let notYet = button("teach.notYet")
        for n in 1...12 {
            let basket = n.isMultiple(of: 3) ? notYet : ripe
            XCTAssertTrue(waitForEnabled(basket, true))
            basket.tap()
        }
        XCTAssertTrue(waitForLabel(element("teach.progress"), progress(12)))
        XCTAssertTrue(waitForDisappearance(element("teach.tomato")), "teach.tomato still shown after 12")
        XCTAssertTrue(waitForEnabled(ripe, false), "Good still enabled after 12")
        XCTAssertTrue(waitForEnabled(notYet, false), "Bad still enabled after 12")
        XCTAssertTrue(button("teach.train").isEnabled)
    }

    // MARK: AC19

    @MainActor
    func testTrainMovesToTrainStage() throws {
        launchAtTeach()
        finishIntro()
        sort(6)
        let train = button("teach.train")
        XCTAssertTrue(waitForEnabled(train, true))
        train.tap()
        XCTAssertTrue(waitForDisappearance(element("teach.screen")), "teach.screen still shown after Train")
        let placeholder = element("placeholder.train")
        let realScene = element("train.screen")
        XCTAssertTrue(placeholder.waitForExistence(timeout: 5) || realScene.exists, "train stage not shown")
    }
}
