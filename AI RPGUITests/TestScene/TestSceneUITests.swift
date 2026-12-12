//
//  TestSceneUITests.swift
//  AI RPGUITests
//
//  Spec 005 · Test scene + wrap-up. Acceptance criteria 10–16.
//  Written blind from docs/specs/005-test-and-wrap-up.md.
//

import XCTest

final class TestSceneUITests: XCTestCase {

    private var app: XCUIApplication!

    private let startLine = "New tomatoes I've never seen! Let's see what I learned."
    private let perfectLine = "6 of 6! I learned the idea, not just your examples!"
    private let badDataLine = "This Wally never saw a tomato with holes. Now it calls holey ones good!"
    private let wrapLines = [
        "You trained a real neural network! My brain has 21 numbers, and training nudged them until my guesses got good.",
        "Good, varied examples matter. A robot that never saw a tomato with holes gets fooled.",
        "Chatbots use the same idea, with billions of numbers, trained on tons of text to guess the next word.",
        "Your turn! I read a few sentences. Which word comes next? Good tomatoes are red and…",
        "The end. Thanks for teaching me!",
    ]
    private let afterWordLine = "\"big\" came next most often in what I read. That's next-word guessing!"
    private let teachIntro1 = "Beep! I'm Wally. My brain is brand new… it knows nothing yet."

    /// spokenDescription of Exam.newTomatoes, in order (derived from the spec 003 rule).
    private let newTomatoDescriptions = [
        "Tomato: red, big, no holes",     // 100 (0.90, 0.85, 0.00)
        "Tomato: red, big, many holes",   // 101 (0.85, 0.80, 0.85)
        "Tomato: red, small, no holes",   // 102 (0.90, 0.25, 0.10)
        "Tomato: green, small, no holes", // 103 (0.20, 0.20, 0.00)
        "Tomato: red, medium, no holes",  // 104 (0.75, 0.60, 0.15)
        "Tomato: red, big, many holes",   // 105 (0.80, 0.90, 0.70)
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

    @MainActor
    private func waitFor(_ element: XCUIElement, _ format: String, _ args: CVarArg..., timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: format, argumentArray: args)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func waitForLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval = 5) -> Bool {
        waitFor(element, "label == %@", label, timeout: timeout)
    }

    @MainActor
    private func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        waitFor(element, "exists == false", timeout: timeout)
    }

    @MainActor
    private func launchAtTest() {
        app.launchArguments = ["-startStage", "test"]
        app.launch()
        XCTAssertTrue(element("test.screen").waitForExistence(timeout: 10), "test.screen not shown")
    }

    /// Splits a card label into (description, says ripe, percent, correct), or nil if malformed.
    private func parseCard(_ label: String) -> (description: String, saysRipe: Bool, percent: Int, correct: Bool)? {
        let pattern = #"^(Tomato: (?:green|orange|red), (?:small|medium|big), (?:no|some|many) holes?)\. Wally says (good|bad), (\d+)% sure\. (Correct|Wrong)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: label, range: NSRange(label.startIndex..., in: label)),
              match.numberOfRanges == 5 else { return nil }
        func group(_ i: Int) -> String { String(label[Range(match.range(at: i), in: label)!]) }
        guard let percent = Int(group(3)) else { return nil }
        return (group(1), group(2) == "good", percent, group(4) == "Correct")
    }

    /// Checks six cards with the given prefix and returns how many say Correct.
    @MainActor
    private func checkCards(_ prefix: String, file: StaticString = #filePath, line: UInt = #line) -> Int {
        var correct = 0
        for i in 0..<6 {
            let card = element("\(prefix).\(i)")
            XCTAssertTrue(card.waitForExistence(timeout: 5), "\(prefix).\(i) missing", file: file, line: line)
            guard let parsed = parseCard(card.label) else {
                XCTFail("\(prefix).\(i) label malformed: \(card.label)", file: file, line: line)
                continue
            }
            XCTAssertEqual(parsed.description, newTomatoDescriptions[i], "\(prefix).\(i) tomato", file: file, line: line)
            XCTAssertTrue((50...100).contains(parsed.percent), "\(prefix).\(i) percent \(parsed.percent)", file: file, line: line)
            let isRipe = [true, false, true, false, true, false][i]
            XCTAssertEqual(parsed.correct, parsed.saysRipe == isRipe,
                           "\(prefix).\(i) Correct/Wrong does not match what Wally says: \(card.label)", file: file, line: line)
            if parsed.correct { correct += 1 }
        }
        XCTAssertFalse(element("\(prefix).6").exists, "more than 6 \(prefix) cards", file: file, line: line)
        return correct
    }

    @MainActor
    private func scoreLine(_ n: Int) -> String {
        n == 6 ? perfectLine : "I got \(n) of 6. More good examples would help me learn!"
    }

    @MainActor
    private func reveal(file: StaticString = #filePath, line: UInt = #line) -> Int {
        let reveal = button("test.reveal")
        XCTAssertTrue(reveal.waitForExistence(timeout: 5), "test.reveal missing", file: file, line: line)
        reveal.tap()
        XCTAssertTrue(waitForDisappearance(reveal), "test.reveal still shown after tapping", file: file, line: line)
        return checkCards("test.card", file: file, line: line)
    }

    @MainActor
    private func goToWrap(file: StaticString = #filePath, line: UInt = #line) {
        let next = button("test.next")
        XCTAssertTrue(next.waitForExistence(timeout: 5), "test.next missing", file: file, line: line)
        next.tap()
        XCTAssertTrue(element("wrap.screen").waitForExistence(timeout: 5), "wrap.screen not shown", file: file, line: line)
        XCTAssertTrue(waitForLabel(element("wrap.dialogue"), wrapLines[0]), "wrap line 1", file: file, line: line)
    }

    /// From wrap line 1, steps to line 4, taps a word, and steps to line 5.
    @MainActor
    private func walkWrap(tapping word: String = "big", file: StaticString = #filePath, line: UInt = #line) {
        let next = button("wrap.next")
        let dialogue = element("wrap.dialogue")
        for i in 1...3 {
            XCTAssertTrue(next.waitForExistence(timeout: 5), "wrap.next missing on line \(i)", file: file, line: line)
            next.tap()
            XCTAssertTrue(waitForLabel(dialogue, wrapLines[i]), "wrap line \(i + 1): got \(dialogue.label)", file: file, line: line)
        }
        let wordButton = button("wrap.word.\(word)")
        XCTAssertTrue(wordButton.waitForExistence(timeout: 5), "wrap.word.\(word) missing", file: file, line: line)
        wordButton.tap()
        XCTAssertTrue(waitForLabel(dialogue, afterWordLine), "line after word tap: got \(dialogue.label)", file: file, line: line)
        XCTAssertTrue(next.waitForExistence(timeout: 5), "wrap.next not shown after tapping a word", file: file, line: line)
        next.tap()
        XCTAssertTrue(waitForLabel(dialogue, wrapLines[4]), "wrap line 5: got \(dialogue.label)", file: file, line: line)
    }

    // MARK: AC10

    @MainActor
    func testStartState() throws {
        launchAtTest()
        XCTAssertTrue(waitForLabel(element("test.dialogue"), startLine))
        let reveal = button("test.reveal")
        XCTAssertTrue(reveal.exists, "test.reveal missing")
        XCTAssertEqual(reveal.label, "Show new tomatoes")
        XCTAssertEqual(element("test.wally").label, "Wally, a tiny robot")
        XCTAssertFalse(element("test.card.0").exists, "cards shown before reveal")
        let anyCard = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'test.card.'"))
        XCTAssertEqual(anyCard.count, 0, "test.card.* shown before reveal")
        XCTAssertFalse(element("test.score").exists, "score shown before reveal")
        XCTAssertFalse(button("test.badData").exists, "bad-data button shown before reveal")
    }

    // MARK: AC11

    @MainActor
    func testRevealShowsCardsAndScore() throws {
        launchAtTest()
        let correct = reveal()
        XCTAssertTrue(waitForLabel(element("test.score"), "Wally got \(correct) of 6 right"),
                      "score: got \(element("test.score").label), cards say \(correct)")
        XCTAssertTrue(waitForLabel(element("test.dialogue"), scoreLine(correct)),
                      "dialogue: got \(element("test.dialogue").label)")
        let bad = button("test.badData")
        XCTAssertTrue(bad.waitForExistence(timeout: 5), "test.badData missing after reveal")
        XCTAssertEqual(bad.label, "What if my examples were bad?")
        let next = button("test.next")
        XCTAssertTrue(next.exists, "test.next missing after reveal")
        XCTAssertEqual(next.label, "Next")
        XCTAssertFalse(element("test.badCard.0").exists, "unvaried cards shown before bad-data tap")
    }

    // MARK: AC12

    @MainActor
    func testBadDataDemo() throws {
        launchAtTest()
        _ = reveal()
        let bad = button("test.badData")
        XCTAssertTrue(bad.waitForExistence(timeout: 5))
        bad.tap()
        XCTAssertTrue(waitForDisappearance(bad), "test.badData still shown after tapping")

        let correct = checkCards("test.badCard")
        XCTAssertEqual(correct, 3, "unvaried cards marked Correct")
        XCTAssertTrue(waitForLabel(element("test.badScore"), "Unvaried Wally got 3 of 6 right"),
                      "badScore: got \(element("test.badScore").label)")
        XCTAssertTrue(waitForLabel(element("test.dialogue"), badDataLine), "dialogue: got \(element("test.dialogue").label)")

        let card1 = element("test.badCard.1").label
        XCTAssertTrue(card1.hasPrefix("Tomato: red, big, many holes. Wally says good, "), card1)
        XCTAssertTrue(card1.hasSuffix("% sure. Wrong"), card1)
        let expected: [(saysRipe: Bool, correct: Bool)] = [
            (true, true), (true, false), (false, false), (false, true), (true, true), (true, false),
        ]
        for (i, exp) in expected.enumerated() {
            let parsed = try XCTUnwrap(parseCard(element("test.badCard.\(i)").label))
            XCTAssertEqual(parsed.saysRipe, exp.saysRipe, "Unvaried Wally on card \(i)")
            XCTAssertEqual(parsed.correct, exp.correct, "Unvaried Wally correct on card \(i)")
        }
        // The real Wally's cards and score stay.
        XCTAssertTrue(element("test.card.0").exists)
        XCTAssertTrue(element("test.score").exists)
        XCTAssertTrue(button("test.next").exists)
    }

    // MARK: AC13

    @MainActor
    func testWrapUpLines() throws {
        launchAtTest()
        _ = reveal()
        goToWrap()
        XCTAssertFalse(element("test.screen").exists, "test.screen still shown on wrap-up")
        let next = button("wrap.next")
        let dialogue = element("wrap.dialogue")
        for i in 1...3 {
            XCTAssertTrue(next.waitForExistence(timeout: 5), "wrap.next missing")
            XCTAssertEqual(next.label, "Next")
            next.tap()
            XCTAssertTrue(waitForLabel(dialogue, wrapLines[i]), "wrap line \(i + 1): got \(dialogue.label)")
        }
    }

    // MARK: AC14

    @MainActor
    func testNextWordMoment() throws {
        launchAtTest()
        _ = reveal()
        goToWrap()
        let next = button("wrap.next")
        for _ in 1...3 {
            XCTAssertTrue(next.waitForExistence(timeout: 5))
            next.tap()
        }
        XCTAssertTrue(waitForLabel(element("wrap.dialogue"), wrapLines[3]))
        for word in ["big", "shiny", "sour"] {
            let b = button("wrap.word.\(word)")
            XCTAssertTrue(b.waitForExistence(timeout: 5), "wrap.word.\(word) missing")
            XCTAssertEqual(b.label, word)
        }
        XCTAssertEqual(element("wrap.bar.big").value as? String, "50%")
        XCTAssertEqual(element("wrap.bar.shiny").value as? String, "25%")
        XCTAssertEqual(element("wrap.bar.sour").value as? String, "25%")
        XCTAssertFalse(next.exists && next.isHittable, "wrap.next visible before a word is tapped")

        // Tapping any word (not the top one) still names "big".
        button("wrap.word.sour").tap()
        XCTAssertTrue(waitForLabel(element("wrap.dialogue"), afterWordLine),
                      "got \(element("wrap.dialogue").label)")
        XCTAssertTrue(next.waitForExistence(timeout: 5), "wrap.next not shown after tapping a word")
        XCTAssertTrue(next.isHittable)
        XCTAssertEqual(element("wrap.bar.big").value as? String, "50%")
    }

    // MARK: AC15

    @MainActor
    func testPlayAgain() throws {
        launchAtTest()
        _ = reveal()
        goToWrap()
        walkWrap(tapping: "shiny")
        let again = button("wrap.playAgain")
        XCTAssertTrue(again.waitForExistence(timeout: 5), "wrap.playAgain missing on line 5")
        XCTAssertEqual(again.label, "Play again")
        again.tap()
        XCTAssertTrue(element("title.screen").waitForExistence(timeout: 5), "title.screen not shown after Play again")
        XCTAssertFalse(element("wrap.screen").exists)

        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        if element("story.screen").waitForExistence(timeout: 2) { button("story.skip").tap() } // spec 012: story unseen when started mid-game
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 5), "teach.screen not shown after restart")
        XCTAssertTrue(waitForLabel(element("teach.dialogue"), teachIntro1), "Teach intro not restarted")
        XCTAssertTrue(waitForLabel(element("teach.progress"), "0 of 12 tomatoes sorted"), "progress not reset")
    }

    // MARK: AC16

    @MainActor
    func testFullFlow() throws {
        let startTime = Date()
        app.launchArguments = ["-skipIntros"] // spec 007: the Train help intro is tested in OopsHelpUITests
        app.launch()

        // Title
        let start = button("title.start")
        XCTAssertTrue(start.waitForExistence(timeout: 10), "title.start missing")
        start.tap()

        // Teach: intro, then 6 tomatoes
        XCTAssertTrue(element("teach.screen").waitForExistence(timeout: 5), "teach.screen missing")
        let introNext = button("teach.dialogueNext")
        for _ in 0..<3 {
            XCTAssertTrue(introNext.waitForExistence(timeout: 5), "teach.dialogueNext missing")
            introNext.tap()
        }
        XCTAssertTrue(waitForDisappearance(introNext))
        for _ in 0..<6 {
            let tomato = element("teach.tomato")
            XCTAssertTrue(tomato.waitForExistence(timeout: 5))
            // Sort truthfully as far as words tell: red (not small) or orange and big, and no holes → Good, otherwise Bad.
            let label = tomato.label
            let ripe = (label.contains("red") && !label.contains("small") || label.contains("orange, big"))
                && label.hasSuffix("no holes")
            let basket = button(ripe ? "teach.ripe" : "teach.notYet")
            XCTAssertTrue(waitFor(basket, "enabled == true"))
            basket.tap()
        }
        XCTAssertTrue(waitForLabel(element("teach.progress"), "6 of 12 tomatoes sorted"))
        let trainWally = button("teach.train")
        XCTAssertTrue(waitFor(trainWally, "enabled == true"))
        trainWally.tap()

        // Train: one round
        let train = button("train.train")
        XCTAssertTrue(train.waitForExistence(timeout: 5), "train.train missing")
        train.tap()
        XCTAssertTrue(waitForLabel(element("train.steps"), "Steps: 300", timeout: 15), "round did not finish")
        let testWally = button("train.test")
        XCTAssertTrue(waitFor(testWally, "enabled == true", timeout: 3))
        testWally.tap()

        // Test
        XCTAssertTrue(element("test.screen").waitForExistence(timeout: 5), "test.screen missing")
        XCTAssertTrue(waitForLabel(element("test.dialogue"), startLine))
        let correct = reveal()
        XCTAssertTrue(waitForLabel(element("test.score"), "Wally got \(correct) of 6 right"))
        let bad = button("test.badData")
        XCTAssertTrue(bad.waitForExistence(timeout: 5))
        bad.tap()
        XCTAssertTrue(waitForLabel(element("test.badScore"), "Unvaried Wally got 3 of 6 right"))
        goToWrap()

        // Wrap-up and play again
        walkWrap()
        let again = button("wrap.playAgain")
        XCTAssertTrue(again.waitForExistence(timeout: 5))
        again.tap()
        XCTAssertTrue(element("title.screen").waitForExistence(timeout: 5), "title.screen not shown at the end")

        let elapsed = Date().timeIntervalSince(startTime)
        XCTAssertLessThan(elapsed, 180, "full flow took \(Int(elapsed)) s")
    }
}
