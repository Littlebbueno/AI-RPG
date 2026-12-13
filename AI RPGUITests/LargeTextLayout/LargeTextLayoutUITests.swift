//
//  LargeTextLayoutUITests.swift
//  AI RPGUITests
//
//  Spec 016 (round 6) · Layout holds at the largest text size (AX5). AC3–10.
//  Written blind from docs/specs/016-large-text-layout.md.
//  The same tests run on the iPhone SE and on the iPad simulator (AC9).
//  AC11 is covered by the existing UI tests, AC12 is Design's visual review.
//

import XCTest

final class LargeTextLayoutUITests: XCTestCase {

    private var app: XCUIApplication!
    private let ax5 = "UICTContentSizeCategoryAccessibilityXXXL"
    private let ax3 = "UICTContentSizeCategoryAccessibilityL"

    override func setUpWithError() throws {
        continueAfterFailure = true
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    @MainActor
    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor
    private func button(_ id: String) -> XCUIElement { app.buttons[id] }

    @MainActor
    private func launch(_ stage: String, size: String?) {
        var args = ["-startStage", stage, "-skipIntros"]
        if let size { args += ["-UIPreferredContentSizeCategoryName", size] }
        app.launchArguments = args
        app.launch()
    }

    @MainActor
    private var screen: CGRect { app.windows.firstMatch.frame }

    @MainActor
    private func waitEnabled(_ e: XCUIElement, timeout: TimeInterval = 25) -> Bool {
        let p = NSPredicate(format: "enabled == true")
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: p, object: e)], timeout: timeout) == .completed
    }

    @MainActor
    private func waitLabel(_ e: XCUIElement, _ label: String, timeout: TimeInterval = 8) -> Bool {
        let p = NSPredicate(format: "label == %@", label)
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: p, object: e)], timeout: timeout) == .completed
    }

    /// Scrolls the scene upward (vertical only) until the element is hittable.
    @MainActor
    @discardableResult
    private func reach(_ e: XCUIElement, _ name: String, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        XCTAssertTrue(e.waitForExistence(timeout: 10), "\(name) missing", file: file, line: line)
        var tries = 0
        let win = app.windows.firstMatch
        while !e.isHittable && tries < 8 {
            let from = win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
            let to = win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12))
            from.press(forDuration: 0.05, thenDragTo: to)
            tries += 1
        }
        if !e.isHittable {
            // Maybe it is above: scroll back down.
            tries = 0
            while !e.isHittable && tries < 8 {
                let from = win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12))
                let to = win.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
                from.press(forDuration: 0.05, thenDragTo: to)
                tries += 1
            }
        }
        XCTAssertTrue(e.isHittable, "\(name) not reachable (frame \(e.frame))", file: file, line: line)
        return e.isHittable
    }

    @MainActor
    private func assertButtonSize(_ e: XCUIElement, _ name: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertGreaterThanOrEqual(e.frame.width, 44, "\(name) width \(e.frame.width)", file: file, line: line)
        XCTAssertGreaterThanOrEqual(e.frame.height, 44, "\(name) height \(e.frame.height)", file: file, line: line)
    }

    /// AC3: every element with an identifier lies inside the screen's width.
    @MainActor
    private func assertInsideWidth(file: StaticString = #filePath, line: UInt = #line) {
        let width = screen.width
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier != ''")).allElementsBoundByIndex
        XCTAssertGreaterThan(all.count, 0, "no identified elements", file: file, line: line)
        for e in all {
            let f = e.frame
            if f.isEmpty || f.isInfinite { continue }
            XCTAssertGreaterThanOrEqual(f.minX, -0.5, "\(e.identifier) minX \(f.minX) (\(f))", file: file, line: line)
            XCTAssertLessThanOrEqual(f.maxX, width + 0.5, "\(e.identifier) maxX \(f.maxX) over width \(width)", file: file, line: line)
        }
    }

    /// AC2/5/6/8 (amended): the listed elements exist and no two of them overlap.
    /// Pinned elements (action buttons, dialogue) are compared with their full
    /// frames. Scrolling content is compared only by its visible part: the part
    /// of the frame on screen and above the top of the pinned elements.
    @MainActor
    private func assertNoOverlap(_ ids: [String], pinned: Set<String> = [], file: StaticString = #filePath, line: UInt = #line) {
        var frames: [(String, CGRect)] = []
        for id in ids {
            let e = element(id)
            XCTAssertTrue(e.waitForExistence(timeout: 10), "\(id) missing", file: file, line: line)
            frames.append((id, e.frame))
        }
        let pinnedTop = frames.filter { pinned.contains($0.0) }.map { $0.1.minY }.min() ?? screen.maxY
        let visibleArea = CGRect(x: 0, y: 0, width: screen.width, height: max(0, min(pinnedTop, screen.maxY)))
        frames = frames.map { id, f in
            pinned.contains(id) ? (id, f) : (id, f.intersection(visibleArea))
        }
        for i in frames.indices {
            for j in frames.indices where j > i {
                let inter = frames[i].1.intersection(frames[j].1)
                let overlaps = !inter.isNull && inter.width > 1 && inter.height > 1
                XCTAssertFalse(overlaps, "\(frames[i].0) \(frames[i].1) overlaps \(frames[j].0) \(frames[j].1)", file: file, line: line)
            }
        }
    }

    @MainActor
    private func walkTeachIntro(file: StaticString = #filePath, line: UInt = #line) {
        let next = button("teach.dialogueNext")
        for i in 0..<3 {
            reach(next, "teach.dialogueNext (line \(i + 1))", file: file, line: line)
            next.tap()
        }
        XCTAssertTrue(waitEnabled(button("teach.best")), "baskets never enabled", file: file, line: line)
    }

    // MARK: AC3: every screen at AX5, frames inside the width

    @MainActor func testTitleFramesInsideAtAX5() { launch("title", size: ax5); XCTAssertTrue(element("title.screen").waitForExistence(timeout: 10)); assertInsideWidth() }
    @MainActor func testTeachFramesInsideAtAX5() { launch("teach", size: ax5); XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 10)); assertInsideWidth() }
    @MainActor func testTrainFramesInsideAtAX5() { launch("train", size: ax5); XCTAssertTrue(element("train.screen").waitForExistence(timeout: 10)); assertInsideWidth() }
    @MainActor func testTestFramesInsideAtAX5() { launch("test", size: ax5); XCTAssertTrue(element("test.screen").waitForExistence(timeout: 10)); assertInsideWidth() }
    @MainActor func testWrapFramesInsideAtAX5() { launch("wrapUp", size: ax5); XCTAssertTrue(element("wrap.screen").waitForExistence(timeout: 10)); assertInsideWidth() }

    // MARK: AC4: Title

    @MainActor
    func testTitleAtAX5() {
        launch("title", size: ax5)
        for id in ["title.name", "title.subtitle"] {
            XCTAssertTrue(element(id).waitForExistence(timeout: 10), "\(id) missing")
        }
        let start = button("title.start")
        reach(start, "title.start")
        assertButtonSize(start, "title.start")
        start.tap()
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 10), "Start did not open Teach")
    }

    // MARK: AC5, AC10: Teach

    @MainActor
    private func checkTeach(size: String) {
        launch("teach", size: size)
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 10))
        assertInsideWidth()
        walkTeachIntro()
        assertInsideWidth()
        assertNoOverlap(["teach.progress", "teach.best", "teach.notBest", "teach.undo", "teach.train", "teach.dialogue"], pinned: ["teach.undo", "teach.train", "teach.dialogue"])
        for id in ["teach.best", "teach.notBest", "teach.undo", "teach.train"] {
            let b = button(id)
            reach(b, id)
            assertButtonSize(b, id)
        }
        let progress = element("teach.progress")
        XCTAssertEqual(progress.label, "0 of 12 apples sorted")
        for n in 1...6 {
            let basket = button(n.isMultiple(of: 2) ? "teach.notBest" : "teach.best")
            reach(basket, "basket \(n)")
            XCTAssertTrue(waitEnabled(basket), "basket \(n) not enabled")
            basket.tap()
            XCTAssertTrue(waitLabel(element("teach.progress"), "\(n) of 12 apples sorted"), "progress after \(n): \(element("teach.progress").label)")
        }
        let train = button("teach.train")
        reach(train, "teach.train")
        XCTAssertTrue(waitEnabled(train), "teach.train not enabled after 6 apples")
        assertInsideWidth()
    }

    @MainActor func testTeachAtAX5() { checkTeach(size: ax5) }
    @MainActor func testTeachAtAX3() { checkTeach(size: ax3) }

    // MARK: AC6, AC10: Train

    @MainActor
    private func checkTrain(size: String) {
        launch("train", size: size)
        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 10))
        assertInsideWidth()
        assertNoOverlap(["train.brainInput.red", "train.brainInput.damage", "train.brainOutput",
                         "train.brainLegend", "train.oops", "train.steps", "train.train", "train.test", "train.dialogue"],
                        pinned: ["train.train", "train.test", "train.dialogue"])
        let red = NSPredicate(format: "SELF MATCHES %@", #"^redness \d{1,3}%$"#)
        let damage = NSPredicate(format: "SELF MATCHES %@", #"^damage \d{1,3}%$"#)
        let out = NSPredicate(format: "SELF MATCHES %@", #"^best\? \d{1,3}%$"#)
        XCTAssertTrue(red.evaluate(with: element("train.brainInput.red").label), element("train.brainInput.red").label)
        XCTAssertTrue(damage.evaluate(with: element("train.brainInput.damage").label), element("train.brainInput.damage").label)
        XCTAssertTrue(out.evaluate(with: element("train.brainOutput").label), element("train.brainOutput").label)
        for id in ["train.train", "train.test"] {
            let b = button(id)
            reach(b, id)
            assertButtonSize(b, id)
        }
    }

    @MainActor func testTrainAtAX5() { checkTrain(size: ax5) }
    @MainActor func testTrainAtAX3() { checkTrain(size: ax3) }

    // MARK: AC7: brain help bubble

    @MainActor
    func testBrainHelpScrollsAndKeepsNextArrow() {
        launch("train", size: ax5)
        let lines = [
            "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
            "Left dots: the two numbers I see in an apple, how red and how damaged. Tap an apple to see them.",
            "Middle dots: my thinking. The brighter a dot, the bigger its number.",
            "Right dot: my answer, how sure I am it is a best apple. Bright means best!",
            "Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.",
            "Training changes the lines a little at each step, until I pick the same best apples as you.",
        ]
        let help = button("train.brainHelp")
        reach(help, "train.brainHelp")
        help.tap()
        let dialogue = element("train.dialogue")
        for (i, line) in lines.enumerated() {
            let ok = waitLabel(dialogue, line)
            if !ok {
                var parts: [String] = []
                for e in app.descendants(matching: .any).matching(identifier: "train.dialogue").allElementsBoundByIndex {
                    parts.append("type \(e.elementType.rawValue) label '\(e.label)' value '\(String(describing: e.value))' frame \(e.frame)")
                }
                let texts = app.staticTexts.allElementsBoundByIndex.map { $0.label }
                XCTFail("line \(i + 1): matches=\(parts) texts=\(texts)")
            }
            XCTAssertLessThanOrEqual(dialogue.frame.height, screen.height * 0.45 + 1, "bubble taller than 45% on line \(i + 1): \(dialogue.frame.height)")
            XCTAssertGreaterThanOrEqual(dialogue.frame.minX, -0.5)
            XCTAssertLessThanOrEqual(dialogue.frame.maxX, screen.width + 0.5)
            let next = button("train.dialogueNext")
            XCTAssertTrue(next.waitForExistence(timeout: 5), "train.dialogueNext missing on line \(i + 1)")
            XCTAssertTrue(next.isHittable, "next arrow not visible on line \(i + 1)")
            if i < lines.count - 1 { next.tap() }
        }
    }

    // MARK: AC8: Test and Wrap-up

    @MainActor
    func testTestSceneAtAX5() {
        launch("test", size: ax5)
        XCTAssertTrue(element("test.screen").waitForExistence(timeout: 10))
        let reveal = button("test.reveal")
        reach(reveal, "test.reveal")
        assertButtonSize(reveal, "test.reveal")
        assertNoOverlap(["test.reveal", "test.dialogue"])
        reveal.tap()
        let next = button("test.next")
        reach(next, "test.next")
        assertButtonSize(next, "test.next")
        assertNoOverlap(["test.next", "test.dialogue"])
        assertInsideWidth()
    }

    @MainActor
    func testWrapUpAtAX5() {
        launch("wrapUp", size: ax5)
        XCTAssertTrue(element("wrap.screen").waitForExistence(timeout: 10))
        let next = button("wrap.next")
        for i in 0..<3 {
            reach(next, "wrap.next line \(i + 1)")
            assertButtonSize(next, "wrap.next")
            assertNoOverlap(["wrap.next", "wrap.dialogue"])
            next.tap()
        }
        let words = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'wrap.word.'")).allElementsBoundByIndex
        XCTAssertEqual(words.count, 3, "word buttons")
        var ids: [String] = []
        for w in words {
            reach(w, w.identifier)
            assertButtonSize(w, w.identifier)
            ids.append(w.identifier)
        }
        assertNoOverlap(ids + ["wrap.dialogue"])
        assertInsideWidth()
        reach(words[0], "first word")
        words[0].tap()
        reach(next, "wrap.next after word")
        next.tap()
        let again = button("wrap.playAgain")
        reach(again, "wrap.playAgain")
        assertButtonSize(again, "wrap.playAgain")
        assertNoOverlap(["wrap.playAgain", "wrap.dialogue"])
    }

    // MARK: AC11 (new part): example cards stay tappable at the default size

    @MainActor
    func testDefaultSizeTrainCardsStillBigEnough() {
        launch("train", size: nil)
        XCTAssertTrue(element("train.example.0").waitForExistence(timeout: 10))
        var i = 0
        while element("train.example.\(i)").exists {
            let f = element("train.example.\(i)").frame
            XCTAssertGreaterThanOrEqual(f.width, 44, "train.example.\(i) width \(f.width)")
            XCTAssertGreaterThanOrEqual(f.height, 44, "train.example.\(i) height \(f.height)")
            i += 1
        }
        XCTAssertGreaterThan(i, 0)
    }
}
