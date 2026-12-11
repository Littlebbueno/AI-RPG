# 002 · Visual foundation + title screen

Issue: #2 · MVP item 1

## Context
The game is a cute pixel-art story about **Pip**, a tiny robot whose brain is a real
neural network (see spec 001). Game name: **"Pip Learns"**, subtitle
**"Teach a tiny robot brain"**. This spec sets up the visual building blocks every
scene reuses (pixel sprites drawn in code, design tokens, game stage flow) and the
first screen the player sees.

Design owns the look: palette, tokens and the reference art in `design/`. The Dev
copies Design's Swift tokens file (`design/DesignTokens.swift` or whatever Design
names in `design/README.md`) into `AI RPG/Design/` and uses it for all colours,
fonts and spacing. Colours, exact art and layout are checked by Design's visual
review, not by QA tests.

## User story
As a player, when I open the app I see a charming pixel-art title screen with Pip
idling, and one clear **Start** button that takes me into the story.

## Contract

### Pixel sprites (core, unit-testable, in `AI RPG/Core/`)
Declare these `nonisolated` and `Sendable` (the project defaults to MainActor).

```swift
nonisolated struct PixelColor: Hashable, Sendable {
    let red: UInt8, green: UInt8, blue: UInt8
    init(red: UInt8, green: UInt8, blue: UInt8)
    /// 0xRRGGBB, e.g. PixelColor(hex: 0xFF8800) → red 255, green 136, blue 0
    init(hex: UInt32)
}

nonisolated struct PixelSprite: Equatable, Sendable {
    let width: Int
    let height: Int
    /// One String per row, top to bottom; one Character per pixel.
    /// "." (and " ") is transparent; every other character must be a key of `palette`.
    /// All rows must have the same length (precondition otherwise; not tested).
    init(rows: [String], palette: [Character: PixelColor])
    /// nil for transparent pixels. (0, 0) is the top-left pixel.
    func color(x: Int, y: Int) -> PixelColor?
    /// Distinct non-transparent colours used.
    var colorCount: Int { get }
}

/// The game's sprite library (art provided by Design, transcribed as rows).
nonisolated enum PixelArt {
    static let pip: PixelSprite        // Pip idle, frame 1
    static let pipBlink: PixelSprite   // Pip idle, frame 2 (eyes closed), same size as `pip`
}
```

- `PixelSpriteView(sprite: PixelSprite, pixelSize: CGFloat)` (SwiftUI, in `AI RPG/Design/`
  or `AI RPG/Views/`): draws the grid with hard square pixels (nearest-neighbour look,
  for example `Canvas` filling one rect per pixel), no smoothing, no blur.

### Game stage flow (core, unit-testable)

```swift
nonisolated enum GameStage: Int, CaseIterable, Sendable {
    case title, teach, train, test, wrapUp
}

@Observable @MainActor
final class GameFlow {
    private(set) var stage: GameStage    // starts at .title
    init(stage: GameStage = .title)
    /// Moves to the next stage in declaration order. At .wrapUp it stays at .wrapUp.
    func advance()
    /// Back to .title.
    func restart()
}
```
`ContentView` (or a root view) owns one `GameFlow` and shows the screen for the
current stage. Stages without a real scene yet show a simple placeholder with the
stage name and a "Next" button that calls `advance()` (later specs replace them).

### Accessibility identifiers (UI tests touch these)

| Element | Identifier | Notes |
|---|---|---|
| Title screen container | `title.screen` | |
| Game name text | `title.name` | text exactly `Pip Learns` |
| Subtitle text | `title.subtitle` | text exactly `Teach a tiny robot brain` |
| Pip sprite | `title.pip` | VoiceOver label `Pip, a tiny robot` |
| Start button | `title.start` | label `Start` |
| Placeholder container for stage X | `placeholder.<stage>` | e.g. `placeholder.teach` |
| Placeholder "Next" button | `placeholder.next` | label `Next` |

## Acceptance criteria
1. `PixelColor(hex: 0xFF8800)` has red 255, green 136, blue 0; `PixelColor(hex: 0x000000)` is all 0.
2. `PixelSprite(rows: ["ab.", ".ba"], palette: ["a": A, "b": B])` has width 3, height 2;
   `color(x: 0, y: 0) == A`, `color(x: 1, y: 0) == B`, `color(x: 2, y: 0) == nil`,
   `color(x: 0, y: 1) == nil`, `color(x: 2, y: 1) == A`; `colorCount == 2`.
3. Spaces are transparent like dots.
4. Two sprites built from the same rows and palette are `==`.
5. `PixelArt.pip` is between 16 and 32 pixels wide and high, uses at least 4 colours,
   and has at least one transparent pixel. `PixelArt.pipBlink` has the same width and
   height as `pip` and is `!=` to it.
6. `GameFlow()` starts at `.title`. Calling `advance()` four times visits `.teach`,
   `.train`, `.test`, `.wrapUp` in order; a fifth call stays at `.wrapUp`.
7. `restart()` from any stage returns to `.title`. `GameFlow(stage: .train).stage == .train`.
8. On launch the app shows `title.screen` with `title.name` ("Pip Learns"),
   `title.subtitle` ("Teach a tiny robot brain"), `title.pip` and `title.start`, all visible.
9. `title.pip` has accessibility label "Pip, a tiny robot"; `title.start` has label "Start".
10. Tapping `title.start` hides `title.screen` and shows the screen for `.teach`
    (until spec 003 lands, that is `placeholder.teach`).
11. On a placeholder screen, tapping `placeholder.next` shows the next stage's
    placeholder (e.g. `placeholder.teach` → `placeholder.train`).
12. The title screen works in portrait on iPhone and iPad with no clipped text at the
    default text size; the subtitle uses Dynamic Type.
13. Pip idles (blinks between `pip` and `pipBlink` every few seconds). With
    Reduce Motion on, Pip does not animate.
14. Pixel art is crisp: sprites are drawn with `PixelSpriteView`, never as scaled
    bitmap images with smoothing. (Checked in visual review.)
15. Colours, fonts and spacing come from Design's tokens file; no hard-coded colour
    literals in views outside the tokens file and `PixelArt` palettes. (Checked in code
    and visual review.)

## Out of scope
Teach/Train/Test scenes (specs 003 to 005), sound, haptics, app icon polish,
landscape layout, settings, persistence.
