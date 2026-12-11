//
//  WallyTomatoRenameTests.swift
//  AI RPGTests
//
//  Spec 010 · Rename Pip → Wally and apples → tomatoes. Acceptance criteria 2, 6 and 7.
//  Written blind from docs/specs/010-wally-and-tomatoes.md. AC1 (old names gone) is
//  enforced by the compiler: the other suites only use the new names. AC3–5 are the
//  renamed Teaching/Exam/NextWord tests.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 010 · Tomato and Wally names")
struct WallyTomatoRenameTests {

    @Test("AC2: Tomato spoken description and ripeness")
    func tomatoDescription() {
        #expect(Tomato(id: 0, redness: 0.9, size: 0.9).spokenDescription == "Tomato: red, big, no holes")
        #expect(Tomato(id: 0, redness: 0.1, size: 0.1).spokenDescription == "Tomato: green, small, no holes")
        #expect(Tomato(id: 0, redness: 0.5, size: 0.5).spokenDescription == "Tomato: orange, medium, no holes")
    }

    @Test("AC2: isRipe is redness + size > 1.0")
    func tomatoRipeRule() {
        #expect(Tomato(id: 1, redness: 0.9, size: 0.9).isRipe)
        #expect(Tomato(id: 2, redness: 0.1, size: 0.1).isRipe == false)
        #expect(Tomato(id: 3, redness: 0.5, size: 0.51).isRipe)
        #expect(Tomato(id: 4, redness: 0.5, size: 0.5).isRipe == false)   // 1.0 is not > 1.0
        #expect(Tomato(id: 5, redness: 0.2, size: 0.7).isRipe == false)
    }

    @Test("AC6: PixelArt.tomato(redness:) picks the sprite by redness bucket")
    func tomatoBuckets() {
        #expect(PixelArt.tomato(redness: 0.0) == PixelArt.tomatoGreen)
        #expect(PixelArt.tomato(redness: 0.32) == PixelArt.tomatoGreen)
        #expect(PixelArt.tomato(redness: 1.0 / 3.0) == PixelArt.tomatoOrange)
        #expect(PixelArt.tomato(redness: 0.5) == PixelArt.tomatoOrange)
        #expect(PixelArt.tomato(redness: 0.66) == PixelArt.tomatoOrange)
        #expect(PixelArt.tomato(redness: 2.0 / 3.0) == PixelArt.tomatoRed)
        #expect(PixelArt.tomato(redness: 1.0) == PixelArt.tomatoRed)
    }

    @Test("AC6: tomato sprites have the old apple size (12 × 12) and differ from each other")
    func tomatoSprites() {
        let sprites = [PixelArt.tomatoGreen, PixelArt.tomatoOrange, PixelArt.tomatoRed]
        for sprite in sprites {
            #expect(sprite.width == 12)
            #expect(sprite.height == 12)
        }
        #expect(PixelArt.tomatoGreen != PixelArt.tomatoOrange)
        #expect(PixelArt.tomatoOrange != PixelArt.tomatoRed)
        #expect(PixelArt.tomatoGreen != PixelArt.tomatoRed)
    }

    @Test("AC7: PixelArt.all has the wally and tomato names and none with pip or apple")
    func spriteNames() {
        let names = PixelArt.all.map(\.name)
        for expected in ["wally", "wallyHappy", "wallyThinking", "wallyConfused", "wallySleeping", "wallyBlink",
                         "tomatoRed", "tomatoOrange", "tomatoGreen",
                         "tomatoRedFew", "tomatoOrangeFew", "tomatoGreenFew",
                         "tomatoRedMany", "tomatoOrangeMany", "tomatoGreenMany", "holesIcon"] {
            #expect(names.contains(expected), "PixelArt.all misses \(expected)")
        }
        for name in names {
            #expect(!name.lowercased().contains("pip"), "old name left in PixelArt.all: \(name)")
            #expect(!name.lowercased().contains("apple"), "old name left in PixelArt.all: \(name)")
        }
        #expect(Set(names).count == names.count, "duplicate names in PixelArt.all")
    }

    // MARK: Spec 011 AC10

    private var allNine: [PixelSprite] {
        [PixelArt.tomatoRed, PixelArt.tomatoOrange, PixelArt.tomatoGreen,
         PixelArt.tomatoRedFew, PixelArt.tomatoOrangeFew, PixelArt.tomatoGreenFew,
         PixelArt.tomatoRedMany, PixelArt.tomatoOrangeMany, PixelArt.tomatoGreenMany]
    }

    @Test("Spec 011 AC10: holes 0, 0.5 and 0.9 give three different sprites per colour")
    func holesSpritesPerColour() {
        for redness in [0.1, 0.5, 0.9] {
            let clean = PixelArt.tomato(redness: redness, holes: 0)
            let few = PixelArt.tomato(redness: redness, holes: 0.5)
            let many = PixelArt.tomato(redness: redness, holes: 0.9)
            #expect(clean != few)
            #expect(few != many)
            #expect(clean != many)
        }
        #expect(PixelArt.tomato(redness: 0.9, holes: 0.5) == PixelArt.tomatoRedFew)
        #expect(PixelArt.tomato(redness: 0.5, holes: 0.5) == PixelArt.tomatoOrangeFew)
        #expect(PixelArt.tomato(redness: 0.1, holes: 0.5) == PixelArt.tomatoGreenFew)
        #expect(PixelArt.tomato(redness: 0.9, holes: 0.9) == PixelArt.tomatoRedMany)
        #expect(PixelArt.tomato(redness: 0.5, holes: 0.9) == PixelArt.tomatoOrangeMany)
        #expect(PixelArt.tomato(redness: 0.1, holes: 0.9) == PixelArt.tomatoGreenMany)
    }

    @Test("Spec 011 AC10: holes below 1/3 return the clean sprite, same as tomato(redness:)")
    func holesBelowLimitIsClean() {
        for redness in [0.1, 0.5, 0.9] {
            for holes in [0.0, 0.2, 0.32] {
                #expect(PixelArt.tomato(redness: redness, holes: holes) == PixelArt.tomato(redness: redness))
            }
        }
        #expect(PixelArt.tomato(redness: 0.9) == PixelArt.tomatoRed)
    }

    @Test("Spec 011 AC10: the nine tomato sprites share a size and all differ")
    func nineSprites() {
        let sprites = allNine
        for sprite in sprites {
            #expect(sprite.width == sprites[0].width)
            #expect(sprite.height == sprites[0].height)
        }
        for i in sprites.indices {
            for j in sprites.indices where j > i {
                #expect(sprites[i] != sprites[j], "sprites \(i) and \(j) are equal")
            }
        }
    }
}
