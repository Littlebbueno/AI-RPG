# Design: visual direction for "Wally Learns" (AI RPG)

Owner: RPG Design agent. Everything in this folder is **original** art, drawn as
character grids in `tools/art.py` and exported with nearest-neighbour scaling.
Game name (Produto, spec 002): **Wally Learns**, subtitle **"Teach a tiny robot brain"**.
The robot is **Wally** (was Pip; same drawing). Tomato colour keys: `tomatoGreen`, `tomatoOrange`, `tomatoRed`, 12x12 like the old apples, green star calyx on all three; besides colour, green is matte with pale streaks and orange keeps green shoulders. The task (spec 003): sort **tomatoes** into **Ripe** (basket) or **Not yet** (crate).

## 1. Mood board (in words)

| Pillar | What it means on screen |
|---|---|
| **Cosy dusk garden** | Purple dusk sky over a little garden at sunset; warm cream ground. Calm, bedtime-story feel. |
| **Wally is the hero** | A small teal robot with a screen face and a glowing antenna bulb. Its face changes with what the network is doing. |
| **The brain glows** | Neurons are little yellow lamps; connections are visible "wires". Learning is something you *watch*. |
| **Chunky and readable** | Big pixels (4 pt grid), thick ink outlines, few colours, lots of breathing room. |
| **Gentle humour** | The "oops meter" (loss), a confused face. Mistakes are funny, never punishing. |

Quality/feel references (looked at for **feel only**; no art, names, layout or story copied):
- The Swift Student Challenge winners Tomato features each year: short guided stories,
  one strong idea, polished micro-interactions ([Tomato Newsroom 2026](https://www.tomato.com/newsroom/2026/05/ai-meets-accessibility-in-this-years-swift-student-challenge/)).
- "Yummy Spellbook" (named in VISION.md): charm, guided story, clear learning beats.
- Cosy pixel-art garden/robot games on itch.io, for mood: e.g. [cozy + pixel-art tag](https://itch.io/games/top-rated/tag-cozy/tag-pixel-art), [Galactic Garden](https://jlobo-dev.itch.io/galactic-garden).

## 2. Files

| Path | What |
|---|---|
| `palette.png` | The 23 colours (only these, ever). |
| `sprites/*.png` | Each sprite at 8x. `_sheet.png` = all sprites. |
| `screens/01-title.png` | **Reference for spec 002, title screen** (iPhone Air, 420x912 pt, exported at 3x). |
| `screens/03-teach-intro.png`, `03-teach-sorting.png` | **Reference for spec 003, Teach scene**: intro (baskets disabled, Next) and sorting (7 of 12, Train enabled). |
| `screens/04-train-start.png`, `04-train-running.png`, `04-train-trained.png` | Train scene reference (spec 004): before a round, mid-round, round done. |
| `screens/05-test-start.png`, `05-test-revealed.png`, `05-test-baddata.png` | Test scene reference (spec 005). |
| `screens/06-wrap-line1.png`, `06-wrap-words.png`, `06-wrap-picked.png`, `06-wrap-end.png` | Wrap-up reference (spec 005). |
| `screens/07-bubble-*.png` | **Spec 006 (current layout)**: Wally's dialogue bar at the bottom in Teach, Train, Test and Wrap-up (12 states). Supersedes the *layout* of 03–06; content and colours of 03–06 still apply. |
| `screens/08-oops-*.png`, `09-brain-*.png` | **Specs 007 + 008 (current Train layout)**: labelled brain + legend + "?", Oops panel with caption + "?", the help sequences with highlights. Supersedes `07-bubble-train-*`. |
| `icon/` | **App icon (spec 014, tomato-brain; replaces the 009 apple)**: `sketch-1..3.png` + `previews.png` (60 px), the finals `AppIcon.png`, `AppIcon-Dark.png`, `AppIcon-Tinted.png` (1024, opaque RGB) + `final-preview-60.png`. Drawn by `tools/icon.py`. |
| `screens/00-components.png` | Buttons (normal/pressed/disabled/secondary), dialogue panel, oops meter, weight legend, fruit, robot moods. |
| `tokens/*.swift` | **Drop-in Swift for the Dev** (see section 4). |
| `tools/art.py` | Source of truth: palette, sprite grids, 5x7 pixel font. |
| `tools/build_assets.py` | Regenerates every PNG + `PixelArt.swift`, `PixelFont.swift`, `AIRPGPalette.swift`. Run `python3 -I design/tools/build_assets.py` from the repo root. |

## 3. Rules (what Design will check on every PR)

1. **Palette only.** Use `AIRPGTheme.Colors` (semantic) or `AIRPGTheme.Palette`. No system colours, no new hex.
2. **4 pt grid.** Sizes, paddings and sprite scales are multiples of 4 pt (`AIRPGTheme.Spacing`, `PixelScale`).
3. **Crisp pixels.** Sprites only through `PixelSpriteView` / `PixelText`. Never scale a sprite by a non-integer
   factor, never blur, no rounded corners (use `PixelNotchShape`), no soft shadows.
4. **Sky = flat bands, not smooth gradients** in the final scenes (dusk -> lavender -> cream, with a 4 px checker
   dither between bands, as in `01-title.png`).
5. **Two type families only.** `PixelText` (pixel font) for logo, scene titles, button labels, short shouts.
   Everything that is a sentence uses `AIRPGTheme.Typography` (SF Rounded, Dynamic Type).
6. **Never colour alone** (VISION accessibility rule):
   - positive weight = **solid** line, negative = **dashed**, strength = **thickness**;
   - tomato redness = sprite colour (green / orange / red, same buckets as `spokenDescription`) + green is matte (no shine), **and** VoiceOver
     words; tomato size = integer sprite scale (`AIRPGTheme.TomatoScale`);
   - oops meter = segments **+ a % number + label**;
   - "Ripe" = wicker **basket**, "Not yet" = wooden **crate** (shape + label tell, not only colour).
7. **Wally's face tells the story.** `wally` (idle, blinks with `wallyBlink`), `wallyThinking` (training / guessing),
   `wallyHappy` (right answer, loss went down), `wallyConfused` (wrong answer), `wallySleeping` (before waking up, intro).
8. Motion: snappy and stepped (`AIRPGTheme.Motion`), idle bob = 1 art pixel. Respect Reduce Motion.
9. VoiceOver: sprites are decorative by default; give Wally and fruit an `accessibilityLabel` when they carry meaning.

## 4. How the Dev uses it

| File | Goes to | Notes |
|---|---|---|
| `tokens/AIRPGTheme.swift` | `AI RPG/Design/` | spacing, pixel scales, type, motion, semantic colours, tomato scale |
| `tokens/AIRPGPalette.swift` | `AI RPG/Design/` | generated; `AIRPGTheme.Palette` (SwiftUI `Color`) |
| `tokens/PixelFont.swift` | `AI RPG/Design/` | `PixelText` (pixel font, VoiceOver/UI tests see a plain `Text` with the original string) |
| `tokens/PixelComponents.swift` | `AI RPG/Design/` | `PixelNotchShape`, `.pixelPanel()`, `PixelButtonStyle`, `OopsMeter` |
| `tokens/PixelArt.swift` | `AI RPG/Core/` | generated; `PixelArt.wally`, `.wallyBlink`, moods, tomatoes, baskets... built on **your** spec 002 `PixelColor` / `PixelSprite` |

`PixelColor`, `PixelSprite` and `PixelSpriteView(sprite:pixelSize:)` are **yours** (spec 002 contract).
The tokens compile together with a stand-in of those types (checked with `swiftc -typecheck`,
Swift 5 and 6, `-default-isolation MainActor`, iOS 27 simulator SDK). All token types are `nonisolated`.

```swift
PixelText("Wally", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,
          pixelSize: AIRPGTheme.PixelScale.logo)
PixelSpriteView(sprite: PixelArt.wally, pixelSize: AIRPGTheme.PixelScale.hero)
PixelSpriteView(sprite: PixelArt.tomato(redness: tomato.redness),
                pixelSize: AIRPGTheme.TomatoScale.forSize(tomato.size))
Button { } label: { PixelText("Start") }.buttonStyle(PixelButtonStyle())
Text("Ripe or not yet?").font(AIRPGTheme.Typography.body).pixelPanel()
OopsMeter(value: loss)   // 0...1
```

When the art changes, Design re-runs `build_assets.py` and pushes; the Dev re-copies the files.

## 5. Title screen reference (`screens/01-title.png`), top to bottom

- Sky bands: dusk (top 40 art px = 160 pt), lavender, cream from ~488 pt; a few `star` sprites and single glow pixels.
- Logo "WALLY" / "LEARNS" (two lines; the accessible text of `title.name` must still be "Wally Learns"): `PixelText`, `PixelScale.logo` (8 pt), glow / glowLight fill, 1-art-px ink shadow, centred.
- Subtitle "Teach a tiny robot brain": `Typography.headline`, ink (Dynamic Type).
- Floating mini network (2-3-1) above Wally: neurons at `Network.neuronScale`, gently pulsing; one neuron off (stone).
- Wally `wally` at `PixelScale.hero`, standing on the grass line; blinks with `wallyBlink`; idle bob (off with Reduce Motion).
- Ground: 3 art px grass lip (leaf + leafDark), sand soil with paper speckles; basket with red tomatoes (left),
  crate with a green tomato (right), two sprouts.
- START: `PixelButtonStyle(.primary)`, ~216 pt wide, centred, on the ground; caption below in `Typography.callout`.
- iPad: same composition, content capped at `Layout.maxContentWidth`, sky and ground fill the full width.

## 6. Teach scene reference (`screens/03-teach-*.png`), top to bottom

- Top band (0 to ~232 pt): lavender sky, grass line with sprouts. Wally at `PixelScale.sprite * 2` (8 pt) on the left,
  `wally` during the intro, `wallyThinking` while sorting, `wallyHappy` for a short beat after each sort (optional).
- Speech bubble (`teach.dialogue`): `.pixelPanel()` with a small tail towards Wally, `Typography.body`, grows with
  Dynamic Type. During the intro a small teal arrow button (`teach.dialogueNext`) sits in its bottom-right corner.
- Middle: the current tomato (`teach.tomato`) on a little wooden stump, `PixelArt.tomato(redness:)` at
  `TomatoScale.forSize(size)`, bottom-aligned to the stump so bigger tomatoes grow upwards.
- Progress: 12 small square pips (sorted = teal centre) + `teach.progress` text in `Typography.callout`.
- Baskets (`teach.ripe`, `teach.notYet`): two big square pixel panels side by side, basket / crate sprite at 8 pt +
  `PixelText` label ("Ripe", "Not yet"). Disabled = lavender fill + dusk border/text. Optional: sorted tomatoes peek out
  of the top (1x sprites), and the tomato hops into the chosen basket (~0.25 s).
- Bottom row: `teach.undo` (secondary, small) + `teach.train` "Train Wally" (primary, wide). Disabled look as above.
- Ground strip at the very bottom (grass + sand).

## 7. Train scene (spec 004): `screens/04-train-start.png`, `04-train-running.png`, `04-train-trained.png`

The three references show a real 2-4-1 net trained in Python with the spec numbers (10 steps per tick, 30 ticks,
lr 2.0), so the thicknesses, marks, oops % and chart are honest examples, not a mock-up. Start = Steps 0;
running = mid-round; trained = round done, with the 4th tomato (index 3) selected to show a dim output for a "not yet" tomato.

Top to bottom, on the same 4 pt grid as Teach:
- **Sky + Wally** (scale 2, feet on the grass line) with a paper speech bubble (`train.dialogue`). Pose:
  `wallyThinking` while a round runs, `wallyHappy` when accuracy is 1, `wally` otherwise.
- **Brain panel** (`train.brain`): `Colors.brainBackground` pixel panel. Inputs labelled "red" and "size" on the left,
  output "ripe?" on the right (`Typography.caption`, `Colors.brainLabel`). Each connection uses
  `BrainVisual.thickness` → 1 / 2 / 3 art px (`Network.lineWidth(forThickness:)` 4 / 8 / 12 pt). Sign by **style**: solid = positive,
  dashed (`Network.negativeDash`) = negative. Colour only supports it: thickness 1 → `weightWeak` (stone) for both
  signs; thicker positive → `weightPositiveOnDark`; thicker negative → `weightNegative`. Neurons show the
  **selected** tomato's activations: `neuronOn` at ≥ 0.35, `neuronOff` below, plus a 1 px `glow` halo at ≥ 0.5.
- **Tomato row** (`train.example.<i>`): 6+ cards, 14×26 art px (56×104 pt) with a 2 art px (8 pt) gap, in example
  order. The tomato sprite (colour bucket from redness) sits on top, with the agreement badge under it:
  `PixelArt.markYes` (✓ on tealLight) or `PixelArt.markNo` (✗ on coral). Shape carries the meaning.
  Normal card = paper/sand panel; **selected** = tealLight/teal panel lifted 1 art px. With more than 6 examples,
  the row scrolls horizontally with the same card size. Never shrink the cards below 44 pt wide.
- **Oops meter** (`train.oops`): `OopsMeter`, 8 segments, coral lit = `round(oopsPercent / 12.5)`, percent on the right.
- **Chart** (`train.chart`): paper panel. Caption "Oops over time" on the top left (`Typography.caption`,
  `textSecondary`) and `Steps: N` on the top right (`train.steps`, `textPrimary`). Coral 2 art px stepped line of
  `lossHistory` (y = min(1, loss / 0.25), the same scale as the meter; x = ticks, one round = full width; after more rounds,
  compress to fit), a sand baseline at 0, and an ink-outlined dot on the latest value.
- **Buttons**: "Train" (`PixelButtonStyle(.primary)`, 40 art px) and "Test Wally" (`.secondary`, 50 art px). While a round
  runs, both use the disabled lavender/dusk look; Test is disabled until Steps > 0.
- Motion: the round animates tick by tick (~100 ms). Lines change thickness/style in steps (no tweening between
  styles), and the meter and chart update on each tick. With Reduce Motion on, jump to the end state.

## 8. Test scene (spec 005): `screens/05-test-start.png`, `05-test-revealed.png`, `05-test-baddata.png`

The guesses and percentages come from the same Python mirror net (the trained Wally from §7, plus an "Unvaried Wally"
trained on `Exam.unvariedExamples`). The pattern matches the spec (6 of 6; Unvaried Wally 3 of 6, wrong on 101, 102 and 105).
The exact % in the app will differ a little.

- **Top**: same sky, Wally and bubble as Train (`test.dialogue`). Pose: `wally` at start; `wallyHappy` after a 6-of-6 reveal
  (`wally` if the score is below 6); `wallyThinking` during the bad-data demo.
- **Start**: a crate with three lavender "?" tiles in the empty stage, and a full-width primary **"Show new tomatoes"**
  button (`test.reveal`). Labels longer than ~12 characters use `Typography.headline` (SF Rounded), not the pixel font.
- **Cards** (`test.card.<i>`): a 3×2 grid, 29×37 art px (116×148 pt) each, with a 3 art px (12 pt) gap, starting under
  the grass line. Paper/sand panel. Tomato stage on top: the sprite is bottom-aligned on a sand divider, its colour bucket
  comes from redness, and its scale is `TomatoScale.forCard(size)` (4 / 5 / 6 pt per sprite px). Under the divider:
  "Ripe" / "Not yet" (`Typography.headline`, ink), "<n>% sure" (`Typography.caption`, `textSecondary`) and the
  `markYes` / `markNo` badge on the bottom right. Right and wrong cards use the same panel: the badge shape
  and the words carry the meaning.
- **Score** (`test.score`): "Wally got N of 6 right", `Typography.headline`, centred under the grid.
- **"What if my examples were bad?"** (`test.badData`): full-width secondary button. After tapping it, it is replaced by:
  "Unvaried Wally got N of 6 right" (`test.badScore`, `Typography.callout`, `textSecondary`) and a row of 6 small cards
  (`test.badCard.<i>`), 14×33 art px (56×132 pt) with a 2 art px gap. Each small card has the tomato at
  `TomatoScale.forMiniCard(size)`, "Ripe"/"Not yet" in `Typography.caption`, and the badge. The % stays in the
  VoiceOver label only, because the card is too narrow for it.
- **Next** (`test.next`): primary, 45 art px, centred at the bottom, after the reveal.

## 9. Wrap-up (spec 005): `screens/06-wrap-line1.png`, `06-wrap-words.png`, `06-wrap-picked.png`, `06-wrap-end.png`

- **Layout**: a tall lavender sky with 4 stars, the grass line at 133 art px, and Wally at scale 3 (hero) standing on it.
  A full-width bubble above Wally (`wrap.dialogue`, `Typography.body`, ink) **hugs its text**; its bottom edge
  stays fixed above Wally's bulb, with a tail pointing down to Wally. The cream area below holds the interaction.
- **Wally poses**: line 1 `wallyHappy`, line 2 `wallyConfused`, line 3 `wallyThinking`, line 4 `wallyThinking` before a tap,
  `wallyHappy` after the tap and on line 5.
- **Line 1**: Wally's real 2-4-1 brain (12 lines, solid/dashed) with the caption "17 numbers: 12 weights + 5 biases"
  (`Typography.caption`). It's a decoration, not interactive. Lines 2–3 show only the bubble and Next.
- **Line 4 words** (`wrap.word.<word>`, `wrap.bar.<word>`): three full-width paper buttons, 15 art px (60 pt) tall
  with a 2 art px gap. Word in the pixel font on the left; a bar in the middle (ink frame, sand track, `glow` fill with
  a `glowLight` top line, width = percent); the percent on the right (`Typography.number`). The bars show before the
  tap. After a tap, the tapped word turns tealLight/teal and a small `star` sprite appears next to the top word ("big").
  `wrap.next` appears only then.
- **Line 5**: hearts around Wally, and **Play again** (`wrap.playAgain`, primary, 71 art px) in the cream area.
- **Next** (`wrap.next`): the same primary button as Test, centred at the bottom.

## 10. Dialogue bar at the bottom (spec 006): `screens/07-bubble-*.png`

States: `teach-intro`, `teach-sorting`, `train-start`, `train-running`, `train-trained`,
`test-start`, `test-revealed`, `test-baddata`, `wrap-line1`, `wrap-words`, `wrap-picked`, `wrap-end`.
Only the layout changes. Texts, poses, colours and identifiers stay as in sections 6–9.

**Decision: the action buttons sit just ABOVE the dialogue bar, in all four scenes.** The bar
is the last thing on screen, like an RPG text box. The buttons stay in the same row in every
scene, so the thumb always finds them in the same place.

Screen, top to bottom (iPhone Air, 420x912 pt; 1 art px = 4 pt):

```
 0 pt   status bar over a short lavender band (56 pt) dithered into cream
 64 pt  scene content (brain, cards, tomatoes, word choices) starts here and fills down
604 pt  action-button row, 68 pt tall (TRAIN / TEST WALLY, UNDO / TRAIN WALLY, NEXT, PLAY AGAIN…)
        24 pt gap
696 pt  dialogue bar: Wally + bubble, 168 pt tall minimum
872 pt  grass strip (8 pt leaf) + sand down to the bottom edge (home indicator lives here)
```

**Dialogue bar (one shared view):**
- **Wally** at pixel scale 8 pt (128x168 pt), 12 pt from the left edge, feet on the grass strip.
  Poses as before (sections 6–9).
- **Bubble** to Wally's right, 16 pt gap, up to 24 pt from the right edge (about 248 pt wide on
  iPhone Air). `paper` fill, 4 pt `ink` border, 4 pt `sand` bottom shade, same panel as before.
  Minimum height = Wally's height (168 pt). Bottom 8 pt above the grass. If text needs more room
  (Dynamic Type), the bubble grows **upward** and the content above it compresses or scrolls.
  The bar never scrolls away.
- **Tail**: 4-step pixel wedge on the bubble's left edge, 64–80 pt below its top, pointing left at
  Wally's face screen.
- **Text**: `AIRPGTheme.Fonts` body (SF Rounded, about 17 pt), `ink`, 16 pt padding, left-aligned,
  wraps freely. The longest line (Wrap-up line 1) takes 5 lines on iPhone Air and fits.
- **Teach `teach.dialogueNext`**: stays inside the bubble, bottom-right (44x40 pt teal arrow
  button, 12 pt inset). Text keeps 56 pt clear of it on the right.
- **iPad**: same order. Cap the bar at 640 pt wide, centred, Wally at 12 pt pixel scale; buttons
  centred above it with the same 24 pt gap.

**Per scene:**
- **Teach**: the field sky now holds the stump and the current tomato (sky to 256 pt, grass line),
  then the 12 progress dots, "N of 12 tomatoes sorted", the two basket buttons (184 pt tall), then
  UNDO + TRAIN WALLY in the button row.
- **Train**: brain panel right under the status band (224 pt tall), tomato row, oops meter, then the
  "Oops over time" chart takes the space left above the button row (at least 80 pt). TRAIN +
  TEST WALLY in the button row.
- **Test**: cards start right under the status band and stay put between states, so nothing jumps
  when the Unvaried row appears.
  - start: crate with the "?" cards centred in the content area, then "Show new tomatoes" in the button row.
  - revealed: "What if my examples were bad?" sits right above NEXT (24 pt gap).
  - bad data: the Unvaried mini row takes that spot. Both rows, both scores and NEXT fit without
    scrolling on iPhone. The compact card from PR #10 is still fine on short iPhones.
- **Wrap-up**: Wally has left the sky and stands in the bar like everywhere else. The sky band
  (to 360 pt) keeps its stars, plus the basket and crate props on the grass.
  - Line 1: the 2-4-1 brain floats in the sky on a `night` panel (`tealLight` solid / `coral`
    dashed lines). "17 numbers: 12 weights + 5 biases" sits under the grass line.
  - Line 4: the three word buttons sit under the grass line.
  - End: hearts float in the sky, and PLAY AGAIN is in the button row.

**Checks behind the reference** (matching the spec's tests): every `*.dialogue` starts at 696 pt,
below the screen's middle (456 pt). Wally and the bubble share the same vertical band. No button
overlaps the bubble.

## 11. Train help: Oops meter (spec 007) and brain tour (spec 008): `screens/08-oops-*.png`, `09-brain-*.png`

One Train layout covers both specs. The dialogue bar and button row stay as in section 10.

States:
- `09-brain-start`: normal start state. Labels, legend and both "?" buttons enabled.
- `09-brain-line1`–`line6`: the brain tour. These are intro lines 1–6, the same lines `train.brainHelp` replays.
- `08-oops-help1`, `help2`: the Oops lines. These are intro lines 7–8, the same lines `train.oopsHelp` replays.
- `08-oops-trained`: after a round.
- `08-oops-running`: during a round. Both "?" buttons are disabled.

**Brain panel (`train.brain`)**: `night` panel, full width, about 236 pt tall, top to bottom:
- **Column labels** (`train.brainLabel.*`): `What Wally sees`, `Thinking`, `Answer`.
  - SF Rounded semibold about 11 pt (caption2), `cream`.
  - Each label is centred over its column, inside the panel.
- **Network**: as before, with 4 hidden neurons 44 pt apart.
  - "red" and "size" stay left of the inputs, and "ripe?" stays right of the answer.
- **Legend** (`train.brainLegend`), one row at the panel bottom, words in `cream` about 11 pt:
  - a solid `tealLight` 32 pt sample + "ripe";
  - a dashed `coral` sample + "not yet";
  - a thin `stone` stroke next to a thick `tealLight` stroke + "stronger".
- **"?" button** (`train.brainHelp`) in the panel's bottom-right corner:
  - 44x44 pt `paper` key with an `ink` pixel "?";
  - disabled = `lavender` with a `dusk` border.

**Highlight during the brain tour** (`TrainHelp.focus`). It is shown by shape and texture, never colour alone:
- **Dimming**: everything in the network that is *not* in focus gets a 1-px checker of `night` on top. Labels outside the focus turn `stone`.
- **inputs / hidden / output**:
  - 4 glow corner brackets frame that column, from the label row to the bottom of the network;
  - the column label sits on a `glow` pill with `ink` text.
- **connections** (lines 5–6):
  - only the neurons are dimmed, so the lines stand out;
  - brackets frame the whole network and the legend row.
- **nil** (line 1): no dimming and no brackets.
- While an Oops line shows: the brain panel is dimmed and brackets frame the Oops panel. Light panels are never dimmed, because a dither breaks the pixel font.

**Oops panel** replaces the old meter row and chart with one `paper` panel (about 140 pt on iPhone Air):
- **Row 1**:
  - "OOPS" pixel label;
  - the meter `train.oops`, 6 segments;
  - the percent;
  - the "?" button `train.oopsHelp`, 44x44 pt, at the right end.
- **Row 2**:
  - the caption `train.oopsCaption` "Oops = how wrong Wally is", SF Rounded about 11 pt, `dusk`, left;
  - `Steps: N` on the right.
- **Rest**: the line chart `train.chart`, which takes what is left above the button row (at least 32 pt).
  - The "Oops over time" title is gone, because the caption already explains it.

**While help shows**:
- the Next arrow `train.dialogueNext` sits inside the bubble, bottom-right (as in Teach);
- TRAIN, TEST WALLY and both "?" buttons are disabled;
- Wally is `wallyHappy` on the first line of a topic and `wally` after that.

**Fit**: everything fits above the button row on iPhone Air with about 16 pt to spare.
- On short iPhones, shrink only the chart, down to its 32 pt minimum.
- On iPad, keep the brain panel at about 3:2 and scale it.

## 12. App icon (spec 009): `icon/`

Every icon is drawn on a 32x32 pixel grid with the game palette and scaled x32 (nearest
neighbour) to 1024 px. To rebuild: `python3 -I design/tools/icon.py`.

**Sketches** (`icon/previews.png` shows them at 60 px):
1. **Cut tomato, brain for seeds.** A red-skinned tomato cut in half on a teal sky, with a tiny glowing network where the seeds would be.
2. **Network to tomato.** A 3-column pixel network whose links converge on a red tomato, on a dusk sky.
3. **Circuit-brain tomato.** A red tomato with circuit traces and Wally's antenna bulb instead of a stem.

**Chosen: sketch 1, refined into `AppIcon.png`.**
- **It tells the lesson in one image:** the brain lives *inside* the tomato, so the game is "a tiny brain that learns about tomatoes".
- **It reads at 60 px:** one big shape (the cut tomato) on a flat sky, plus 5 neurons with ink rings. Sketch 2 turns into thin lines at that size.
- **It doesn't look like other icons:** no robot face and no "Wally in the middle". Sketch 3 read as a bomb or a Christmas ornament.

**What changed from the sketch:**
- The tomato is a bit bigger, with two shoulders.
- The network is cut to 2-2-1. The neurons get ink rings so they don't melt into the cream flesh.
- The answer neuron is bigger and fully lit, the "ripe!" moment.

**Three appearances, same drawing:**
- **Standard** (`AppIcon.png`): teal sky dithered into tealDark, no alpha channel.
- **Dark** (`AppIcon-Dark.png`): the same tomato on an ink-to-night sky, with glowLight stars.
- **Tinted** (`AppIcon-Tinted.png`): greyscale on transparent, with hand-picked greys rather than plain luminance. The flesh goes dark grey, and the skin, links and neurons go light, so the network still reads once iOS tints it.

**Review checklist for the PR:**
- The simulator home screen shows the icon crisp (no blur).
- The tomato and the 5 dots are readable.
- Dark and tinted read as the same icon.


## Reference screens: long button labels (spec 010)

"TRAIN WALLY" and "TEST WALLY" are wider than their boxes at 4 pt per glyph pixel. The references draw them at the app's
`PixelText(..., pixelSize: PixelScale.icon)` size (3 pt per glyph pixel), which is what the app already uses. Keep the
button widths and the icon scale; do not squeeze the text.

## Spec 011: tomatoes with holes, 3-input brain (`screens/10-holes-*.png`)

| File | What it shows |
|---|---|
| `screens/10-holes-sprites.png` | The 9 tomatoes (rows: no holes / 1-2 holes / many holes; columns: red / orange / green), the same set in greyscale, and `holesIcon`. |
| `screens/10-holes-teach.png` | Teach with a beautiful red tomato full of holes on the stump; baskets read GOOD / BAD. |
| `screens/10-holes-train.png` | Brain with 3 inputs (red, size, holes), legend good / bad, cards showing holes. |
| `screens/10-holes-test.png` | Bad-data reveal: exam cards with holes, Unvaried Wally wrong on 101, 102 and 105. |

- **Sprites**: `tomatoRed/Orange/Green` (clean, unchanged from 010), `...Few` (2 holes), `...Many` (6 holes). All 12x12.
  Each hole = 1 ink pit with a bruise rim above and to its left. Holes sit inside the body, scattered on a diagonal,
  never side by side (two holes in a row read as eyes). Readable in greyscale, so holes are not colour alone.
- **`PixelArt.tomato(redness:holes:)`**: holes < 1/3 returns the clean sprite (same as `tomato(redness:)`),
  < 2/3 returns `Few`, otherwise `Many`. Use it everywhere a tomato is shown (Teach stage, Train cards, Test cards, Wrap-up).
- **Brain diagram**:
  - Three input neurons evenly spaced: at least 6 art px (24 pt) between inputs and 3 art px (12 pt) between hidden neurons.
    Neurons never touch or overlap; if the panel is short (iPhone 17), shrink the gaps evenly, never below 2 art px.
  - Labels `red` / `size` / `holes` are right-aligned against their neuron.
  - `holesIcon` (7x7, `PixelScale.icon` or `unit`) sits **left of the word "holes"**, never on top of the neuron:
    the neuron must keep its on/off look.
  - Output label `good?`; legend `good` / `bad` / `stronger`.
- Confidence percentages and weights in the references are illustrative. The numbers in the spec rule.

## Round 3: Gohan, the field and the opening (proposal for specs 012 and 013)

| File | What it shows |
|---|---|
| `screens/11-gohan-sheet.png` | Gohan in 5 moods (full body 18x28) and portraits (18x20), Wally unchanged, tomato states (good, green, few/many holes, bruised, rotten) and field pieces. |
| `screens/11-opening-1.png` | Sunset, Gohan tired among his tomatoes. Gohan speaks (portrait + indigo name tab). |
| `screens/11-opening-2.png` | Night, Gohan builds a sleeping Wally on his crate workbench. |
| `screens/11-opening-3.png` | Morning, Wally wakes up next to a happy Gohan. Wally speaks (teal name tab). |

**Gohan, character rules**
- Kind, wise, tired old farmer: round face, bald crown with silver sides, bushy white brows, soft white beard,
  indigo work shirt, sand apron with a tomato in the pocket, wooden cane.
- The eyes are always **round dots**, in every mood: no slits, no line eyes. No hat, no written accent, no caricature.
  Moods change only brows, cheeks, mouth, a sweat drop (tired) and the hand on the beard (thinking).

**Sprites**
- `gohan`, `gohanTalk`, `gohanHappy`, `gohanTired`, `gohanThinking`: 18x28. In scenes use `PixelScale.sprite * 2` (8 pt per px), feet on the ground line.
- `gohanPortrait*`: the same moods as head and shoulders, 18x20. In the dialogue bar, scale 2, bottom on the grass line,
  in Wally's slot.
- Tomato states for story beats: `tomatoBruised`, `tomatoRotten`. Gameplay still uses only `tomato(redness:holes:)`.
- Field: `tomatoPlant` / `tomatoPlantGreen` (16x26, staked vine), `soil` (16x6 tile), `fence` (16x10 tile), `wrench` (9x9).

**Split dialogue (013)**
- The speaker's sprite sits in the bar's left slot.
- A name tab sits on the bubble's top-left edge: GOHAN on indigo with cream text, WALLY on teal with ink text.
  Same bubble, same font and next arrow as spec 006.
- The lines in the opening references are placeholders; Produto owns the final text.

## Spec 012: opening story and new title

References: `screens/12-story-1..7-<scene>.png` (one per line of `Story.opening`) and `screens/12-title-start.png`.

| Line | Scene | Bar portrait | Gohan in scene | Scene props |
|---|---|---|---|---|
| 1 | sunset | `gohanPortraitTired` | `gohanTired` x50 | basket of tomatoes |
| 2 | sunset | `gohanPortraitTalk` | `gohanTalk` x50 | basket of tomatoes |
| 3 | night | `gohanPortraitHappy` | `gohanHappy` x6 | empty crate, `neuronOff` + `wrench` (the idea) |
| 4 | night | `gohanPortraitThinking` | `gohanThinking` x6 | `wallySleeping` on the crate, wrench on the ground |
| 5 | morning | `wally` (WALLY tab, teal) | `gohanHappy` x8 | `wally` awake x60, 3 sparkle stars |
| 6 | morning | `gohanPortraitHappy` | `gohanHappy` x8 | `wally` x60 |
| 7 | morning | `gohanPortraitTalk` | `gohanTalk` x8 | `wally` x60 |

- Scenes reuse the field: sunset = sun low right (78,92), night = night/dusk bands + crescent moon, morning = sun left (30,84). Characters at scale 2, feet on the field edge.
- `story.skip`: paper/sand secondary button top right under the status bar, 11 art px (44 pt) tall, visible text "SKIP", accessibility label "Skip story". It sits far above the bubble.
- `story.dialogue` + `story.portrait` live in the bottom bar (lower half). Name tab: GOHAN indigo/cream, WALLY teal/ink. Next arrow bottom right of the bubble, 44 pt hit area.
- Every line fits the bubble with the arrow reserve (build asserts).
- Title: Gohan (`gohan`, scale 2) left on the grass, Wally (scale 3) centre, `tomatoPlant` right; the basket and crate are gone. Logo, subtitle, START and footer unchanged from `01-title.png`.

## Spec 013: Gohan and Wally share the dialogue

References: `screens/13-dialogue-<scene>-<speaker>.png` for teach, train, test and wrap, one with Gohan and one with Wally each. Only the bar is new; the upper part repeats the latest scene reference (10-holes-*, 07-bubble-wrap-*) and is illustrative.

- **Bar layout is exactly spec 006:** same bubble, same text start, same Next arrow, same 24 pt gap to the scene buttons. Nothing pokes out above the bubble.
- **Name plate (`<s>.speaker`) sits on the portrait**, not on the bubble edge: a pixel panel 11 art px tall, centred on the portrait, bottom 1 art px above the grass. `GOHAN` indigo with cream text, `WALLY` teal with ink text, pixel text scale 4. It is pixel text, so Dynamic Type never touches it and it can never clip the bubble text.
- Why not the 012 tab: in the story there is nothing above the bar, but in Teach/Train/Test/Wrap the buttons are only 6 art px above it, so a tab on the bubble edge would eat the gap. The story (012) keeps its edge tab.
- **Portrait (`<s>.gohan` / `<s>.wally`):** Gohan uses `gohanPortrait<Mood>` at the spec 012 slot; Wally keeps his reactive faces (idle, happy, thinking…) exactly as before.

Gohan's mood per line (everything else is Wally):

| Line | Gohan sprite |
|---|---|
| Teach intro 2 (look at each tomato) | `gohanPortraitTalk` |
| Teach intro 3 (good tomatoes are…) | `gohanPortraitHappy` |
| Teach ask (Good or bad?) | `gohanPortraitTalk` |
| Train start | `gohanPortraitTalk` |
| Test bad data | `gohanPortraitThinking` |
| Wrap 1 (you trained a real network) | `gohanPortraitHappy` |
| Wrap 2 (varied examples matter) | `gohanPortraitTalk` |
| Wrap 3 (chatbots) | `gohanPortraitThinking` |

Every spec 013 line fits the 006 bubble with the arrow reserve (build asserts). `07-bubble-wrap-line1.png` now shows the 3-4-1 brain and "21 numbers: 16 weights + 5 biases".

## Spec 014: tomato-brain app icon

`tools/icon.py` draws on a 32x32 grid, scaled x32 to 1024 (nearest-neighbour), all three files opaque RGB, no rounded corners.

- **Sketches:** 1 = cut tomato with a 2-2-1 network (chosen), 2 = the same with 3-4-1 (too busy at 60 px: the 4 hidden neurons merge into a stripe), 3 = sketch 1 on the dark background.
- **Why sketch 1:** at 60 px the silhouette is clearly a tomato (green five-point calyx star, wide flat round body), the pale coral flesh ring says "cut open", and the five glowing neurons with light links read as a brain. No apple stem or leaf anywhere.
- **Default:** teal background (same family as the game), red skin with white shine, coral flesh ring, glowLight links, glow neurons with ink rings, a bigger lit answer neuron.
- **Dark:** ink/night background, same tomato; neurons keep full contrast.
- **Tinted:** black background, hand-picked greys: tomato light (190 to 255), network dark (24 to 70), calyx mid grey, so iOS tinting keeps the brain readable.
