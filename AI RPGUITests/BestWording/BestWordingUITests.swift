//
//  BestWordingUITests.swift
//  AI RPGUITests
//
//  Spec 014 (round 5) · best / not best wording on screen. AC1, AC4, AC5, AC8, AC10.
//  Written blind from docs/specs/014-best-apples-wording.md.
//

import XCTest

final class BestWordingUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor
    private func launch(_ stage: String) {
        app.launchArguments = ["-startStage", stage, "-skipIntros"]
        app.launch()
    }

    private func assertNoOldWords(_ text: String, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(text.localizedCaseInsensitiveContains("ripe"), "\(what) contains 'ripe': \(text)", file: file, line: line)
        XCTAssertFalse(text.localizedCaseInsensitiveContains("not yet"), "\(what) contains 'not yet': \(text)", file: file, line: line)
    }

    @MainActor
    func testBasketsAreBestAndNotBest() {
        launch("teach")
        let introNext = app.buttons["teach.dialogueNext"]
        for _ in 0..<3 {
            XCTAssertTrue(introNext.waitForExistence(timeout: 10), "teach.dialogueNext missing")
            introNext.tap()
        }
        let best = app.buttons["teach.best"]
        let notBest = app.buttons["teach.notBest"]
        XCTAssertTrue(best.waitForExistence(timeout: 10), "teach.best missing")
        XCTAssertTrue(notBest.waitForExistence(timeout: 5), "teach.notBest missing")
        XCTAssertEqual(best.label, "Best")
        XCTAssertEqual(notBest.label, "Not best")
        XCTAssertFalse(element("teach.ripe").exists, "teach.ripe must be gone")
        XCTAssertFalse(element("teach.notYet").exists, "teach.notYet must be gone")
        let enabled = NSPredicate(format: "enabled == true")
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: enabled, object: best)], timeout: 25), .completed)
        best.tap()
        let one = NSPredicate(format: "label == %@", "1 of 12 apples sorted")
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: one, object: element("teach.progress"))], timeout: 8), .completed)
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: enabled, object: notBest)], timeout: 25), .completed)
        notBest.tap()
        let progress = NSPredicate(format: "label == %@", "2 of 12 apples sorted")
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: progress, object: element("teach.progress"))], timeout: 5),
                       .completed, "teach.progress: \(element("teach.progress").label)")
        assertNoOldWords(element("teach.apple").label, "teach.apple")
    }

    @MainActor
    func testTrainCardsAndReadoutsSayBest() {
        launch("train")
        XCTAssertTrue(element("train.example.0").waitForExistence(timeout: 10))
        var i = 0
        while element("train.example.\(i)").exists {
            let label = element("train.example.\(i)").label
            XCTAssertTrue(label.contains(", taught best, ") || label.contains(", taught not best, "), label)
            assertNoOldWords(label, "train.example.\(i)")
            i += 1
        }
        XCTAssertGreaterThan(i, 0)
        element("train.example.0").tap()
        let out = element("train.brainOutput")
        let format = NSPredicate(format: "label MATCHES %@", #"^best\? \d{1,3}%$"#)
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: format, object: out)], timeout: 5), .completed,
                       "train.brainOutput label: \(out.label)")
        XCTAssertEqual(element("train.brainLegend").label,
                       "Solid line pushes toward best. Dashed line pushes toward not best. Thicker line is stronger. Brighter dot means a bigger number.")
        for id in ["train.brain", "train.brainInput.red", "train.brainInput.damage", "train.brainOutput", "train.brainLegend"] {
            assertNoOldWords(element(id).label, id)
        }
    }

    @MainActor
    func testTestCardsSayBest() {
        launch("test")
        let reveal = app.buttons["test.reveal"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 10))
        reveal.tap()
        for i in 0..<6 {
            let card = element("test.card.\(i)")
            XCTAssertTrue(card.waitForExistence(timeout: 5))
            XCTAssertTrue(card.label.contains("Pip says best") || card.label.contains("Pip says not best"), card.label)
            assertNoOldWords(card.label, "test.card.\(i)")
        }
        let bad = app.buttons["test.badData"]
        XCTAssertTrue(bad.waitForExistence(timeout: 5))
        bad.tap()
        for i in 0..<6 {
            let card = element("test.badCard.\(i)")
            XCTAssertTrue(card.waitForExistence(timeout: 5))
            XCTAssertTrue(card.label.contains("says best") || card.label.contains("says not best"), card.label)
            assertNoOldWords(card.label, "test.badCard.\(i)")
        }
    }

    @MainActor
    func testWrapUpWordButtons() {
        launch("wrapUp")
        let next = app.buttons["wrap.next"]
        for _ in 0..<3 {
            XCTAssertTrue(next.waitForExistence(timeout: 10), "wrap.next missing")
            next.tap()
        }
        for word in ["clean", "shiny", "sour"] {
            XCTAssertTrue(app.buttons["wrap.word.\(word)"].waitForExistence(timeout: 10), "wrap.word.\(word) missing")
        }
        XCTAssertFalse(element("wrap.word.big").exists, "wrap.word.big must be gone")
    }
}
