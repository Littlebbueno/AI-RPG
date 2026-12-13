//
//  BrainHelpTests.swift
//  AI RPGTests
//
//  Spec 008 · Explain Pip's brain diagram. Acceptance criteria 1–3.
//  Written blind from docs/specs/008-brain-diagram-help.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 008 · TrainHelp brain topic")
struct BrainHelpTests {

    static let brainLines = [
        "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
        "Left dots: the two numbers I see in an apple, how red and how damaged.",
        "Middle dots: my thinking. The brighter a dot, the bigger its number.",
        "Right dot: my answer, how sure I am it is a best apple. Bright means best!",
        "Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.",
        "Training changes the lines a little at each step, until I pick the same best apples as you.",
    ]
    static let learningLines = [
        "Here is how I learn, in four steps. Watch my brain!",
        "One, I guess. The two numbers of an apple flow along my lines to my answer.",
        "Two, I check. I compare my answer with yours. The gap between them is my oops.",
        "Three, I nudge. Lines that pushed the wrong way get a little weaker, the others a little stronger.",
        "Four, I repeat. Again and again, on all your apples, until the oops is small!",
    ]
    static let oopsLines = [
        "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
        "Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.",
    ]

    @Test("HelpTopic cases are brain, oops, learning (spec 019)")
    func helpTopicCases() {
        #expect(HelpTopic.allCases == [.brain, .oops, .learning])
        #expect(HelpTopic.brain.rawValue == "brain")
        #expect(HelpTopic.oops.rawValue == "oops")
    }

    @Test("BrainPart cases are inputs, hidden, output, connections")
    func brainPartCases() {
        #expect(BrainPart.allCases == [.inputs, .hidden, .output, .connections])
        #expect(BrainPart.allCases.map { $0.rawValue } == ["inputs", "hidden", "output", "connections"])
    }

    @Test("AC1: lines(for: .brain) are the 6 exact lines, in order")
    func brainLines() {
        #expect(TrainHelp.lines(for: .brain) == Self.brainLines)
    }

    @Test("AC1: lines(for: .oops) unchanged from 007")
    func oopsLinesUnchanged() {
        #expect(TrainHelp.lines(for: .oops) == Self.oopsLines)
    }

    @Test("AC2: introTopics == [.brain, .learning, .oops] (spec 019)")
    func introTopics() {
        #expect(TrainHelp.introTopics == [.brain, .learning, .oops])
    }

    @Test("AC2: introLines is the 6 brain, 5 learning, then 2 oops lines (spec 019)")
    func introLines() {
        #expect(TrainHelp.introLines.count == 13)
        #expect(TrainHelp.introLines == Self.brainLines + Self.learningLines + Self.oopsLines)
        #expect(TrainHelp.introLines == TrainHelp.introTopics.flatMap { TrainHelp.lines(for: $0) })
    }

    @Test("AC3: focus for brain lines 0…5",
          arguments: zip(0..<6, [nil, .inputs, .hidden, .output, .connections, .connections] as [BrainPart?]))
    func brainFocus(index: Int, expected: BrainPart?) {
        #expect(TrainHelp.focus(for: .brain, line: index) == expected)
    }

    @Test("AC3: focus out of range is nil", arguments: [-1, 6, 7, 100, Int.min, Int.max])
    func brainFocusOutOfRange(index: Int) {
        #expect(TrainHelp.focus(for: .brain, line: index) == nil)
    }

    @Test("AC3: focus for .oops is always nil", arguments: [-1, 0, 1, 2, 6])
    func oopsFocus(index: Int) {
        #expect(TrainHelp.focus(for: .oops, line: index) == nil)
    }
}
