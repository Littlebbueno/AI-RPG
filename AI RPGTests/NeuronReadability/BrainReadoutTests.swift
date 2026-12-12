//
//  BrainReadoutTests.swift
//  AI RPGTests
//
//  Spec 010 (round 4) · Readable neurons. Acceptance criteria 1–4 and 6 (expected numbers).
//  Written blind from docs/specs/010-neuron-readability.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 010 · BrainReadout")
struct BrainReadoutTests {

    @Test("AC1: level boundaries")
    func levelBoundaries() {
        let cases: [(Double, Int)] = [
            (0, 0), (0.149, 0), (0.15, 1), (0.349, 1), (0.35, 2),
            (0.549, 2), (0.55, 3), (0.799, 3), (0.8, 4), (1, 4),
        ]
        for (value, level) in cases {
            #expect(BrainReadout.level(for: value) == level, "level(for: \(value))")
        }
    }

    @Test("AC1: values outside 0...1 are clamped; five levels")
    func clampingAndCount() {
        #expect(BrainReadout.level(for: -0.5) == 0)
        #expect(BrainReadout.level(for: -100) == 0)
        #expect(BrainReadout.level(for: 1.5) == 4)
        #expect(BrainReadout.level(for: 100) == 4)
        #expect(BrainReadout.levelCount == 5)
    }

    @Test("AC1: level is monotonic and uses all five steps")
    func monotonic() {
        var previous = 0
        var seen = Set<Int>()
        for i in 0...100 {
            let level = BrainReadout.level(for: Double(i) / 100)
            #expect(level >= previous)
            #expect((0..<BrainReadout.levelCount).contains(level))
            previous = level
            seen.insert(level)
        }
        #expect(seen == [0, 1, 2, 3, 4])
    }

    @Test("AC2: orange, red and green apples look different")
    func appleLevels() {
        #expect(BrainReadout.level(for: 0.5) == 2)
        #expect(BrainReadout.level(for: 0.9) == 4)
        #expect(BrainReadout.level(for: 0.1) == 0)
        #expect(BrainReadout.level(for: 0.5) != BrainReadout.level(for: 0.9))
    }

    @Test("AC3: percent")
    func percent() {
        #expect(BrainReadout.percent(0.5) == 50)
        #expect(BrainReadout.percent(0.704) == 70)
        #expect(BrainReadout.percent(0.125) == 13)
        #expect(BrainReadout.percent(-1) == 0)
        #expect(BrainReadout.percent(2) == 100)
        #expect(BrainReadout.percent(0) == 0)
        #expect(BrainReadout.percent(1) == 100)
    }

    @Test("AC4: inputText")
    func inputText() {
        #expect(BrainReadout.inputText(name: "redness", value: 0.5) == "redness 50%")
        #expect(BrainReadout.inputText(name: "ripe?", value: 0.12) == "ripe? 12%")
        #expect(BrainReadout.inputText(name: "damage", value: 0.704) == "damage 70%")
        #expect(BrainReadout.inputText(name: "damage", value: 2) == "damage 100%")
    }

    @Test("AC6: the trained network gives a different output than the initial one for the taught apples")
    func trainedDiffersFromInitial() {
        let initial = GameFlow().brain
        var teaching = TeachingSession(apples: Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed))
        for _ in 0..<6 { teaching.label(best: teaching.currentApple!.isBest) }
        var session = TrainingSession(network: initial, examples: teaching.examples)
        session.trainRound()
        let apples = Array(Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed).prefix(6))
        let changed = apples.contains {
            BrainReadout.percent(initial.predict($0.features)[0]) != BrainReadout.percent(session.network.predict($0.features)[0])
        }
        #expect(changed, "one round of training should change at least one displayed output")
    }
}
