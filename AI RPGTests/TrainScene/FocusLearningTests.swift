//
//  FocusLearningTests.swift
//  AI RPGTests
//
//  Spec 018 (focus mode) AC1–2 and spec 019 (how Pip learns) AC1–3.
//  Written blind from docs/specs/018-focus-mode-brain-help.md and 019-how-pip-learns-visual.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Specs 018/019 · focus mode and the learning topic")
struct FocusLearningTests {

    static let learningLines = [
        "Here is how I learn, in four steps. Watch my brain!",
        "One, I guess. The two numbers of an apple flow along my lines to my answer.",
        "Two, I check. I compare my answer with yours. The gap between them is my oops.",
        "Three, I nudge. Lines that pushed the wrong way get a little weaker, the others a little stronger.",
        "Four, I repeat. Again and again, on all your apples, until the oops is small!",
    ]
    static let brainLines = [
        "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
        "Left dots: the two numbers I see in an apple, how red and how damaged.",
        "Middle dots: my thinking. The brighter a dot, the bigger its number.",
        "Right dot: my answer, how sure I am it is a best apple. Bright means best!",
        "Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.",
        "Training changes the lines a little at each step, until I pick the same best apples as you.",
    ]
    static let oopsLines = [
        "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
        "Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.",
    ]

    // MARK: Spec 018

    @Test("018 AC1: focus mode is on for brain and learning, off for oops")
    func focusModeFlags() {
        #expect(TrainHelp.isFocusMode(for: .brain) == true)
        #expect(TrainHelp.isFocusMode(for: .learning) == true)
        #expect(TrainHelp.isFocusMode(for: .oops) == false)
    }

    @Test("018 AC2: brain line 2 is amended, the other five are unchanged")
    func brainLinesAmended() {
        let lines = TrainHelp.lines(for: .brain)
        #expect(lines.count == 6)
        #expect(lines == Self.brainLines)
        #expect(lines[1] == "Left dots: the two numbers I see in an apple, how red and how damaged.")
        #expect(!lines[1].contains("Tap an apple"))
    }

    @Test("018: highlights of the brain topic and the Oops lines are unchanged")
    func highlightsUnchanged() {
        let expected: [BrainPart?] = [nil, .inputs, .hidden, .output, .connections, .connections]
        for (i, part) in expected.enumerated() {
            #expect(TrainHelp.focus(for: .brain, line: i) == part, "brain line \(i)")
        }
        #expect(TrainHelp.lines(for: .oops) == Self.oopsLines)
        for i in 0..<3 { #expect(TrainHelp.focus(for: .oops, line: i) == nil) }
    }

    // MARK: Spec 019

    @Test("019 AC1: the learning lines are the 5 exact lines")
    func learningLines() {
        #expect(TrainHelp.lines(for: .learning) == Self.learningLines)
        #expect(TrainHelp.lines(for: .learning).count == 5)
    }

    @Test("019 AC1: HelpTopic cases are brain, oops, learning in that order")
    func topicOrder() {
        #expect(HelpTopic.allCases == [.brain, .oops, .learning])
    }

    @Test("019: LearningStage cases and raw values")
    func stageCases() {
        #expect(LearningStage.allCases == [.guess, .check, .nudge, .repeatStage])
        #expect(LearningStage.allCases.map { $0.rawValue } == ["guess", "check", "nudge", "repeat"])
        #expect(LearningStage(rawValue: "repeat") == .repeatStage)
    }

    @Test("019 AC2: learningStage(line:) is nil, guess, check, nudge, repeat for 0…4")
    func stagePerLine() {
        let expected: [LearningStage?] = [nil, .guess, .check, .nudge, .repeatStage]
        for (i, stage) in expected.enumerated() {
            #expect(TrainHelp.learningStage(line: i) == stage, "learning line \(i)")
        }
    }

    @Test("019 AC2: learningStage(line:) is nil out of range", arguments: [-1, 5, 6, 100, Int.min, Int.max])
    func stageOutOfRange(index: Int) {
        #expect(TrainHelp.learningStage(line: index) == nil)
    }

    @Test("019 AC2: focus for the learning lines is nil then connections ×4")
    func learningFocus() {
        let expected: [BrainPart?] = [nil, .connections, .connections, .connections, .connections]
        for (i, part) in expected.enumerated() {
            #expect(TrainHelp.focus(for: .learning, line: i) == part, "learning line \(i)")
        }
    }

    @Test("019 AC3: introTopics is brain, learning, oops")
    func introTopics() {
        #expect(TrainHelp.introTopics == [.brain, .learning, .oops])
    }

    @Test("019 AC3: the intro has 13 lines in the right order")
    func introLines() {
        #expect(TrainHelp.introLines.count == 13)
        #expect(TrainHelp.introLines == Self.brainLines + Self.learningLines + Self.oopsLines)
        #expect(TrainHelp.introLines == TrainHelp.introTopics.flatMap { TrainHelp.lines(for: $0) })
    }

    @Test("019 AC3: line starts for the intro and for the brain ? replay")
    func lineStarts() {
        #expect(TrainHelp.lineStarts(for: TrainHelp.introTopics) == [0, 6, 11])
        #expect(TrainHelp.lineStarts(for: [.brain, .learning]) == [0, 6])
        #expect(TrainHelp.lineStarts(for: [.oops]) == [0])
    }
}
