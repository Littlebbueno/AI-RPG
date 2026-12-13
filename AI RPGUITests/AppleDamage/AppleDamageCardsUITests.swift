//
//  AppleDamageCardsUITests.swift
//  AI RPGUITests
//
//  Spec 011 (round 4) cards, amended by spec 013 (round 5): damage words, no size words.
//  Written blind from docs/specs/011 and 013.
//  AC7 is a visual review (Design).
//

import XCTest

final class AppleDamageCardsUITests: XCTestCase {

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
    private func launchAtTrain() {
        app.launchArguments = ["-startStage", "train", "-skipIntros"]
        app.launch()
        XCTAssertTrue(element("train.screen").waitForExistence(timeout: 10), "train.screen not shown")
        XCTAssertTrue(element("train.example.0").waitForExistence(timeout: 5))
    }

    @MainActor
    private func exampleCount() -> Int {
        var n = 0
        while element("train.example.\(n)").exists { n += 1 }
        return n
    }

    private let pattern = NSPredicate(
        format: "SELF MATCHES %@",
        "^Apple: (green|orange|red), (undamaged|a few holes|many holes), taught (best|not best), Pip (agrees|disagrees)$")

    // MARK: AC3, AC4

    @MainActor
    func testLabelsKeepFormatAndDamageVaries() {
        launchAtTrain()
        let n = exampleCount()
        XCTAssertGreaterThan(n, 0)
        var words = Set<String>()
        for i in 0..<n {
            let label = element("train.example.\(i)").label
            XCTAssertTrue(pattern.evaluate(with: label), "unexpected label: \(label)")
            for w in ["undamaged", "a few holes", "many holes"] where label.contains(", \(w),") { words.insert(w) }
            for w in ["small", "medium", "big"] { XCTAssertFalse(label.contains(w), "size word '\(w)' in: \(label)") }
        }
        XCTAssertGreaterThanOrEqual(words.count, 2, "all example cards have the same damage word: \(words)")
    }

    // MARK: AC5

    @MainActor
    func testCardsAreBigEnoughAndLastIsReachable() {
        launchAtTrain()
        let n = exampleCount()
        for i in 0..<n {
            let f = element("train.example.\(i)").frame
            XCTAssertGreaterThanOrEqual(f.width, 48, "train.example.\(i) width \(f.width)")
            XCTAssertGreaterThanOrEqual(f.height, 44, "train.example.\(i) height \(f.height)")
        }
        // Scroll the row sideways until the last card is hittable.
        let last = element("train.example.\(n - 1)")
        var tries = 0
        while !last.isHittable && tries < 6 {
            element("train.example.0").swipeLeft()
            tries += 1
        }
        XCTAssertTrue(last.isHittable, "last example card not reachable by scrolling")
    }

    // MARK: AC6

    @MainActor
    func testTappingSelectsCard() {
        launchAtTrain()
        let first = element("train.example.0")
        let second = element("train.example.1")
        first.tap()
        XCTAssertTrue(first.isSelected, "card 0 not selected after tap")
        second.tap()
        XCTAssertTrue(second.isSelected, "card 1 not selected after tap")
        XCTAssertFalse(first.isSelected, "card 0 still selected after tapping card 1")
    }

    // MARK: Spec 013 AC10, AC11

    @MainActor
    func testTeachApplesUseDamageWords() {
        app.launchArguments = ["-startStage", "teach", "-skipIntros"]
        app.launch()
        let introNext = app.buttons["teach.dialogueNext"]
        for _ in 0..<3 {
            XCTAssertTrue(introNext.waitForExistence(timeout: 10), "teach.dialogueNext missing")
            introNext.tap()
        }
        let apple = element("teach.apple")
        XCTAssertTrue(apple.waitForExistence(timeout: 10), "teach.apple not shown")
        let pattern = NSPredicate(format: "SELF MATCHES %@",
                                  "^Apple: (green|orange|red), (undamaged|a few holes|many holes)$")
        var damageWords = Set<String>()
        for n in 0..<12 {
            let label = apple.label
            XCTAssertTrue(pattern.evaluate(with: label), "unexpected teach apple label: \(label)")
            for w in ["small", "medium", "big"] { XCTAssertFalse(label.contains(w), "size word in: \(label)") }
            damageWords.insert(String(label.split(separator: ",").last ?? "").trimmingCharacters(in: .whitespaces))
            let basket = app.buttons[n.isMultiple(of: 2) ? "teach.best" : "teach.notBest"]
            XCTAssertTrue(basket.waitForExistence(timeout: 5))
            let enabled = NSPredicate(format: "enabled == true")
            _ = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: enabled, object: basket)], timeout: 25)
            basket.tap()
            let progress = NSPredicate(format: "label == %@", "\(n + 1) of 12 apples sorted")
            XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: progress, object: element("teach.progress"))], timeout: 8),
                           .completed, "progress after apple \(n + 1)")
        }
        XCTAssertGreaterThanOrEqual(damageWords.count, 2, "the 12 apples show one damage word only: \(damageWords)")
    }

    @MainActor
    func testTrainReadoutsUseDamageNotSize() {
        launchAtTrain()
        XCTAssertTrue(element("train.brainInput.damage").waitForExistence(timeout: 5))
        XCTAssertFalse(element("train.brainInput.size").exists)
        XCTAssertTrue(element("train.brainInput.red").exists)
        XCTAssertTrue(element("train.brainOutput").exists)
    }
}
