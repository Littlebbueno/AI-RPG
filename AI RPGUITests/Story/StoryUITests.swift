//
//  StoryUITests.swift
//  AI RPGUITests
//
//  Spec 012 · Gohan and the opening story. Acceptance criteria 5–12.
//  Written blind from docs/specs/012-gohan-opening-story.md.
//

import XCTest

final class StoryUITests: XCTestCase {

    private var app: XCUIApplication!

    private let lines = [
        "So many tomatoes this year… and my old back is so slow.",
        "Sorting good tomatoes from bad ones takes me all day.",
        "I have an idea! A little robot could sort them for me.",
        "A few screws, a tiny brain… and there!",
        "Beep! Hello? My brain is brand new. I know nothing yet.",
        "Good morning, Wally! Let's pick good tomatoes to teach you.",
        "Will you help me choose? Wally learns from examples.",
    ]
    private let scenes = ["sunset", "sunset", "night", "night", "morning", "morning", "morning"]
    private let sceneLabels = [
        "sunset": "Sunset in the tomato field",
        "night": "Night: Gohan builds a robot",
        "morning": "Morning in the tomato field",
    ]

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

    /// Label, or the static text value when the label is empty.
    @MainActor
    private func text(_ e: XCUIElement) -> String {
        e.label.isEmpty ? ((e.value as? String) ?? "") : e.label
    }

    @MainActor
    private func waitFor(_ element: XCUIElement, _ format: String, _ args: Any..., timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: format, argumentArray: args), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func launchAtStory() {
        app.launchArguments = ["-startStage", "story"]
        app.launch()
        XCTAssertTrue(element("story.screen").waitForExistence(timeout: 10), "story.screen not shown")
    }

    /// Checks one story line: text, speaker tab, portrait label, scene value.
    @MainActor
    private func assertLine(_ i: Int, file: StaticString = #filePath, line: UInt = #line) {
        let dialogue = element("story.dialogue")
        XCTAssertTrue(waitFor(dialogue, "label == %@", lines[i], timeout: 5),
                      "line \(i + 1): got \(dialogue.label)", file: file, line: line)
        let isWally = i == 4
        XCTAssertEqual(text(element("story.speaker")), isWally ? "WALLY" : "GOHAN", "line \(i + 1) speaker", file: file, line: line)
        XCTAssertEqual(element("story.portrait").label, isWally ? "Wally, a tiny robot" : "Gohan, an old farmer",
                       "line \(i + 1) portrait", file: file, line: line)
        let scene = element("story.scene")
        XCTAssertEqual(scene.value as? String, scenes[i], "line \(i + 1) scene value", file: file, line: line)
        XCTAssertEqual(scene.label, sceneLabels[scenes[i]], "line \(i + 1) scene label", file: file, line: line)
    }

    // MARK: AC5

    @MainActor
    func testStartStageStoryShowsLineOne() {
        launchAtStory()
        assertLine(0)
        XCTAssertTrue(button("story.next").waitForExistence(timeout: 5), "story.next is not a button")
        XCTAssertEqual(button("story.next").label, "Next")
        XCTAssertTrue(button("story.skip").waitForExistence(timeout: 5), "story.skip is not a button")
        XCTAssertEqual(button("story.skip").label, "Skip story")
    }

    // MARK: AC6, AC7

    @MainActor
    func testNextWalksThroughAllSevenLinesThenTeach() {
        launchAtStory()
        assertLine(0)
        let next = button("story.next")
        for i in 1..<7 {
            XCTAssertTrue(next.waitForExistence(timeout: 5), "story.next missing before line \(i + 1)")
            next.tap()
            assertLine(i)
        }
        next.tap()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 5), "teach.screen not shown after the last line")
        XCTAssertTrue(waitFor(element("story.screen"), "exists == false"), "story.screen still shown")
    }

    // MARK: AC8

    @MainActor
    func testSkipOnAnyLineGoesToTeach() {
        for tapsBefore in [0, 3, 6] {
            app.terminate()
            launchAtStory()
            for _ in 0..<tapsBefore {
                button("story.next").tap()
            }
            assertLine(tapsBefore)
            let skip = button("story.skip")
            XCTAssertTrue(skip.waitForExistence(timeout: 5), "story.skip missing on line \(tapsBefore + 1)")
            skip.tap()
            XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 5), "teach.screen not shown after skipping on line \(tapsBefore + 1)")
            XCTAssertTrue(waitFor(element("story.screen"), "exists == false"), "story.screen still shown")
        }
    }

    // MARK: AC9

    @MainActor
    func testStartFromTitleShowsStory() {
        app.launchArguments = ["-startStage", "title"]
        app.launch()
        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()
        XCTAssertTrue(element("story.screen").waitForExistence(timeout: 5), "story.screen not shown after Start")
        assertLine(0)
    }

    @MainActor
    func testSkipIntrosGoesStraightToTeach() {
        app.launchArguments = ["-skipIntros"]
        app.launch()
        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 5), "teach.screen not shown with -skipIntros")
        XCTAssertFalse(element("story.screen").exists, "story shown despite -skipIntros")
    }

    @MainActor
    func testStartStageTeachStillWorks() {
        app.launchArguments = ["-startStage", "teach"]
        app.launch()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 10), "teach.screen not shown")
        XCTAssertFalse(element("story.screen").exists)
    }

    // MARK: AC10

    @MainActor
    func testStoryDoesNotReplayAfterPlayAgain() {
        launchAtStory()
        button("story.skip").tap()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 5))

        // Teach: intro lines, then 6 tomatoes
        let teachNext = button("teach.dialogueNext")
        for _ in 0..<3 {
            XCTAssertTrue(teachNext.waitForExistence(timeout: 5), "teach.dialogueNext missing")
            teachNext.tap()
        }
        let good = button("teach.ripe")
        for _ in 0..<6 {
            XCTAssertTrue(waitFor(good, "enabled == true"), "teach.ripe disabled")
            good.tap()
        }
        let toTrain = button("teach.train")
        XCTAssertTrue(waitFor(toTrain, "enabled == true"), "teach.train not enabled")
        toTrain.tap()

        // Train: help intro, one round, then Test
        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 5))
        let trainNext = button("train.dialogueNext")
        for _ in 0..<12 where trainNext.waitForExistence(timeout: 3) {
            let current = element("train.dialogue").label
            trainNext.tap()
            _ = waitFor(element("train.dialogue"), "label != %@", current, timeout: 3)
        }
        let train = button("train.train")
        XCTAssertTrue(waitFor(train, "enabled == true"), "train.train not enabled")
        train.tap()
        XCTAssertTrue(waitFor(element("train.steps"), "label == %@", "Steps: 300", timeout: 20), "round did not finish")
        let toTest = button("train.test")
        XCTAssertTrue(waitFor(toTest, "enabled == true"))
        toTest.tap()

        // Test and Wrap-up
        let reveal = button("test.reveal")
        XCTAssertTrue(reveal.waitForExistence(timeout: 5))
        reveal.tap()
        let testNext = button("test.next")
        XCTAssertTrue(testNext.waitForExistence(timeout: 5))
        testNext.tap()
        XCTAssertTrue(element("wrap.screen").waitForExistence(timeout: 5))
        let wrapNext = button("wrap.next")
        for _ in 0..<3 {
            XCTAssertTrue(waitFor(wrapNext, "hittable == true"), "wrap.next missing")
            wrapNext.tap()
        }
        let word = button("wrap.word.big")
        XCTAssertTrue(word.waitForExistence(timeout: 5))
        word.tap()
        XCTAssertTrue(waitFor(wrapNext, "hittable == true"))
        wrapNext.tap()
        let again = button("wrap.playAgain")
        XCTAssertTrue(again.waitForExistence(timeout: 5))
        again.tap()

        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 5), "title not shown after Play again")
        start.tap()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 5), "teach.screen not shown after Play again")
        XCTAssertFalse(element("story.screen").exists, "story replayed after Play again")
    }

    // MARK: AC11

    @MainActor
    func testTitleShowsGohanNextToWally() {
        app.launch()
        XCTAssertTrue(element("title.screen").waitForExistence(timeout: 10))
        let gohan = element("title.gohan")
        XCTAssertTrue(gohan.waitForExistence(timeout: 5), "title.gohan missing")
        XCTAssertEqual(gohan.label, "Gohan, an old farmer")
        XCTAssertFalse(gohan.frame.isEmpty)
        let wally = element("title.wally")
        XCTAssertTrue(wally.waitForExistence(timeout: 5))
        XCTAssertEqual(wally.label, "Wally, a tiny robot")
        XCTAssertLessThan(gohan.frame.midX, wally.frame.midX, "Gohan should stand on the left of Wally")
        XCTAssertEqual(element("title.name").label, "Wally Learns")
        XCTAssertEqual(element("title.subtitle").label, "Teach a tiny robot brain")
        XCTAssertEqual(button("title.start").label, "Start")
    }

    // MARK: AC12

    @MainActor
    func testLayout() {
        launchAtStory()
        assertLine(0)
        let window = app.windows.firstMatch.frame
        let dialogue = element("story.dialogue").frame
        let portrait = element("story.portrait").frame
        let next = button("story.next").frame
        let skip = button("story.skip").frame
        XCTAssertGreaterThan(dialogue.midY, window.midY, "story.dialogue not in the lower half")
        XCTAssertGreaterThan(portrait.midY, window.midY, "story.portrait not in the lower half")
        XCTAssertGreaterThanOrEqual(next.width + 0.5, 44, "story.next narrower than 44 pt")
        XCTAssertGreaterThanOrEqual(next.height + 0.5, 44, "story.next shorter than 44 pt")
        XCTAssertGreaterThanOrEqual(skip.width + 0.5, 44, "story.skip narrower than 44 pt")
        XCTAssertGreaterThanOrEqual(skip.height + 0.5, 44, "story.skip shorter than 44 pt")
        XCTAssertFalse(next.intersects(dialogue), "story.next overlaps the bubble text")
        XCTAssertFalse(skip.intersects(dialogue), "story.skip overlaps the bubble text")
        XCTAssertTrue(window.contains(skip), "story.skip not fully inside the window")
        XCTAssertLessThan(skip.midY, window.midY, "story.skip should sit at the top")
        XCTAssertGreaterThan(skip.midX, window.midX, "story.skip should sit at the right")
    }
}
