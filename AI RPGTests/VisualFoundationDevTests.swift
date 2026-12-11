import Testing
@testable import AI_RPG

/// Developer smoke tests for spec 002 (QA owns the full blind suite).
@MainActor
struct VisualFoundationDevTests {
    @Test func pixelColorHex() {
        let c = PixelColor(hex: 0xFF8800)
        #expect(c.red == 255 && c.green == 136 && c.blue == 0)
        #expect(PixelColor(hex: 0) == PixelColor(red: 0, green: 0, blue: 0))
    }

    @Test func spriteGrid() {
        let a = PixelColor(hex: 0x112233), b = PixelColor(hex: 0x445566)
        let s = PixelSprite(rows: ["ab.", " ba"], palette: ["a": a, "b": b])
        #expect(s.width == 3 && s.height == 2)
        #expect(s.color(x: 0, y: 0) == a)
        #expect(s.color(x: 1, y: 0) == b)
        #expect(s.color(x: 2, y: 0) == nil)
        #expect(s.color(x: 0, y: 1) == nil)
        #expect(s.color(x: 2, y: 1) == a)
        #expect(s.colorCount == 2)
        #expect(s == PixelSprite(rows: ["ab.", " ba"], palette: ["a": a, "b": b]))
    }

    @Test func pipArt() {
        let pip = PixelArt.pip
        #expect((16...32).contains(pip.width) && (16...32).contains(pip.height))
        #expect(pip.colorCount >= 4)
        #expect(PixelArt.pipBlink.width == pip.width && PixelArt.pipBlink.height == pip.height)
        #expect(PixelArt.pipBlink != pip)
    }

    @Test func flow() {
        let flow = GameFlow()
        #expect(flow.stage == .title)
        for expected in [GameStage.teach, .train, .test, .wrapUp, .wrapUp] {
            flow.advance()
            #expect(flow.stage == expected)
        }
        flow.restart()
        #expect(flow.stage == .title)
        #expect(GameFlow(stage: .train).stage == .train)
    }
}

struct PipBobDevTests {
    @Test func repeatingRowStretchesLegsKeepingFeet() {
        let s = PixelArt.pip
        let row = PipIdleView.legRow(of: s)
        let t = s.repeatingRow(row)
        #expect(t.height == s.height + 1)
        #expect(t.width == s.width)
        for x in 0..<s.width {
            #expect(t.color(x: x, y: t.height - 1) == s.color(x: x, y: s.height - 1))
            #expect(t.color(x: x, y: row) == s.color(x: x, y: row))
            #expect(t.color(x: x, y: row + 1) == s.color(x: x, y: row))
            #expect(t.color(x: x, y: 0) == s.color(x: x, y: 0))
        }
    }
}
