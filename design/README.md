# Design: visual direction for "Pip Learns" (AI RPG)

Owner: RPG Design agent. Everything in this folder is **original** art, drawn as
character grids in `tools/art.py` and exported with nearest-neighbour scaling.
Game name (Produto, spec 002): **Pip Learns**, subtitle **"Teach a tiny robot brain"**.
The robot is **Pip**. The task (spec 003): sort **apples** into **Ripe** (basket) or **Not yet** (crate).

## 1. Mood board (in words)

| Pillar | What it means on screen |
|---|---|
| **Cosy dusk garden** | Purple dusk sky over a little garden at sunset; warm cream ground. Calm, bedtime-story feel. |
| **Pip is the hero** | A small teal robot with a screen face and a glowing antenna bulb. Its face changes with what the network is doing. |
| **The brain glows** | Neurons are little yellow lamps; connections are visible "wires". Learning is something you *watch*. |
| **Chunky and readable** | Big pixels (4 pt grid), thick ink outlines, few colours, lots of breathing room. |
| **Gentle humour** | The "oops meter" (loss), a confused face. Mistakes are funny, never punishing. |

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
| `screens/01-title.png` | **Reference for spec 002, title screen** (iPhone Air, 420x912 pt, exported at 3x). |
| `screens/03-teach-intro.png`, `03-teach-sorting.png` | **Reference for spec 003, Teach scene**: intro (baskets disabled, Next) and sorting (7 of 12, Train enabled). |
| `screens/04-train-start.png`, `04-train-running.png`, `04-train-trained.png` | Train scene reference (spec 004): before a round, mid-round, round done. |
| `screens/05-test-start.png`, `05-test-revealed.png`, `05-test-baddata.png` | Test scene reference (spec 005). |
| `screens/06-wrap-line1.png`, `06-wrap-words.png`, `06-wrap-picked.png`, `06-wrap-end.png` | Wrap-up reference (spec 005). |
| `screens/07-bubble-*.png` | **Spec 006 (current layout)**: Pip's dialogue bar at the bottom in Teach, Train, Test and Wrap-up (12 states). Supersedes the *layout* of 03–06; content and colours of 03–06 still apply. |
| `screens/08-oops-*.png`, `09-brain-*.png` | **Specs 007 + 008 (current Train layout)**: labelled brain + legend + "?", Oops panel with caption + "?", the help sequences with highlights. Supersedes `07-bubble-train-*`. |
| `icon/` | **App icon (spec 009)**: `sketch-1..3.png` + `previews.png` (60 px), the finals `AppIcon.png`, `AppIcon-Dark.png`, `AppIcon-Tinted.png` (1024) + `final-preview-60.png`. Drawn by `tools/icon.py`. |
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
   - apple redness = sprite colour (green / orange / red, same buckets as `spokenDescription`) + green is matte (no shine), **and** VoiceOver
     words; apple size = integer sprite scale (`AIRPGTheme.AppleScale`);
   - oops meter = segments **+ a % number + label**;
   - "Ripe" = wicker **basket**, "Not yet" = wooden **crate** (shape + label tell, not only colour).
7. **Pip's face tells the story.** `pip` (idle, blinks with `pipBlink`), `pipThinking` (training / guessing),
   `pipHappy` (right answer, loss went down), `pipConfused` (wrong answer), `pipSleeping` (before waking up, intro).
8. Motion: snappy and stepped (`AIRPGTheme.Motion`), idle bob = 1 art pixel. Respect Reduce Motion.
9. VoiceOver: sprites are decorative by default; give Pip and fruit an `accessibilityLabel` when they carry meaning.

## 4. How the Dev uses it

| File | Goes to | Notes |
|---|---|---|
| `tokens/AIRPGTheme.swift` | `AI RPG/Design/` | spacing, pixel scales, type, motion, semantic colours, apple scale |
| `tokens/AIRPGPalette.swift` | `AI RPG/Design/` | generated; `AIRPGTheme.Palette` (SwiftUI `Color`) |
| `tokens/PixelFont.swift` | `AI RPG/Design/` | `PixelText` (pixel font, VoiceOver/UI tests see a plain `Text` with the original string) |
| `tokens/PixelComponents.swift` | `AI RPG/Design/` | `PixelNotchShape`, `.pixelPanel()`, `PixelButtonStyle`, `OopsMeter` |
| `tokens/PixelArt.swift` | `AI RPG/Core/` | generated; `PixelArt.pip`, `.pipBlink`, moods, apples, baskets... built on **your** spec 002 `PixelColor` / `PixelSprite` |

`PixelColor`, `PixelSprite` and `PixelSpriteView(sprite:pixelSize:)` are **yours** (spec 002 contract).
The tokens compile together with a stand-in of those types (checked with `swiftc -typecheck`,
Swift 5 and 6, `-default-isolation MainActor`, iOS 27 simulator SDK). All token types are `nonisolated`.

```swift
PixelText("Pip", color: AIRPGTheme.Palette.glow, shadow: AIRPGTheme.Palette.ink,
          pixelSize: AIRPGTheme.PixelScale.logo)
PixelSpriteView(sprite: PixelArt.pip, pixelSize: AIRPGTheme.PixelScale.hero)
PixelSpriteView(sprite: PixelArt.apple(redness: apple.redness),
                pixelSize: AIRPGTheme.AppleScale.forSize(apple.size))
Button { } label: { PixelText("Start") }.buttonStyle(PixelButtonStyle())
Text("Ripe or not yet?").font(AIRPGTheme.Typography.body).pixelPanel()
OopsMeter(value: loss)   // 0...1
```

When the art changes, Design re-runs `build_assets.py` and pushes; the Dev re-copies the files.

## 5. Title screen reference (`screens/01-title.png`), top to bottom

- Sky bands: dusk (top 40 art px = 160 pt), lavender, cream from ~488 pt; a few `star` sprites and single glow pixels.
- Logo "PIP" / "LEARNS" (two lines; the accessible text of `title.name` must still be "Pip Learns"): `PixelText`, `PixelScale.logo` (8 pt), glow / glowLight fill, 1-art-px ink shadow, centred.
- Subtitle "Teach a tiny robot brain": `Typography.headline`, ink (Dynamic Type).
- Floating mini network (2-3-1) above Pip: neurons at `Network.neuronScale`, gently pulsing; one neuron off (stone).
- Pip `pip` at `PixelScale.hero`, standing on the grass line; blinks with `pipBlink`; idle bob (off with Reduce Motion).
- Ground: 3 art px grass lip (leaf + leafDark), sand soil with paper speckles; basket with red apples (left),
  crate with a green apple (right), two sprouts.
- START: `PixelButtonStyle(.primary)`, ~216 pt wide, centred, on the ground; caption below in `Typography.callout`.
- iPad: same composition, content capped at `Layout.maxContentWidth`, sky and ground fill the full width.

## 6. Teach scene reference (`screens/03-teach-*.png`), top to bottom

- Top band (0 to ~232 pt): lavender sky, grass line with sprouts. Pip at `PixelScale.sprite * 2` (8 pt) on the left,
  `pip` during the intro, `pipThinking` while sorting, `pipHappy` for a short beat after each sort (optional).
- Speech bubble (`teach.dialogue`): `.pixelPanel()` with a small tail towards Pip, `Typography.body`, grows with
  Dynamic Type. During the intro a small teal arrow button (`teach.dialogueNext`) sits in its bottom-right corner.
- Middle: the current apple (`teach.apple`) on a little wooden stump, `PixelArt.apple(redness:)` at
  `AppleScale.forSize(size)`, bottom-aligned to the stump so bigger apples grow upwards.
- Progress: 12 small square pips (sorted = teal centre) + `teach.progress` text in `Typography.callout`.
- Baskets (`teach.ripe`, `teach.notYet`): two big square pixel panels side by side, basket / crate sprite at 8 pt +
  `PixelText` label ("Ripe", "Not yet"). Disabled = lavender fill + dusk border/text. Optional: sorted apples peek out
  of the top (1x sprites), and the apple hops into the chosen basket (~0.25 s).
- Bottom row: `teach.undo` (secondary, small) + `teach.train` "Train Pip" (primary, wide). Disabled look as above.
- Ground strip at the very bottom (grass + sand).

## 7. Train scene (spec 004): `screens/04-train-start.png`, `04-train-running.png`, `04-train-trained.png`

The three references show a real 2-4-1 net trained in Python with the spec numbers (10 steps per tick, 30 ticks,
lr 2.0), so the thicknesses, marks, oops % and chart are honest examples, not a mock-up. Start = Steps 0;
running = mid-round; trained = round done, with the 4th apple (index 3) selected to show a dim output for a "not yet" apple.

Top to bottom, on the same 4 pt grid as Teach:
- **Sky + Pip** (scale 2, feet on the grass line) with a paper speech bubble (`train.dialogue`). Pose:
  `pipThinking` while a round runs, `pipHappy` when accuracy is 1, `pip` otherwise.
- **Brain panel** (`train.brain`): `Colors.brainBackground` pixel panel. Inputs labelled "red" and "size" on the left,
  output "ripe?" on the right (`Typography.caption`, `Colors.brainLabel`). Each connection uses
  `BrainVisual.thickness` → 1 / 2 / 3 art px (`Network.lineWidth(forThickness:)` 4 / 8 / 12 pt). Sign by **style**: solid = positive,
  dashed (`Network.negativeDash`) = negative. Colour only supports it: thickness 1 → `weightWeak` (stone) for both
  signs; thicker positive → `weightPositiveOnDark`; thicker negative → `weightNegative`. Neurons show the
  **selected** apple's activations: `neuronOn` at ≥ 0.35, `neuronOff` below, plus a 1 px `glow` halo at ≥ 0.5.
- **Apple row** (`train.example.<i>`): 6+ cards, 14×26 art px (56×104 pt) with a 2 art px (8 pt) gap, in example
  order. The apple sprite (colour bucket from redness) sits on top, with the agreement badge under it:
  `PixelArt.markYes` (✓ on tealLight) or `PixelArt.markNo` (✗ on coral). Shape carries the meaning.
  Normal card = paper/sand panel; **selected** = tealLight/teal panel lifted 1 art px. With more than 6 examples,
  the row scrolls horizontally with the same card size. Never shrink the cards below 44 pt wide.
- **Oops meter** (`train.oops`): `OopsMeter`, 8 segments, coral lit = `round(oopsPercent / 12.5)`, percent on the right.
- **Chart** (`train.chart`): paper panel. Caption "Oops over time" on the top left (`Typography.caption`,
  `textSecondary`) and `Steps: N` on the top right (`train.steps`, `textPrimary`). Coral 2 art px stepped line of
  `lossHistory` (y = min(1, loss / 0.25), the same scale as the meter; x = ticks, one round = full width; after more rounds,
  compress to fit), a sand baseline at 0, and an ink-outlined dot on the latest value.
- **Buttons**: "Train" (`PixelButtonStyle(.primary)`, 40 art px) and "Test Pip" (`.secondary`, 50 art px). While a round
  runs, both use the disabled lavender/dusk look; Test is disabled until Steps > 0.
- Motion: the round animates tick by tick (~100 ms). Lines change thickness/style in steps (no tweening between
  styles), and the meter and chart update on each tick. With Reduce Motion on, jump to the end state.

## 8. Test scene (spec 005): `screens/05-test-start.png`, `05-test-revealed.png`, `05-test-baddata.png`

The guesses and percentages come from the same Python mirror net (the trained Pip from §7, plus an "Unvaried Pip"
trained on `Exam.unvariedExamples`). The pattern matches the spec (6 of 6; Unvaried Pip 3 of 6, wrong on 101, 102 and 105).
The exact % in the app will differ a little.

- **Top**: same sky, Pip and bubble as Train (`test.dialogue`). Pose: `pip` at start; `pipHappy` after a 6-of-6 reveal
  (`pip` if the score is below 6); `pipThinking` during the bad-data demo.
- **Start**: a crate with three lavender "?" tiles in the empty stage, and a full-width primary **"Show new apples"**
  button (`test.reveal`). Labels longer than ~12 characters use `Typography.headline` (SF Rounded), not the pixel font.
- **Cards** (`test.card.<i>`): a 3×2 grid, 29×37 art px (116×148 pt) each, with a 3 art px (12 pt) gap, starting under
  the grass line. Paper/sand panel. Apple stage on top: the sprite is bottom-aligned on a sand divider, its colour bucket
  comes from redness, and its scale is `AppleScale.forCard(size)` (4 / 5 / 6 pt per sprite px). Under the divider:
  "Ripe" / "Not yet" (`Typography.headline`, ink), "<n>% sure" (`Typography.caption`, `textSecondary`) and the
  `markYes` / `markNo` badge on the bottom right. Right and wrong cards use the same panel: the badge shape
  and the words carry the meaning.
- **Score** (`test.score`): "Pip got N of 6 right", `Typography.headline`, centred under the grid.
- **"What if my examples were bad?"** (`test.badData`): full-width secondary button. After tapping it, it is replaced by:
  "Unvaried Pip got N of 6 right" (`test.badScore`, `Typography.callout`, `textSecondary`) and a row of 6 small cards
  (`test.badCard.<i>`), 14×33 art px (56×132 pt) with a 2 art px gap. Each small card has the apple at
  `AppleScale.forMiniCard(size)`, "Ripe"/"Not yet" in `Typography.caption`, and the badge. The % stays in the
  VoiceOver label only, because the card is too narrow for it.
- **Next** (`test.next`): primary, 45 art px, centred at the bottom, after the reveal.

## 9. Wrap-up (spec 005): `screens/06-wrap-line1.png`, `06-wrap-words.png`, `06-wrap-picked.png`, `06-wrap-end.png`

- **Layout**: a tall lavender sky with 4 stars, the grass line at 133 art px, and Pip at scale 3 (hero) standing on it.
  A full-width bubble above Pip (`wrap.dialogue`, `Typography.body`, ink) **hugs its text**; its bottom edge
  stays fixed above Pip's bulb, with a tail pointing down to Pip. The cream area below holds the interaction.
- **Pip poses**: line 1 `pipHappy`, line 2 `pipConfused`, line 3 `pipThinking`, line 4 `pipThinking` before a tap,
  `pipHappy` after the tap and on line 5.
- **Line 1**: Pip's real 2-4-1 brain (12 lines, solid/dashed) with the caption "17 numbers: 12 weights + 5 biases"
  (`Typography.caption`). It's a decoration, not interactive. Lines 2–3 show only the bubble and Next.
- **Line 4 words** (`wrap.word.<word>`, `wrap.bar.<word>`): three full-width paper buttons, 15 art px (60 pt) tall
  with a 2 art px gap. Word in the pixel font on the left; a bar in the middle (ink frame, sand track, `glow` fill with
  a `glowLight` top line, width = percent); the percent on the right (`Typography.number`). The bars show before the
  tap. After a tap, the tapped word turns tealLight/teal and a small `star` sprite appears next to the top word ("big").
  `wrap.next` appears only then.
- **Line 5**: hearts around Pip, and **Play again** (`wrap.playAgain`, primary, 71 art px) in the cream area.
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
 64 pt  scene content (brain, cards, apples, word choices) starts here and fills down
604 pt  action-button row, 68 pt tall (TRAIN / TEST PIP, UNDO / TRAIN PIP, NEXT, PLAY AGAIN…)
        24 pt gap
696 pt  dialogue bar: Pip + bubble, 168 pt tall minimum
872 pt  grass strip (8 pt leaf) + sand down to the bottom edge (home indicator lives here)
```

**Dialogue bar (one shared view):**
- **Pip** at pixel scale 8 pt (128x168 pt), 12 pt from the left edge, feet on the grass strip.
  Poses as before (sections 6–9).
- **Bubble** to Pip's right, 16 pt gap, up to 24 pt from the right edge (about 248 pt wide on
  iPhone Air). `paper` fill, 4 pt `ink` border, 4 pt `sand` bottom shade, same panel as before.
  Minimum height = Pip's height (168 pt). Bottom 8 pt above the grass. If text needs more room
  (Dynamic Type), the bubble grows **upward** and the content above it compresses or scrolls.
  The bar never scrolls away.
- **Tail**: 4-step pixel wedge on the bubble's left edge, 64–80 pt below its top, pointing left at
  Pip's face screen.
- **Text**: `AIRPGTheme.Fonts` body (SF Rounded, about 17 pt), `ink`, 16 pt padding, left-aligned,
  wraps freely. The longest line (Wrap-up line 1) takes 5 lines on iPhone Air and fits.
- **Teach `teach.dialogueNext`**: stays inside the bubble, bottom-right (44x40 pt teal arrow
  button, 12 pt inset). Text keeps 56 pt clear of it on the right.
- **iPad**: same order. Cap the bar at 640 pt wide, centred, Pip at 12 pt pixel scale; buttons
  centred above it with the same 24 pt gap.

**Per scene:**
- **Teach**: the orchard sky now holds the stump and the current apple (sky to 256 pt, grass line),
  then the 12 progress dots, "N of 12 apples sorted", the two basket buttons (184 pt tall), then
  UNDO + TRAIN PIP in the button row.
- **Train**: brain panel right under the status band (224 pt tall), apple row, oops meter, then the
  "Oops over time" chart takes the space left above the button row (at least 80 pt). TRAIN +
  TEST PIP in the button row.
- **Test**: cards start right under the status band and stay put between states, so nothing jumps
  when the Unvaried row appears.
  - start: crate with the "?" cards centred in the content area, then "Show new apples" in the button row.
  - revealed: "What if my examples were bad?" sits right above NEXT (24 pt gap).
  - bad data: the Unvaried mini row takes that spot. Both rows, both scores and NEXT fit without
    scrolling on iPhone. The compact card from PR #10 is still fine on short iPhones.
- **Wrap-up**: Pip has left the sky and stands in the bar like everywhere else. The sky band
  (to 360 pt) keeps its stars, plus the basket and crate props on the grass.
  - Line 1: the 2-4-1 brain floats in the sky on a `night` panel (`tealLight` solid / `coral`
    dashed lines). "17 numbers: 12 weights + 5 biases" sits under the grass line.
  - Line 4: the three word buttons sit under the grass line.
  - End: hearts float in the sky, and PLAY AGAIN is in the button row.

**Checks behind the reference** (matching the spec's tests): every `*.dialogue` starts at 696 pt,
below the screen's middle (456 pt). Pip and the bubble share the same vertical band. No button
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
- **Column labels** (`train.brainLabel.*`): `What Pip sees`, `Thinking`, `Answer`.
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
  - the caption `train.oopsCaption` "Oops = how wrong Pip is", SF Rounded about 11 pt, `dusk`, left;
  - `Steps: N` on the right.
- **Rest**: the line chart `train.chart`, which takes what is left above the button row (at least 32 pt).
  - The "Oops over time" title is gone, because the caption already explains it.

**While help shows**:
- the Next arrow `train.dialogueNext` sits inside the bubble, bottom-right (as in Teach);
- TRAIN, TEST PIP and both "?" buttons are disabled;
- Pip is `pipHappy` on the first line of a topic and `pip` after that.

**Fit**: everything fits above the button row on iPhone Air with about 16 pt to spare.
- On short iPhones, shrink only the chart, down to its 32 pt minimum.
- On iPad, keep the brain panel at about 3:2 and scale it.

## 12. App icon (spec 009): `icon/`

Every icon is drawn on a 32x32 pixel grid with the game palette and scaled x32 (nearest
neighbour) to 1024 px. To rebuild: `python3 -I design/tools/icon.py`.

**Sketches** (`icon/previews.png` shows them at 60 px):
1. **Cut apple, brain for seeds.** A red-skinned apple cut in half on a teal sky, with a tiny glowing network where the seeds would be.
2. **Network to apple.** A 3-column pixel network whose links converge on a red apple, on a dusk sky.
3. **Circuit-brain apple.** A red apple with circuit traces and Pip's antenna bulb instead of a stem.

**Chosen: sketch 1, refined into `AppIcon.png`.**
- **It tells the lesson in one image:** the brain lives *inside* the apple, so the game is "a tiny brain that learns about apples".
- **It reads at 60 px:** one big shape (the cut apple) on a flat sky, plus 5 neurons with ink rings. Sketch 2 turns into thin lines at that size.
- **It doesn't look like other icons:** no robot face and no "Pip in the middle". Sketch 3 read as a bomb or a Christmas ornament.

**What changed from the sketch:**
- The apple is a bit bigger, with two shoulders.
- The network is cut to 2-2-1. The neurons get ink rings so they don't melt into the cream flesh.
- The answer neuron is bigger and fully lit, the "ripe!" moment.

**Three appearances, same drawing:**
- **Standard** (`AppIcon.png`): teal sky dithered into tealDark, no alpha channel.
- **Dark** (`AppIcon-Dark.png`): the same apple on an ink-to-night sky, with glowLight stars.
- **Tinted** (`AppIcon-Tinted.png`): greyscale on transparent, with hand-picked greys rather than plain luminance. The flesh goes dark grey, and the skin, links and neurons go light, so the network still reads once iOS tints it.

**Review checklist for the PR:**
- The simulator home screen shows the icon crisp (no blur).
- The apple and the 5 dots are readable.
- Dark and tinted read as the same icon.


## 13. Readable neurons (spec 010): `screens/10-neuron-levels.png`, `10-readout-*.png`

**Five neuron looks = a gauge.** The glow fills the neuron from the bottom, so the amount reads
as "how full", not only as colour. Sprites `neuron0` ... `neuron4` (in `tokens/PixelArt.swift`,
same 8x8 size as `neuronOn`/`neuronOff`; `neuron0` = `neuronOff`, `neuron4` = `neuronOn`):

| Level | Value | Look | Halo (drawn by the view, 1 art px ticks) |
|---|---|---|---|
| 0 | < 15% | empty (stone + lavender) | none |
| 1 | 15-34% | thin glow sliver at the bottom | none |
| 2 | 35-54% | half full | none |
| 3 | 55-79% | almost full, flat glow, no core | 8 **appleOrange** ticks, tight: pairs centred on each side, offsets (3,-1) (4,-1) (3,8) (4,8) (-1,3) (-1,4) (8,3) (8,4) |
| 4 | 80-100% | full + light core + white shine | 12 **glow** ticks, wide: today's 8 ticks + the 4 corners (-1,-1) (8,-1) (-1,8) (8,8) |

Level 2 (half, no halo) vs level 4 (full, bright core, wide halo) differ in fill, core and halo,
so an orange apple (`redness 40-60%`) never looks like a red one (`90%`). Pick the sprite with
`BrainReadout.level(for:)` for every neuron (inputs, hidden, output).

**Readouts** (`train.brainInput.red`, `train.brainInput.size`, `train.brainOutput`), replacing the
`red` / `size` / `ripe?` labels:
- Two lines, centred on the neuron: the name on top (`redness`, `size`, `ripe?`; caption,
  `brainLabel` cream) and the number under it (`50%`; caption size, **bold**, `glowLight`,
  `.monospacedDigit()` so it does not jump while training).
- Inputs: right-aligned, trailing edge 2 art px (8 pt) left of the neuron sprite (clears the halo).
  Output: left-aligned, 2 art px right of the sprite.
- One element per readout for VoiceOver: label `redness 50%` (the spec text), even though it is
  drawn on two lines.
- When the help tour dims a column, its readout dims like the label did (stone).
- Widest cases fit with room to spare on the team's iPhones: `redness` / `100%` uses about 46 pt,
  and the input side has about 60 pt.

References: `10-readout-start` (initial net, red apple selected), `10-readout-red`, `-orange`,
`-green` (trained net, apple of that colour selected), `10-readout-help-inputs` (brain tour,
inputs in focus), `10-neuron-levels` (the five looks at game size and 2x).

## 14. Sized apples on Train cards (spec 011) and the new help lines (spec 012)

Every Train reference (`08-oops-*`, `09-brain-*`, `10-readout-*`) now shows the round-4 Train:
level neurons + readouts (spec 010) and sized apples on the example cards (spec 011).

**Spec 011 cards:** the apple uses `AppleScale.forExample` (2 / 3 / 4 pt per sprite px, so 24 / 36 / 48 pt),
centred in a 48 pt slot and **bottom-aligned** to the slot (shared baseline), so the ✓ / ✗ badge
stays at the same height on every card. Card width stays at least 48 pt, so the big apple fits
inside the card border. Nothing else on the card changes (selected = raised tealLight card).

**Spec 012 lines:** `09-brain-line*` and `08-oops-help*` use the new texts. Measured in the
dialogue bubble (with the next arrow), at the default text size:
- brain lines need 4, 5, 4, 4, 6 and 5 of the 6 rows. Line 5 fills the bubble completely.
- oops line 2 as written in the spec needs **7 rows and overflows**. The references use the
  5-row wording proposed to Produto: `Each Train nudges my lines toward your answers. The oops shrinks; check marks show we agree.`
- Legend: no brightness sample. The legend row is full up to the `?` key, and the readouts
  already show the numbers. The accessibility label is exactly the spec text.

## 15. Round 5: damaged apples (spec 013), best wording (spec 014), smaller buttons (spec 015)

Every reference (`01-title`, `07-bubble-*`, `08-*`, `09-*`, `10-readout-*`) now shows round 5:
damage replaces size, the "best / not best" words and the smaller buttons.

**Spec 013, damage sprites:** `screens/11-apples-damage.png`. Six new sprites in `PixelArt`:
`appleRedFew`, `appleRedMany`, `appleOrangeFew`, `appleOrangeMany`, `appleGreenFew`, `appleGreenMany`.
- Few: 2 holes, the shine stays. Many: 5 holes, one brown bruise patch, no shine (dull, eaten).
- Each hole is an ink pixel with a woodDark rim above and to its left (light from the top-left).
  Holes sit on a diagonal, never side by side, so an apple never reads as a face.
- Only existing palette colours (ink, woodDark, wood). Same 12 x 12 outline as the clean apple.
- Use `PixelArt.apple(redness:damage:)`: redness picks the colour, damage picks clean / few / many
  with the same thirds as `Apple.spokenDescription`. `apple(redness:)` stays for the title and wrap-up props.
- One fixed size per place (pt per sprite px): **teach 8, card 5, miniCard 3, example 3**.
  The 011 size buckets go away; damage now carries the second number.

**Spec 014, words:** baskets `BEST` / `NOT BEST`, cards `Best` / `Not best`, readouts `damage` and
`best?`, legend `best` / `not best`, wrap words `clean` 50%, `shiny` 25%, `sour` 25%.
All 014 lines fit the 6-row bubble. Rows with the next arrow: intro 3/5/5, ask 1, brain 4/6/4/4/5/5,
oops 5/5, bad data 4, wrap line 4 5, picked 4. Brain line 2 fills the bubble exactly (6 of 6).

**Spec 015, buttons:** `screens/11-buttons.png` (today vs after).
- `PixelScale.button = 2`: every button label (Start, Train Pip, Undo, Train, Test Pip, Next,
  Play again, reveal, the basket labels) is a 14 pt glyph. Start drops from 28 pt, the others from 21 pt.
- `Layout.buttonHeight = 56` (was 68): still well above the 44 pt tap target.
- `PixelScale.text` (4) and `.icon` (3) do not change.
- The longest labels at scale 2: `TEST PIP` 94 pt and `NOT BEST` 90 pt wide, so they fit every
  button on iPhone SE with no wrap.

## 16. Large text, AX5 (spec 016)

References: `screens/12-ax5-{title,teach,train,train-help,test,test-baddata,wrap}.png`, made by
`tools/build_ax5.py` on iPhone SE (375 x 667) at AX5. Each sheet: round 5 default capture (unchanged)
| AX5 top | AX5 scrolled to the end. **Default sizes do not change at all.** Only `isAccessibilitySize` changes the layout.

**Tokens** (`AIRPGTheme.swift`):
- `Typography.pixelTextMaxScale = 1.5`: pixel labels grow in whole pixels only (button 2 -> 3, text 4 -> 6).
- `LargeText.pipScalePhone = 4`, `pipScalePad = 8`: Pip in the dialogue bar.
  `DialogueLayout.pipScale(_:accessibilitySize:)` returns these.
- `LargeText.bubbleMaxFraction = 0.42` (spec cap 45 %). Snap the text viewport to whole lines
  (no half-cut line), scroll the text, show a thin dusk scroll indicator.
  The next arrow (44 x 44) gets its own row at the bottom right of the bubble, so text never runs under it.
- `Layout.accessibilityMargin = 16`. `LargeText.titleHeroScale = 8`.

**Every screen at AX sizes:**
- The scene scrolls vertically. The action buttons (Undo / Train Pip, Train / Test Pip, Next)
  are pinned just above the dialogue bar, so they never scroll away.
- Text wraps, never truncates (`lineLimit(nil)`, `fixedSize(horizontal: false, vertical: true)`).
- **Title:** logo shrinks to fit the width; tagline wraps; hero Pip at 8; Start and footer under it (scroll).
- **Teach:** apple at teach size; baskets side by side with the label under the basket;
  progress squares, then the progress text wrapping under them.
- **Train:** the diagram has no text labels inside; the readouts move to **one column** under it
  (part titles What Pip sees / Thinking / Answer in lavender, values in yellow). Legend: one item per line.
  Example cards wrap. **Oops panel stacked:** OOPS + ?, full-width meter, percent on its own line,
  caption, steps, chart. Nothing overlaps.
- **Test:** answer cards in **one column** (apple left, answer + "% sure" right, mark under the apple).
  Unvaried Pip mini cards become rows (apple, mark, word). The "What if my examples were bad?" button grows with its text.
- **Wrap-up:** each word panel stacks the pixel word, then the bar + percent.
- iPad: same rules; content stays capped at `maxContentWidth`.

### 16.1 iPhone SE at default text size (AC11, option a)

Only windows shorter than 700 pt (`ShortPhone.maxHeight`) change. iPhone 17 and iPad stay pixel-identical.
Values (`AIRPGTheme.ShortPhone`), with the SE height budget (667 pt):
- **Dialogue bar:** Pip scale 4 (was 6): 88 pt tall, 64 pt wide. The bubble gets 32 pt more width,
  so the long brain-tour lines lose about one row. Bubble keeps body text and its arrow beside the text.
- **Title:** logo 6 (was 8), hero Pip 8 (was 12), mini network neurons 3 (was 4). Ground stays 176 pt, so
  Start (56) + footer fit inside it. Budget: status 20 + sky ~250 + stage ~200 + ground 176 = ~646 pt.
- **Train:** brain panel minimum 120 (was 150), it still grows into spare room. With Pip at 4 the bar
  needs ~166 pt even for a 5-row brain line; content ~430 pt. Total ~600 pt.
- **Test cards:** mark at scale 2 (was 3), so "Not best" fits beside it on 3 columns (no "Not b...").
- Everything else (colours, button height 56, pixel label scale 2, apple sizes) stays the same.

## 17. Round 7: focus mode (spec 018) and How Pip learns (spec 019): `screens/13-*.png`
Tool: `python3 -I design/tools/build_learning.py`. Tokens: `AIRPGTheme.Focus`, `AIRPGTheme.Learning`.
All numbers come from the real net (Python mirror), never random values.

| Screen | Shows |
|---|---|
| `13-focus-brain-line1.png`, `-line2.png` | Brain tour in focus mode (line 2 reworded, tour highlight unchanged) |
| `13-learn-line0.png` | Learning line 0: focus mode, no gauge, no step marker |
| `13-learn-guess|check|nudge|repeat.png` | Lines 1 to 4, final frame (= the Reduce Motion frame) |
| `13-learn-*-frames.png` | Animation keyframes of each stage, last frame = Reduce Motion |

### 17.1 Focus mode (018)
- **Hide:** the oops panel, the example cards, steps, Train/Test and both `?` buttons fade out together
  (`Focus.fade` 0.25 s, easeInOut). Remove them from the tree when the fade ends (`exists == false`).
- **Move:** `train.brain` centres horizontally and vertically in [top safe area, top of `train.dialogue`]
  with the same 0.25 s animation. Reduce Motion: hide, show and move happen at once, with no animation.
- **Size:**
  - width = min(window width − 2 × margin, `Focus.maxWidth` 560); the margin is 24, or 16 at AX sizes;
  - network height = min(width × `maxAspect` 0.85, free height − learning rows − 2 × 16);
  - it never gets smaller than the normal Train panel. On phones it mainly grows taller; on iPad neurons go
    to 6 (48 pt) and every focus size is ×1.5.
- **Text in the panel:** capped at `.xxxLarge`, so the labelled diagram (labels, readouts, legend) stays
  readable at AX3/AX5. The bubble keeps full AX5 size and VoiceOver reads every value.
- **SE at AX sizes:** the bubble is capped at 36% of the height while in focus (`compactBubbleMaxFraction`).
  Budget at SE AX5: free ≈ 667 − 20 − 16 − 240 − 16 ≈ 375 pt. Panel = labels 24 + network ≥ 120 +
  legend 24 + gauge 84 + strip 80 + padding ≈ 350 pt, so it fits.
- **Brain lines:** the panel has no extra rows. The spec 008 highlights (dim checker, glow brackets,
  glow label pill) work the same way inside the panel.
- **Oops lines:** the normal screen, unchanged.

### 17.2 How Pip learns (019)
On `.learning` lines 1 to 4 the panel adds two rows under the legend, in this order:

**Gauge (84 pt):**
- a dusk track 8 pt tall, "not best" on the left end and "best" on the right end (caption, lavender);
- **me** marker: 20 × 24 pt, ink rim, glow fill, a glowLight core. It sits on the track at the output
  value, and "me NN%" in glowLight goes under it (kept inside the panel);
- **you** flag: a cream pole 4 × 32 and a pennant 16 × 12, at 100% with a tealLight pennant for a best
  apple, at 0% with a coral pennant for a not-best apple. "you" in tealLight goes above it;
- **gap:** a coral 4 pt checker between me and you, with a coral row above and below it. On the check line
  only, "oops" in coral goes under the middle of the gap. When it would touch "me NN%", slide it right
  until there is 8 pt between them, but keep it inside the gap. Hide it only when the gap is narrower
  than the word. On the check line the gap is wide, so "oops" must show at every size.

**Step marker (80 pt), `train.learningStep.<stage>`:**
- 4 badges, 44 × 44 pt, numbered 1 to 4 in the pixel font, joined by a dotted lavender line;
- a 4 pt loop line runs from badge 4 down, left, and back up into badge 1 with an arrowhead;
- the **active** badge has a glow fill, appleOrange shade, ink border, ink digit and glow corner
  brackets. The **others** have a dusk fill with lavender border and digit;
- "N · Stage" (headline, glowLight) sits to the right of the badges;
- each badge's label is "Step N, guess" (and so on), its value is `active` or `inactive`. The
  `train.learningStage` element wraps both rows.

**Apple shown:** `train.example.0`, the first taught apple (a best apple per spec 017). Its two numbers
feed the inputs and its label places the you flag.

| Stage | Animation (loops while the line shows) | Reduce Motion (static) |
|---|---|---|
| **guess** 1.8 s | 0–0.6 s: 12 pt glow pulses travel inputs → hidden, only on lines with thickness ≥ 2; hidden neurons start unlit. 0.6–1.2 s: hidden lights at real levels, pulses go hidden → output. 1.2 s: output lights, me pops in. No you flag. | All lit, me shown, a 12 pt glowLight ">" chevron at the middle of each line |
| **check** 1.6 s | me + you; the gap fills from me toward you (0–0.4 s), then blinks twice; coral brackets on the output neuron | Full gap + "oops" |
| **nudge** 2.0 s | 0–0.5 s: lines as they are now. 0.5–1.0 s: the 4 lines with the biggest real change flash glowLight twice. 1.0 s: those lines step one thickness thicker (\|w\| grew) or thinner (\|w\| shrank), keeping their colour and dash; output and me slide (0.3 s) to the value after the step | The after state |
| **repeat** | Badges 1→4 light in turn, 0.4 s each = 1 lap; the active brackets stay on 4; the loop line is glow. Each lap the net copy jumps to `repeatLaps` [0, 1, 3, 12] steps: lines, neurons and me update, the gap shrinks. After lap 4, hold 0.8 s and restart | Lap 4: all lines and me at 12 steps, the loop line glows, badge 4 active |

**Real numbers:**
- **nudge** and **repeat** use a scratch copy of the network, trained with the app's own step on the
  shown apple only. The real network and `TrainingSession` stay untouched.
- With the reference net, the shown apple goes from 52% (start) to 68% after 1 step, then 80%, and about
  90% after 12 steps. It moves "a little", then repeats until the oops is small.
- Only the thickness step in nudge is enlarged, so the change is visible; its direction is real.
- In the app (seed 2026, apple [0.69, 0.13], target best) the values are 46% → 77% → 87% → 93%. Use
  the app's numbers; the Python ones are only an example.

**Round 7 review decisions (PR #53):**
- On `.learning` lines the brain shows no spec 008 dimming or part brackets: the gauge and steps carry
  the meaning. The focus value `.connections` only drives centring.
- Focus panel text is capped at `.xxxLarge` (`Focus.panelMaxTextSize`). Inside the panel nothing may
  be truncated: no "…" and no hyphenated half words in readouts or column labels.
- The three column labels always share **one** size: when one has to shrink, all three shrink to it.
- Readouts at large sizes: name over number, both whole, with at least 4 pt between "69%" and "damage".
  If they do not fit beside the inputs, shrink the network column, not the words.
- The panel and the bubble never overlap: keep at least `Spacing.s` between them, and scale the
  network down first (`Focus.compactBubbleMaxFraction`).
- Highlight chips and coral brackets sit outside the glyphs: never draw over a letter or digit.
