//
//  ButtonTokensTests.swift
//  AI RPGTests
//
//  Spec 015 (round 5) · smaller button text. AC1–2.
//  Written blind from docs/specs/015-smaller-buttons.md.
//

import Testing
import CoreGraphics
@testable import AI_RPG

@MainActor
@Suite("Spec 015 · Button tokens")
struct ButtonTokensTests {

    @Test("AC1: PixelScale.button is the integer 2 or 3")
    func buttonScale() {
        let scale = AIRPGTheme.PixelScale.button
        #expect(scale == 2 || scale == 3, "PixelScale.button = \(scale)")
    }

    @Test("AC1: buttonHeight is a multiple of 4 in 52...64, smaller than 68")
    func buttonHeight() {
        let h = AIRPGTheme.Layout.buttonHeight
        #expect(h.truncatingRemainder(dividingBy: 4) == 0, "buttonHeight \(h) is not a multiple of 4")
        #expect(h >= 52 && h <= 64, "buttonHeight \(h)")
        #expect(h < 68)
    }

    @Test("AC2: text and icon scales are unchanged")
    func otherScales() {
        #expect(AIRPGTheme.PixelScale.text == 4)
        #expect(AIRPGTheme.PixelScale.icon == 3)
    }
}
