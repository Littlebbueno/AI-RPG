//
//  LargeTextLayoutTests.swift
//  AI RPGTests
//
//  Spec 016 (round 6) · Layout holds at the largest text size. AC1–2.
//  Written blind from docs/specs/016-large-text-layout.md.
//

import Testing
import CoreGraphics
@testable import AI_RPG

@MainActor
@Suite("Spec 016 · Large text tokens")
struct LargeTextLayoutTests {

    @Test("AC1: pixelTextMaxScale is between 1.0 and 1.5")
    func maxScale() {
        let cap = AIRPGTheme.Typography.pixelTextMaxScale
        #expect(cap >= 1.0 && cap <= 1.5, "pixelTextMaxScale = \(cap)")
    }

    @Test("AC2: default text size keeps the old pip scale")
    func defaultPipScale() {
        // Amended AC11: on the short iPhone SE (height < 700) the default may be tightened, never enlarged.
        let se = DialogueLayout.pipScale(CGSize(width: 375, height: 667), accessibilitySize: false)
        #expect(se > 0 && se <= 6, "SE default pipScale = \(se)")
        #expect(DialogueLayout.pipScale(CGSize(width: 390, height: 844), accessibilitySize: false) == 8)
        #expect(DialogueLayout.pipScale(CGSize(width: 820, height: 1180), accessibilitySize: false) == 12)
        // The old call form (no second argument) still gives the same values.
        #expect(DialogueLayout.pipScale(CGSize(width: 375, height: 667)) == se)
        #expect(DialogueLayout.pipScale(CGSize(width: 390, height: 844)) == 8)
        #expect(DialogueLayout.pipScale(CGSize(width: 820, height: 1180)) == 12)
    }

    @Test("AC2: accessibility sizes make Pip smaller")
    func accessibilityPipScale() {
        #expect(DialogueLayout.pipScale(CGSize(width: 375, height: 667), accessibilitySize: true) <= 4)
        #expect(DialogueLayout.pipScale(CGSize(width: 390, height: 844), accessibilitySize: true) <= 4)
        #expect(DialogueLayout.pipScale(CGSize(width: 820, height: 1180), accessibilitySize: true) <= 8)
        #expect(DialogueLayout.pipScale(CGSize(width: 375, height: 667), accessibilitySize: true) > 0)
    }
}
