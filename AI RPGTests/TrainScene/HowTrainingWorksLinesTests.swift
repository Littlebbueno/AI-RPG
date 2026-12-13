//
//  HowTrainingWorksLinesTests.swift
//  AI RPGTests
//
//  Spec 012 (round 4) · Short, clearer lines: how Pip learns. AC1–3.
//  Written blind from docs/specs/012-how-training-works-lines.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 012 · How training works lines")
struct HowTrainingWorksLinesTests {

    @Test("AC1: TeachView.introLines are the 3 exact lines")
    func teachIntro() {
        #expect(TeachView.introLines == [
            "Beep! I'm Pip. My brain is brand new… it knows nothing yet.",
            "Help me pick only the best apples! I see two numbers: how red and how damaged.",
            "Tip: the best apples are red and undamaged. Drop each apple in a basket!",
        ])
    }

    @Test("AC2: brain and oops lines are exact; intro has 8 lines starting at 0 and 6")
    func trainLines() {
        #expect(TrainHelp.lines(for: .brain) == [
            "This is my brain! Each dot is a neuron, a tiny part that holds a number.",
            "Left dots: the two numbers I see in an apple, how red and how damaged. Tap an apple to see them.",
            "Middle dots: my thinking. The brighter a dot, the bigger its number.",
            "Right dot: my answer, how sure I am it is a best apple. Bright means best!",
            "Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.",
            "Training changes the lines a little at each step, until I pick the same best apples as you.",
        ])
        #expect(TrainHelp.lines(for: .oops) == [
            "See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!",
            "Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.",
        ])
        #expect(TrainHelp.introLines.count == 8)
        #expect(TrainHelp.lineStarts(for: TrainHelp.introTopics) == [0, 6])
    }

    @Test("AC3: focus per brain line, nil past the end, oops never focuses")
    func focus() {
        let expected: [BrainPart?] = [nil, .inputs, .hidden, .output, .connections, .connections]
        for (i, f) in expected.enumerated() {
            #expect(TrainHelp.focus(for: .brain, line: i) == f, "brain line \(i)")
        }
        #expect(TrainHelp.focus(for: .brain, line: 6) == nil)
        for i in 0..<3 { #expect(TrainHelp.focus(for: .oops, line: i) == nil) }
    }
}
