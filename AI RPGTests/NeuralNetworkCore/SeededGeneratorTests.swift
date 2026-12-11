//
//  SeededGeneratorTests.swift
//  AI RPGTests
//
//  Spec 001 · Neural network core. Acceptance criteria 1–3.
//  Written blind from docs/specs/001-neural-network-core.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 001 · SeededGenerator")
struct SeededGeneratorTests {

    @Test("AC1: seed 0 yields the known SplitMix64 sequence")
    func seedZeroSequence() {
        var g = SeededGenerator(seed: 0)
        #expect(g.next() == 0xE220A8397B1DCDAF)
        #expect(g.next() == 0x6E789E6AA1B965F4)
        #expect(g.next() == 0x06C45D188009454F)
    }

    @Test("AC2: seed 42 first value")
    func seed42FirstValue() {
        var g = SeededGenerator(seed: 42)
        #expect(g.next() == 0xBDD732262FEB6E95)
    }

    @Test("AC2: same seed gives same sequence", arguments: [UInt64(0), 1, 42, 12345, .max])
    func sameSeedSameSequence(seed: UInt64) {
        var a = SeededGenerator(seed: seed)
        var b = SeededGenerator(seed: seed)
        for _ in 0..<1_000 {
            #expect(a.next() == b.next())
        }
        var c = SeededGenerator(seed: seed)
        var d = SeededGenerator(seed: seed)
        for _ in 0..<100 {
            #expect(c.nextUnit() == d.nextUnit())
        }
    }

    @Test("AC2: different seeds give different sequences")
    func differentSeedsDiffer() {
        var a = SeededGenerator(seed: 1)
        var b = SeededGenerator(seed: 2)
        let sa = (0..<10).map { _ in a.next() }
        let sb = (0..<10).map { _ in b.next() }
        #expect(sa != sb)
    }

    @Test("AC3: nextUnit is always in [-1, 1)", arguments: [UInt64(0), 1, 7, 42, 999, .max])
    func nextUnitRange(seed: UInt64) {
        var g = SeededGenerator(seed: seed)
        var sawNegative = false
        var sawPositive = false
        for _ in 0..<10_000 {
            let v = g.nextUnit()
            #expect(v >= -1 && v < 1)
            if v < 0 { sawNegative = true } else { sawPositive = true }
        }
        // Uniform over [-1, 1): both halves must appear in 10k draws.
        #expect(sawNegative && sawPositive)
    }

    @Test("AC3: seed 7 first two nextUnit values")
    func seed7NextUnitValues() {
        var g = SeededGenerator(seed: 7)
        let first = g.nextUnit()
        let second = g.nextUnit()
        #expect(abs(first - (-0.22034050321745702)) <= 1e-12)
        #expect(abs(second - (-0.9664234109436878)) <= 1e-12)
    }

    @Test("AC3: nextUnit follows the documented formula over next()")
    func nextUnitFormula() {
        var raw = SeededGenerator(seed: 2024)
        var unit = SeededGenerator(seed: 2024)
        for _ in 0..<100 {
            let expected = Double(raw.next() >> 11) * 0x1p-53 * 2 - 1
            #expect(unit.nextUnit() == expected)
        }
    }

    @Test("Works as a RandomNumberGenerator for the standard library")
    func usableAsRandomNumberGenerator() {
        var a = SeededGenerator(seed: 5)
        var b = SeededGenerator(seed: 5)
        let xs = (0..<20).map { _ in Int.random(in: 0..<1_000, using: &a) }
        let ys = (0..<20).map { _ in Int.random(in: 0..<1_000, using: &b) }
        #expect(xs == ys)
    }
}
