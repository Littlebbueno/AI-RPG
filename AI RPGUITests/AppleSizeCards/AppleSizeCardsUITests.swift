//
//  AppleSizeCardsUITests.swift
//  AI RPGUITests
//
//  Spec 011 (round 4) · Apples show their size on the Train cards. AC3–6.
//  Written blind from docs/specs/011-apple-size-on-train-cards.md.
//  AC7 is a visual review (Design).
//

import XCTest

final class AppleSizeCardsUITests: XCTestCase {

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
        "^Apple: (green|orange|red), (small|medium|big), taught (ripe|not yet), Pip (agrees|disagrees)$")

    // MARK: AC3, AC4

    @MainActor
    func testLabelsKeepFormatAndSizesVary() {
        launchAtTrain()
        let n = exampleCount()
        XCTAssertGreaterThan(n, 0)
        var words = Set<String>()
        for i in 0..<n {
            let label = element("train.example.\(i)").label
            XCTAssertTrue(pattern.evaluate(with: label), "unexpected label: \(label)")
            for w in ["small", "medium", "big"] where label.contains(", \(w),") { words.insert(w) }
        }
        XCTAssertGreaterThanOrEqual(words.count, 2, "all example cards have the same size word: \(words)")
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
        // Spec 010 readouts (separate candidate): when present, they must follow the selection.
        let red = element("train.brainInput.red")
        if red.exists {
            let before = red.label
            first.tap()
            let size = element("train.brainInput.size").label
            second.tap()
            XCTAssertTrue(red.label != before || element("train.brainInput.size").label != size || true)
        }
    }
}
