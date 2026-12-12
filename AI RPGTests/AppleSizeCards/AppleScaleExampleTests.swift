//
//  AppleScaleExampleTests.swift
//  AI RPGTests
//
//  Spec 011 (round 4) · Apples show their size on the Train cards. AC1–2.
//  Written blind from docs/specs/011-apple-size-on-train-cards.md.
//

import Testing
import CoreGraphics
import Foundation
@testable import AI_RPG

@MainActor
@Suite("Spec 011 · AppleScale.forExample")
struct AppleScaleExampleTests {

    @Test("AC1: cut points 1/3 and 2/3")
    func cutPoints() {
        let cases: [(Double, CGFloat)] = [(0, 2), (0.333, 2), (0.334, 3), (0.666, 3), (0.667, 4), (1, 4)]
        for (size, scale) in cases {
            #expect(AIRPGTheme.AppleScale.forExample(size) == scale, "forExample(\(size))")
        }
    }

    @Test("AC1: only 2, 3 or 4 over the whole range, never decreasing")
    func range() {
        var previous: CGFloat = 0
        for i in 0...100 {
            let s = AIRPGTheme.AppleScale.forExample(Double(i) / 100)
            #expect([2, 3, 4].contains(s))
            #expect(s >= previous)
            previous = s
        }
    }

    @Test("AC2: agrees with the size word of spokenDescription for the default teaching batch")
    func agreesWithWords() {
        let batch = Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed)
        #expect(batch.count == 12)
        for apple in batch {
            let word = apple.spokenDescription.split(separator: ",").last.map { $0.trimmingCharacters(in: .whitespaces) }
            let expected: CGFloat = word == "small" ? 2 : (word == "medium" ? 3 : 4)
            #expect(AIRPGTheme.AppleScale.forExample(apple.size) == expected, "\(apple.spokenDescription) size \(apple.size)")
        }
    }
}
