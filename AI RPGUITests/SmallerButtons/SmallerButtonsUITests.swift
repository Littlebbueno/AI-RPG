//
//  SmallerButtonsUITests.swift
//  AI RPGUITests
//
//  Spec 015 (round 5) · smaller button text. AC3–5.
//  Written blind from docs/specs/015-smaller-buttons.md.
//  AC6 is a visual review (Design). The UI target cannot read the theme tokens, so the
//  upper bound uses the spec's own ceiling: buttonHeight <= 64, plus 8 pt pressed offset.
//

import XCTest

final class SmallerButtonsUITests: XCTestCase {

    private var app: XCUIApplication!
    private let maxButtonHeight: CGFloat = 64 + 8

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    private func button(_ id: String) -> XCUIElement { app.buttons[id] }

    @MainActor
    private func launch(_ stage: String?) {
        app.launchArguments = stage.map { ["-startStage", $0, "-skipIntros"] } ?? []
        app.launch()
    }

    @MainActor
    private func waitEnabled(_ e: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let p = NSPredicate(format: "enabled == true")
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: p, object: e)], timeout: timeout) == .completed
    }

    /// Existence, hittable, at least 44 x 44; optional upper bound on the height.
    @MainActor
    private func check(_ e: XCUIElement, _ name: String, capped: Bool = true, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(e.waitForExistence(timeout: 10), "\(name) missing", file: file, line: line)
        XCTAssertTrue(e.isHittable, "\(name) not hittable", file: file, line: line)
        XCTAssertGreaterThanOrEqual(e.frame.height, 44, "\(name) height \(e.frame.height)", file: file, line: line)
        XCTAssertGreaterThanOrEqual(e.frame.width, 44, "\(name) width \(e.frame.width)", file: file, line: line)
        if capped {
            XCTAssertLessThanOrEqual(e.frame.height, maxButtonHeight, "\(name) height \(e.frame.height) above 64 + 8", file: file, line: line)
        }
    }

    // MARK: AC3

    @MainActor
    func testTitleButton() {
        launch(nil)
        check(button("title.start"), "title.start")
    }

    @MainActor
    func testTeachButtons() {
        launch("teach")
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "teach.screen").firstMatch.waitForExistence(timeout: 10))
        // Intro lines first: baskets are shown but disabled; they still must have the right size.
        let best = app.buttons.matching(NSPredicate(format: "identifier IN %@", ["teach.best", "teach.ripe"])).firstMatch
        let notBest = app.buttons.matching(NSPredicate(format: "identifier IN %@", ["teach.notBest", "teach.notYet"])).firstMatch
        check(best, "first basket", capped: false)
        check(notBest, "second basket", capped: false)
        check(button("teach.undo"), "teach.undo")
        check(button("teach.train"), "teach.train")
    }

    @MainActor
    func testTrainButtons() {
        launch("train")
        check(button("train.train"), "train.train")
        check(button("train.test"), "train.test")
    }

    @MainActor
    func testTestButtons() {
        launch("test")
        check(button("test.reveal"), "test.reveal")
        button("test.reveal").tap()
        check(button("test.next"), "test.next")
    }

    @MainActor
    func testWrapButtons() {
        launch("wrapUp")
        let next = button("wrap.next")
        check(next, "wrap.next")
        for _ in 0..<3 {
            XCTAssertTrue(next.waitForExistence(timeout: 5))
            next.tap()
        }
        let word = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'wrap.word.'")).firstMatch
        XCTAssertTrue(word.waitForExistence(timeout: 5), "word button missing")
        word.tap()
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        check(button("wrap.playAgain"), "wrap.playAgain")
    }

    // MARK: AC4

    @MainActor
    func testButtonsStillWork() {
        launch(nil)
        let start = button("title.start")
        check(start, "title.start")
        start.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "teach.screen").firstMatch.waitForExistence(timeout: 5),
                      "Start did not open Teach")
        XCTAssertEqual(start.exists, false, "title.start still on screen after Start")
    }

    // MARK: AC5

    @MainActor
    func testButtonsNotClippedAndControlsStayOnScreen() {
        launch("train")
        let screen = app.windows.firstMatch.frame
        for id in ["train.train", "train.test"] {
            let f = button(id).frame
            XCTAssertTrue(screen.insetBy(dx: -1, dy: -1).contains(f), "\(id) \(f) outside window \(screen)")
        }
        app.terminate()
        launch("test")
        let reveal = button("test.reveal").frame
        XCTAssertTrue(app.windows.firstMatch.frame.insetBy(dx: -1, dy: -1).contains(reveal), "test.reveal outside window")
    }
}
