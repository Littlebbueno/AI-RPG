//
//  AppleDamageArtTests.swift
//  AI RPGTests
//
//  Spec 013 (round 5) · apple art by damage and the fixed apple scale. AC8–9.
//  Written blind from docs/specs/013-apple-damage-replaces-size.md.
//

import Testing
import CoreGraphics
@testable import AI_RPG

@MainActor
@Suite("Spec 013 · PixelArt.apple(redness:damage:)")
struct AppleDamageArtTests {

    @Test("AC8: the nine sprites are picked by colour and damage level")
    func picksSprites() {
        #expect(PixelArt.apple(redness: 0.9, damage: 0.0) == PixelArt.appleRed)
        #expect(PixelArt.apple(redness: 0.9, damage: 0.5) == PixelArt.appleRedFew)
        #expect(PixelArt.apple(redness: 0.9, damage: 0.9) == PixelArt.appleRedMany)
        #expect(PixelArt.apple(redness: 0.5, damage: 0.0) == PixelArt.appleOrange)
        #expect(PixelArt.apple(redness: 0.5, damage: 0.5) == PixelArt.appleOrangeFew)
        #expect(PixelArt.apple(redness: 0.5, damage: 0.9) == PixelArt.appleOrangeMany)
        #expect(PixelArt.apple(redness: 0.1, damage: 0.0) == PixelArt.appleGreen)
        #expect(PixelArt.apple(redness: 0.1, damage: 0.5) == PixelArt.appleGreenFew)
        #expect(PixelArt.apple(redness: 0.1, damage: 0.9) == PixelArt.appleGreenMany)
    }

    @Test("AC8: the damage buckets follow the spoken words")
    func bucketsFollowWords() {
        #expect(PixelArt.apple(redness: 0.9, damage: 0.333) == PixelArt.appleRed)
        #expect(PixelArt.apple(redness: 0.9, damage: 0.334) == PixelArt.appleRedFew)
        #expect(PixelArt.apple(redness: 0.9, damage: 0.666) == PixelArt.appleRedFew)
        #expect(PixelArt.apple(redness: 0.9, damage: 0.667) == PixelArt.appleRedMany)
    }

    @Test("AC8: apple(redness:) still means undamaged")
    func undamagedOverload() {
        #expect(PixelArt.apple(redness: 0.9) == PixelArt.appleRed)
        #expect(PixelArt.apple(redness: 0.5) == PixelArt.appleOrange)
        #expect(PixelArt.apple(redness: 0.1) == PixelArt.appleGreen)
    }

    @Test("AC8: the six new sprites are 12 x 12 and all nine differ")
    func newSpritesAreDistinct() {
        let all = [
            PixelArt.appleRed, PixelArt.appleOrange, PixelArt.appleGreen,
            PixelArt.appleRedFew, PixelArt.appleOrangeFew, PixelArt.appleGreenFew,
            PixelArt.appleRedMany, PixelArt.appleOrangeMany, PixelArt.appleGreenMany,
        ]
        for sprite in all {
            #expect(sprite.width == 12)
            #expect(sprite.height == 12)
        }
        for i in all.indices {
            for j in all.indices where j > i {
                #expect(all[i] != all[j], "sprites \(i) and \(j) are equal")
            }
        }
    }
}

@MainActor
@Suite("Spec 013 · AppleScale")
struct AppleScaleTests {

    @Test("AC9: four integer constants, in the stated order, all at least 2")
    func constants() {
        let teach = AIRPGTheme.AppleScale.teach
        let card = AIRPGTheme.AppleScale.card
        let mini = AIRPGTheme.AppleScale.miniCard
        let example = AIRPGTheme.AppleScale.example
        for value in [teach, card, mini, example] {
            #expect(value == value.rounded(), "scale \(value) is not an integer")
        }
        #expect(teach >= card)
        #expect(card >= mini)
        #expect(mini >= example)
        #expect(example >= 2)
    }
}
