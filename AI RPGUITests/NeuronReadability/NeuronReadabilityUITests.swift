//
//  NeuronReadabilityUITests.swift
//  AI RPGUITests
//
//  Spec 010 (round 4) · Readable neurons. Acceptance criteria 5–7, 9.
//  Written blind from docs/specs/010-neuron-readability.md.
//  AC8 is a visual review (Design).
//

import XCTest

final class NeuronReadabilityUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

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
    private func waitFor(_ e: XCUIElement, _ format: String, _ args: CVarArg..., timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: format, argumentArray: args)
        return XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: e)], timeout: timeout) == .completed
    }

    @MainActor
    private func text(_ e: XCUIElement) -> String {
        if !e.label.isEmpty { return e.label }
        return (e.value as? String) ?? ""
    }

    // MARK: AC5

    @MainActor
    func testReadoutsExist() {
        launchAtTrain()
        for id in ["train.brainInput.red", "train.brainInput.damage", "train.brainOutput"] {
            XCTAssertTrue(element(id).waitForExistence(timeout: 5), "\(id) missing")
        }
        XCTAssertFalse(element("train.brainInput.size").exists, "train.brainInput.size must not exist any more")
        let damageLabel = element("train.brainInput.damage").label
        XCTAssertTrue(NSPredicate(format: "SELF MATCHES %@", #"^damage \d{1,3}%$"#).evaluate(with: damageLabel), damageLabel)
        XCTAssertEqual(element("train.brain").label, "Pip's brain: 2 inputs, 4 hidden neurons, 1 output")
    }

    private func percent(_ label: String, prefix: String) -> Int? {
        guard label.hasPrefix(prefix + " "), label.hasSuffix("%") else { return nil }
        return Int(label.dropFirst(prefix.count + 1).dropLast())
    }

    /// The UI test target cannot see app types, so the exact number is checked against the
    /// colour and damage words of the selected card (same cut points: 1/3 and 2/3).
    @MainActor
    func testRednessAndDamageFollowTheSelectedApple() throws {
        launchAtTrain()
        var count = 0
        while element("train.example.\(count)").exists { count += 1 }
        XCTAssertGreaterThan(count, 0)
        var rednessSeen = Set<Int>()
        for index in 0..<count {
            let card = element("train.example.\(index)")
            card.tap()
            let words = card.label   // "Apple: orange, a few holes, taught ..."
            func range(_ word: String) -> ClosedRange<Int> {
                switch word {
                case "green", "undamaged": return 0...34
                case "orange", "a few holes": return 33...67
                default: return 66...100
                }
            }
            let parts = words.dropFirst("Apple: ".count).split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            let colour = parts[0], damageWord = parts[1]
            let redLabel = element("train.brainInput.red")
            let damageLabel = element("train.brainInput.damage")
            XCTAssertTrue(redLabel.waitForExistence(timeout: 5))
            // wait until the readout matches the pattern for this card
            let okRed = NSPredicate(format: "label MATCHES %@", #"^redness \d{1,3}%$"#)
            XCTAssertTrue(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: okRed, object: redLabel)], timeout: 5) == .completed,
                          "card \(index): redness readout format: '\(redLabel.label)'")
            let r = try XCTUnwrap(percent(redLabel.label, prefix: "redness"), "card \(index): \(redLabel.label)")
            let z = try XCTUnwrap(percent(damageLabel.label, prefix: "damage"), "card \(index): \(damageLabel.label)")
            XCTAssertTrue(range(colour).contains(r), "card \(index) is \(colour): redness readout \(r)%")
            XCTAssertTrue(range(damageWord).contains(z), "card \(index) is \(damageWord): damage readout \(z)%")
            rednessSeen.insert(r)
        }
        XCTAssertGreaterThan(rednessSeen.count, 1, "redness readout never changed between apples")
    }

    // MARK: AC6

    @MainActor
    func testOutputFormatAndChangesAfterTraining() throws {
        launchAtTrain()
        element("train.example.0").tap()
        let out = element("train.brainOutput")
        let format = NSPredicate(format: "label MATCHES %@", #"^ripe\? \d{1,3}%$"#)
        XCTAssertTrue(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: format, object: out)], timeout: 5) == .completed,
                      "output readout format: '\(out.label)'")
        let before = out.label

        let train = app.buttons["train.train"]
        XCTAssertTrue(train.waitForExistence(timeout: 5))
        train.tap()
        let done = NSPredicate(format: "label == %@", "Steps: 300")
        XCTAssertTrue(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: done, object: element("train.steps"))], timeout: 60) == .completed)
        let changed = NSPredicate(format: "label != %@", before)
        XCTAssertTrue(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: changed, object: out)], timeout: 15) == .completed,
                      "output readout still '\(before)' after training")
        XCTAssertTrue(format.evaluate(with: out), "output readout format after training: '\(out.label)'")
    }

    // MARK: AC7

    @MainActor
    func testReadoutLayout() throws {
        launchAtTrain()
        let brain = element("train.brain").frame
        let red = element("train.brainInput.red").frame
        let damage = element("train.brainInput.damage").frame
        let output = element("train.brainOutput").frame
        XCTAssertLessThan(red.midY, damage.midY, "redness readout must be above damage readout")
        XCTAssertLessThan(red.midX, output.midX, "input readouts must be left of the output readout")
        XCTAssertLessThan(damage.midX, output.midX)
        for (name, f) in [("red", red), ("damage", damage), ("output", output)] {
            XCTAssertTrue(brain.insetBy(dx: -1, dy: -1).contains(f), "\(name) readout \(f) outside train.brain \(brain)")
        }
    }

    // MARK: AC9

    @MainActor
    func testHelpLegendStillThere() throws {
        launchAtTrain()
        XCTAssertTrue(element("train.brainHelp").waitForExistence(timeout: 5))
        XCTAssertTrue(element("train.brainLegend").exists)
        XCTAssertTrue(element("train.oops").exists)
    }
}
