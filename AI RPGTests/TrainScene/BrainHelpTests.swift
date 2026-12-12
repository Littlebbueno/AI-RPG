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
        "Left dots: the two numbers I see in an apple, how red and how big. Tap an apple to see them.",
        "Middle dots: my thinking. The brighter a dot, the bigger its number.",
        "Right dot: my answer, how sure I am the apple is ripe. Bright means ripe!",
        "Lines are connections. Solid pushes toward ripe, dashed toward not yet. Thicker means stronger.",
        "Training changes the lines a little at each step, until my answers match yours.",
    ]
    static let oopsLines = [
        "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
        "Each time you press Train, I nudge my lines to agree with you. The oops shrinks and the check marks show where I agree.",
    ]

    @Test("HelpTopic cases are brain, oops")
    func helpTopicCases() {
        #expect(HelpTopic.allCases == [.brain, .oops])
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

    @Test("AC2: introTopics == [.brain, .oops]")
    func introTopics() {
        #expect(TrainHelp.introTopics == [.brain, .oops])
    }

    @Test("AC2: introLines is the 6 brain lines then the 2 oops lines")
    func introLines() {
        #expect(TrainHelp.introLines.count == 8)
        #expect(TrainHelp.introLines == Self.brainLines + Self.oopsLines)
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
