//
//  PixelSpriteTests.swift
//  AI RPGTests
//
//  Spec 002 · Visual foundation + title screen. Acceptance criteria 1–5.
//  Written blind from docs/specs/002-visual-foundation-title.md.
//

import Testing
@testable import AI_RPG

@MainActor
@Suite("Spec 002 · PixelColor and PixelSprite")
struct PixelSpriteTests {

    private let colorA = PixelColor(red: 10, green: 20, blue: 30)
    private let colorB = PixelColor(red: 200, green: 100, blue: 50)

    @Test("AC1: PixelColor(hex:) splits 0xRRGGBB")
    func hexInit() {
        let orange = PixelColor(hex: 0xFF8800)
        #expect(orange.red == 255)
        #expect(orange.green == 136)
        #expect(orange.blue == 0)

        let black = PixelColor(hex: 0x000000)
        #expect(black.red == 0 && black.green == 0 && black.blue == 0)

        let white = PixelColor(hex: 0xFFFFFF)
        #expect(white == PixelColor(red: 255, green: 255, blue: 255))

        let mixed = PixelColor(hex: 0x12AB3C)
        #expect(mixed == PixelColor(red: 0x12, green: 0xAB, blue: 0x3C))
    }

    @Test("PixelColor is Hashable by components")
    func colorHashable() {
        let set: Set<PixelColor> = [PixelColor(hex: 0x102030), PixelColor(red: 16, green: 32, blue: 48)]
        #expect(set.count == 1)
        #expect(PixelColor(hex: 0x102030) != PixelColor(hex: 0x102031))
    }

    @Test("AC2: size, per-pixel colours and colourCount")
    func spriteBasics() {
        let sprite = PixelSprite(rows: ["ab.", ".ba"], palette: ["a": colorA, "b": colorB])
        #expect(sprite.width == 3)
        #expect(sprite.height == 2)
        #expect(sprite.color(x: 0, y: 0) == colorA)
        #expect(sprite.color(x: 1, y: 0) == colorB)
        #expect(sprite.color(x: 2, y: 0) == nil)
        #expect(sprite.color(x: 0, y: 1) == nil)
        #expect(sprite.color(x: 1, y: 1) == colorB)
        #expect(sprite.color(x: 2, y: 1) == colorA)
        #expect(sprite.colorCount == 2)
    }

    @Test("AC2: (0, 0) is top-left; y grows downwards")
    func orientation() {
        let sprite = PixelSprite(rows: ["a..", "...", "..b"], palette: ["a": colorA, "b": colorB])
        #expect(sprite.width == 3 && sprite.height == 3)
        #expect(sprite.color(x: 0, y: 0) == colorA)
        #expect(sprite.color(x: 2, y: 2) == colorB)
        #expect(sprite.color(x: 2, y: 0) == nil)
        #expect(sprite.color(x: 0, y: 2) == nil)
    }

    @Test("colourCount counts distinct colours, not palette keys or pixels")
    func colorCountDistinct() {
        // Two keys mapping to the same colour count once; unused palette keys do not count.
        let sprite = PixelSprite(rows: ["aaab", "bbcc"],
                                 palette: ["a": colorA, "b": colorB, "c": colorA, "z": PixelColor(hex: 0x00FF00)])
        #expect(sprite.colorCount == 2)

        let empty = PixelSprite(rows: ["..", ".."], palette: [:])
        #expect(empty.colorCount == 0)
        #expect(empty.color(x: 1, y: 1) == nil)
    }

    @Test("AC3: spaces are transparent like dots")
    func spacesTransparent() {
        let withSpaces = PixelSprite(rows: ["a b", " a "], palette: ["a": colorA, "b": colorB])
        #expect(withSpaces.width == 3)
        #expect(withSpaces.height == 2)
        #expect(withSpaces.color(x: 1, y: 0) == nil)
        #expect(withSpaces.color(x: 0, y: 1) == nil)
        #expect(withSpaces.color(x: 2, y: 1) == nil)
        #expect(withSpaces.color(x: 1, y: 1) == colorA)

        let withDots = PixelSprite(rows: ["a.b", ".a."], palette: ["a": colorA, "b": colorB])
        for y in 0..<2 {
            for x in 0..<3 {
                #expect(withSpaces.color(x: x, y: y) == withDots.color(x: x, y: y))
            }
        }
    }

    @Test("AC4: same rows and palette give equal sprites")
    func equality() {
        let a = PixelSprite(rows: ["ab.", ".ba"], palette: ["a": colorA, "b": colorB])
        let b = PixelSprite(rows: ["ab.", ".ba"], palette: ["a": colorA, "b": colorB])
        let c = PixelSprite(rows: ["ba.", ".ab"], palette: ["a": colorA, "b": colorB])
        #expect(a == b)
        #expect(a != c)
    }

    @Test("AC5: Wally sprite size, colours and transparency")
    func wallySprite() {
        let wally = PixelArt.wally
        #expect((16...32).contains(wally.width))
        #expect((16...32).contains(wally.height))
        #expect(wally.colorCount >= 4)

        var transparent = 0
        var opaque = 0
        for y in 0..<wally.height {
            for x in 0..<wally.width {
                if wally.color(x: x, y: y) == nil { transparent += 1 } else { opaque += 1 }
            }
        }
        #expect(transparent >= 1)
        #expect(opaque >= 1)
    }

    @Test("AC5: blink frame has the same size as Wally and differs from it")
    func wallyBlink() {
        #expect(PixelArt.wallyBlink.width == PixelArt.wally.width)
        #expect(PixelArt.wallyBlink.height == PixelArt.wally.height)
        #expect(PixelArt.wallyBlink != PixelArt.wally)

        var differing = 0
        for y in 0..<PixelArt.wally.height {
            for x in 0..<PixelArt.wally.width
            where PixelArt.wally.color(x: x, y: y) != PixelArt.wallyBlink.color(x: x, y: y) {
                differing += 1
            }
        }
        #expect(differing >= 1)
    }

    @Test("Sprites are usable off the main actor (nonisolated + Sendable)")
    func offMainActor() async {
        let width = await Task.detached { PixelArt.wally.width }.value
        #expect(width == PixelArt.wally.width)
    }
}
