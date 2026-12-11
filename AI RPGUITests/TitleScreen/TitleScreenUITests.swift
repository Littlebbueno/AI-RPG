//
//  TitleScreenUITests.swift
//  AI RPGUITests
//
//  Spec 002 · Visual foundation + title screen. Acceptance criteria 8–12.
//  Written blind from docs/specs/002-visual-foundation-title.md.
//

import XCTest

final class TitleScreenUITests: XCTestCase {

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
    private func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    @MainActor
    private func assertFullyOnScreen(_ element: XCUIElement, _ name: String,
                                     file: StaticString = #filePath, line: UInt = #line) {
        let screen = app.windows.firstMatch.frame
        let frame = element.frame
        XCTAssertFalse(frame.isEmpty, "\(name) has an empty frame", file: file, line: line)
        XCTAssertTrue(screen.contains(frame),
                      "\(name) frame \(frame) is not fully inside the window \(screen)", file: file, line: line)
    }

    // MARK: AC8, AC9

    @MainActor
    func testLaunchShowsTitleScreen() throws {
        app.launch()
        XCTAssertTrue(element("title.screen").waitForExistence(timeout: 10), "title.screen missing on launch")

        let name = element("title.name")
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertEqual(name.label, "Wally Learns")
        XCTAssertTrue(name.isHittable || !name.frame.isEmpty, "title.name not visible")

        let subtitle = element("title.subtitle")
        XCTAssertTrue(subtitle.waitForExistence(timeout: 5))
        XCTAssertEqual(subtitle.label, "Teach a tiny robot brain")

        let wally = element("title.wally")
        XCTAssertTrue(wally.waitForExistence(timeout: 5))
        XCTAssertFalse(wally.frame.isEmpty, "title.wally has no size")

        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 5), "title.start is not a button")
        XCTAssertTrue(start.isHittable, "title.start is not tappable")
        XCTAssertTrue(start.isEnabled)
    }

    @MainActor
    func testAccessibilityLabels() throws {
        app.launch()
        let wally = element("title.wally")
        XCTAssertTrue(wally.waitForExistence(timeout: 10))
        XCTAssertEqual(wally.label, "Wally, a tiny robot")

        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertEqual(start.label, "Start")
    }

    // MARK: AC10

    @MainActor
    func testStartLeavesTitleAndShowsTeachStage() throws {
        app.launchArguments = ["-skipIntros"] // spec 012: without it Start shows the story first
        app.launch()
        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()

        XCTAssertTrue(waitForDisappearance(element("title.screen")), "title.screen still shown after Start")
        // Until spec 003 lands the teach stage is a placeholder; afterwards it is the real scene.
        let placeholder = element("placeholder.teach")
        let realScene = element("teach.screen")
        let deadline = Date().addingTimeInterval(5)
        while !placeholder.exists && !realScene.exists && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        XCTAssertTrue(placeholder.exists || realScene.exists, "teach stage not shown after Start")
    }

    // MARK: AC11

    @MainActor
    func testPlaceholderNextGoesToNextStage() throws {
        app.launchArguments = ["-skipIntros"]
        app.launch()
        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()

        let order = ["teach", "train", "test", "wrapUp"]
        var firstIndex = 0
        if !element("placeholder.teach").waitForExistence(timeout: 3) {
            // The teach scene is real (spec 003): jump to the train stage with spec 003's launch argument.
            app.terminate()
            app.launchArguments = ["-startStage", "train"]
            app.launch()
            firstIndex = 1
        }

        // Walk forward through whatever stages are still placeholders.
        var checkedTransitions = 0
        for index in firstIndex..<(order.count - 1) {
            let stage = order[index]
            let placeholder = element("placeholder.\(stage)")
            guard placeholder.waitForExistence(timeout: 5) else { break }
            let next = button("placeholder.next")
            XCTAssertTrue(next.waitForExistence(timeout: 3), "placeholder.next missing on \(stage)")
            XCTAssertEqual(next.label, "Next")
            next.tap()
            let nextStage = order[index + 1]
            XCTAssertTrue(element("placeholder.\(nextStage)").waitForExistence(timeout: 5)
                          || element("\(nextStage).screen").waitForExistence(timeout: 1),
                          "after Next on \(stage), \(nextStage) is not shown")
            XCTAssertTrue(waitForDisappearance(placeholder), "placeholder.\(stage) still shown after Next")
            checkedTransitions += 1
        }
        if checkedTransitions == 0 {
            throw XCTSkip("no placeholder stages left; transitions covered by later specs")
        }
    }

    // MARK: AC12

    @MainActor
    func testTitleFitsOnScreenInPortrait() throws {
        app.launch()
        XCTAssertTrue(element("title.screen").waitForExistence(timeout: 10))
        for id in ["title.name", "title.subtitle", "title.wally", "title.start"] {
            let e = element(id)
            XCTAssertTrue(e.waitForExistence(timeout: 5), "\(id) missing")
            assertFullyOnScreen(e, id)
        }
    }

    @MainActor
    func testTitleFitsWithLargerDynamicType() throws {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityM"]
        app.launch()
        XCTAssertTrue(element("title.screen").waitForExistence(timeout: 10))
        let subtitle = element("title.subtitle")
        XCTAssertTrue(subtitle.waitForExistence(timeout: 5))
        XCTAssertEqual(subtitle.label, "Teach a tiny robot brain")
        XCTAssertTrue(button("title.start").waitForExistence(timeout: 5))
        XCTAssertTrue(button("title.start").isHittable, "Start not reachable with larger text")
    }

    @MainActor
    func testSubtitleUsesDynamicType() throws {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryS"]
        app.launch()
        let small = element("title.subtitle")
        XCTAssertTrue(small.waitForExistence(timeout: 10))
        let smallHeight = small.frame.height
        app.terminate()

        app.launchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        let large = element("title.subtitle")
        XCTAssertTrue(large.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(large.frame.height, smallHeight,
                             "subtitle does not grow with Dynamic Type")
    }
}
