# Design: visual direction for "Tiny Brain" (AI RPG)

Owner: RPG Design agent. Everything in this folder is **original** art, drawn as
character grids in `tools/art.py` and exported with nearest-neighbour scaling.
Working title: **Tiny Brain**. The robot is **Pip**. (Produto may rename; the logo
is just pixel-font text, so a rename is a one-line change.)

## 1. Mood board (in words)

| Pillar | What it means on screen |
|---|---|
| **Cosy dusk garden** | Purple dusk sky over a little garden at sunset; warm cream ground. Calm, bedtime-story feel. |
| **Pip is the hero** | A small teal robot with a screen face and a glowing antenna bulb. Its face changes with what the network is doing. |
| **The brain glows** | Neurons are little yellow lamps; connections are visible "wires". Learning is something you *watch*. |
| **Chunky and readable** | Big pixels (4 pt grid), thick ink outlines, few colours, lots of breathing room. |
| **Gentle humour** | The "oops meter" (loss), a confused face, a rotten berry with a fly. Mistakes are funny, never punishing. |

Quality/feel references (looked at for **feel only**; no art, names, layout or story copied):
- The Swift Student Challenge winners Apple features each year: short guided stories,
  one strong idea, polished micro-interactions ([Apple Newsroom 2026](https://www.apple.com/newsroom/2026/05/ai-meets-accessibility-in-this-years-swift-student-challenge/)).
- "Yummy Spellbook" (named in VISION.md): charm, guided story, clear learning beats.
- Cosy pixel-art garden/robot games on itch.io, for mood: e.g. [cozy + pixel-art tag](https://itch.io/games/top-rated/tag-cozy/tag-pixel-art), [Galactic Garden](https://jlobo-dev.itch.io/galactic-garden).

## 2. Files

| Path | What |
|---|---|
| `palette.png` | The 23 colours (only these, ever). |
| `sprites/*.png` | Each sprite at 8x. `_sheet.png` = all sprites. |
| `screens/01-title.png` | **Reference for the title screen** (iPhone Air, 420x912 pt, exported at 3x). |
| `screens/00-components.png` | Buttons (normal/pressed/disabled/secondary), dialogue panel, oops meter, weight legend, fruit, robot moods. |
| `screens/99-simulator-check.png` | The Swift tokens actually rendered on the simulator (sanity check, not a layout reference). |
| `tokens/*.swift` | **Drop-in Swift for the Dev** (see section 4). |
| `tools/art.py` | Source of truth: palette, sprite grids, 5x7 pixel font. |
| `tools/build_assets.py` | Regenerates every PNG + `PixelSprites.swift`, `PixelFont.swift`, `AIRPGPalette.swift`. Run `python3 -I design/tools/build_assets.py` from the repo root. |

## 3. Rules (what Design will check on every PR)

1. **Palette only.** Use `AIRPGTheme.Colors` (semantic) or `AIRPGTheme.Palette`. No system colours, no new hex.
2. **4 pt grid.** Sizes, paddings and sprite scales are multiples of 4 pt (`AIRPGTheme.Spacing`, `PixelScale`).
3. **Crisp pixels.** Sprites only through `PixelSpriteView` / `PixelText`. Never scale a sprite by a non-integer
   factor, never blur, no rounded corners (use `PixelNotchShape`), no soft shadows.
4. **Sky = flat bands, not smooth gradients** in the final scenes (dusk -> lavender -> cream, with a 4 px checker
   dither between bands, as in `01-title.png`). The simulator check used a gradient only for speed.
5. **Two type families only.** `PixelText` (pixel font) for logo, scene titles, button labels, short shouts.
   Everything that is a sentence uses `AIRPGTheme.Typography` (SF Rounded, Dynamic Type).
6. **Never colour alone** (VISION accessibility rule):
   - positive weight = **solid** line, negative = **dashed**, strength = **thickness**;
   - rotten berry = brown **+ mould spots**, ripe = red **+ white shine**;
   - oops meter = segments **+ a % number + label**;
   - ripe goes in the **basket**, rotten in the **compost bin** (shape tells, not only colour).
7. **Pip's face tells the story.** `pipIdle` (waiting), `pipThinking` (training / guessing),
   `pipHappy` (right answer, loss went down), `pipConfused` (wrong answer), `pipSleeping` (before waking up, intro).
8. Motion: snappy and stepped (`AIRPGTheme.Motion`), idle bob = 1 art pixel. Respect Reduce Motion.
9. VoiceOver: sprites are decorative by default; give Pip and fruit an `accessibilityLabel` when they carry meaning.

## 4. How the Dev uses it

Copy the whole `design/tokens/` folder into the `AI RPG/` app target (folders are synchronized, just copy).
It compiles on its own (checked with `swiftc -typecheck`, Swift 6, iOS 27 simulator SDK).

```swift
PixelText("Tiny", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,
          pixelSize: AIRPGTheme.PixelScale.logo)
PixelSpriteView(sprite: .pipHappy, pixelSize: AIRPGTheme.PixelScale.hero)
PixelSpriteView(sprite: .berryRipe, recolor: ["R": someColor])   // tint by ripeness
Button { } label: { PixelText("Start") }.buttonStyle(PixelButtonStyle())
Text("Hmm... show me more berries!").font(AIRPGTheme.Typography.body).pixelPanel()
OopsMeter(value: loss)   // 0...1
```

When the art changes, Design re-runs `build_assets.py` and pushes; the Dev re-copies `design/tokens/`.

## 5. Title screen reference (`screens/01-title.png`), top to bottom

- Sky bands: dusk (top 40 art px = 160 pt), lavender, cream from ~488 pt; a few `star` sprites and single glow pixels.
- Logo "TINY" / "BRAIN": `PixelText`, `PixelScale.logo` (8 pt), glow / glowLight fill, 1-art-px ink shadow, centred.
- Subtitle "Teach a little robot to think.": `Typography.headline`, ink.
- Floating mini network (2-3-1) above Pip: neurons at `Network.neuronScale`, gently pulsing; one neuron off (stone).
- Pip `pipHappy` at `PixelScale.hero`, standing on the grass line, idle bob.
- Ground: 3 art px grass lip (leaf + leafDark), sand soil with paper speckles; basket with ripe berries (left),
  compost bin with a rotten berry (right), two sprouts.
- START: `PixelButtonStyle(.primary)`, ~216 pt wide, centred, on the ground; caption below in `Typography.callout`.
- iPad: same composition, content capped at `Layout.maxContentWidth`, sky and ground fill the full width.
