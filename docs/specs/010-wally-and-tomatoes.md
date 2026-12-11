# 010 · Rename Pip → Wally and apples → tomatoes

Issue: #20 · Round 3, item 1 · Amends 002–009 (names, texts, art). No behaviour change.
Visual reference: Design delivers tomato sprites in `design/sprites/` and updates `design/screens/` where an apple or "Pip" shows.

## Context
Story v2 (`docs/VISION.md`): the robot is now **Wally** and the fruit is the **tomato**.
This spec only renames and redraws. The robot keeps exactly Pip's look and poses.
All maths, rules, numbers and layouts stay the same. Gohan arrives in 011.

**Product decisions**
- The labels stay **Ripe** / **Not yet** and the rule stays `redness + size > 1.0`
  (a ripe tomato is red and big).
- Game name on the title screen: **Wally Learns**. Subtitle unchanged
  (`Teach a tiny robot brain`).
- The app icon stays the apple icon until spec 013.
- Existing tests are renamed by QA to the new names (tests are QA's). Behaviour must
  match the old specs, so the old criteria still apply with the new names.

## Swift renames (`AI RPG/Core/`, same signatures and behaviour)

| Old | New |
|---|---|
| `Apple` | `Tomato` (`spokenDescription` is now `Tomato: <green/orange/red>, <small/medium/big>`) |
| `Orchard` | `TomatoField` (`defaultTeachingSeed`, `teachingMargin`, `teachingBatch(seed:)` unchanged) |
| `LabelledApple` (`apple`) | `LabelledTomato` (`tomato`) |
| `TeachingSession.apples` / `currentApple` | `tomatoes` / `currentTomato` |
| `PipGuess` (`apple`) | `WallyGuess` (`tomato`) |
| `Exam.newApples` | `Exam.newTomatoes` |
| `Exam.guesses(of:on:)` | same name, parameter `on tomatoes: [Tomato]` |
| `Exam.unvariedPip()` | `Exam.unvariedWally()` |
| `NextWordModel.pipSentences` | `NextWordModel.wallySentences` |
| `PixelArt.pip`, `pipBlink`, `pipHappy`, `pipThinking`, `pipConfused`, `pipSleeping` | `wally`, `wallyBlink`, `wallyHappy`, `wallyThinking`, `wallyConfused`, `wallySleeping` |
| `PixelArt.appleRed/Orange/Green`, `PixelArt.apple(redness:)` | `tomatoRed/Orange/Green`, `PixelArt.tomato(redness:)` (same redness thresholds) |
| names inside `PixelArt.all` | the same renames (`"wally"`, `"tomatoRed"`, …) |

Values stay exactly as before: the seed-2026 batch (now of tomatoes), the 6 fixed exam
tomatoes (ids 100–105, same redness and size, same ripe answers), `unvariedExamples`,
and the `unvariedWally()` result (3 of 6, wrong on 101, 102 and 105).

`NextWordModel.wallySentences` is the old list with `apples` → `tomatoes` and
`pip` → `wally` (the same 6 sentences, same order). The probabilities do not change:
after `and`: big .5, shiny .25, sour .25; after `tomatoes`: are .8, into .2;
after `red`: and 2/3, tomatoes 1/3.

## Text rule (every in-game English string, VoiceOver included)
Take every string of specs 002–009 and replace: `Pip's` → `Wally's`, `Pip` → `Wally`,
`pip` (in sentences) → `wally`, `apples` → `tomatoes`, `apple` → `tomato`,
`Apple` → `Tomato`, `an apple` → `a tomato`. Everything else stays word for word
(including `TrainHelp.lines`, `TrainView`/`TestView`/`WrapUpView` lines, `Ripe`, `Not yet`).
Exact examples:
- Title: name `Wally Learns`, Wally's label `Wally, a tiny robot`.
- Teach intro line 1: `Beep! I'm Wally. My brain is brand new… it knows nothing yet.`
- Teach intro lines 2 and 3: `Can you teach me which tomatoes are ripe?` and `Tip: ripe tomatoes are red and big. Drop each tomato in a basket!`
- Teach counter: `<done> of <total> tomatoes sorted`; train button label `Train Wally`.
- Train: `Test Wally`, `Oops = how wrong Wally is`, `What is Wally's brain?`, column label `What Wally sees`, brain label `Wally's brain: 2 inputs, 4 hidden neurons, 1 output`.
- Test: `New tomatoes I've never seen! Let's see what I learned.`, `Show new tomatoes`, `Wally got <n> of 6 right`, `Unvaried Wally got <n> of 6 right`.
- Wrap-up line 2: `Good, varied examples matter. A robot that never saw a green tomato gets fooled.`; word line: `…Which word comes next? Ripe tomatoes are red and…`.
- Train help line (`.brain`, line 2): `Left dots: what I see in a tomato, how red it is and how big it is.`

## Accessibility identifiers
Every identifier with `pip` becomes `wally`: `title.wally`, `teach.wally`, `train.wally`,
`test.wally`, `wrap.wally`; `teach.apple` becomes `teach.tomato`. All others unchanged
(`teach.ripe`, `train.example.<i>`, `test.card.<i>`, `wrap.word.<w>`, …).

## Art (Design)
- Three tomato sprites: `tomatoGreen`, `tomatoOrange`, `tomatoRed`, the **same pixel
  size and grid** as the apple sprites they replace, so no layout moves. A round tomato
  with a green star-shaped calyx on top (the calyx is green even on the green tomato).
  Shape and shading must tell them apart without colour alone.
- Wally: Pip's sprites renamed, unchanged drawing.
- Update `design/tokens/PixelArt.swift`, `design/sprites/` and the screens that show an
  apple or Pip. The Dev copies the tokens, as in earlier specs.

## Acceptance criteria
1. The Swift names in the table exist and the old ones are gone (`Apple`, `Orchard`, `PipGuess`, `Exam.newApples`, `PixelArt.pip` do not compile).
2. `Tomato(id: 0, redness: 0.9, size: 0.9).spokenDescription == "Tomato: red, big"`; `0.1/0.1` gives `"Tomato: green, small"`; `0.5/0.5` gives `"Tomato: orange, medium"`; `isRipe` is `redness + size > 1.0`.
3. `TomatoField.teachingBatch(seed: 2026)` equals, value by value, the old `Orchard` batch (12 tomatoes, 6 ripe, margin ≥ 0.15); `TeachingSession` behaves as in spec 003 with the new names.
4. `Exam.newTomatoes` has the 6 fixed tomatoes of spec 005 (ids 100–105, same values and ripe answers); `Exam.unvariedWally()` gets 3 of 6 and is wrong on 101, 102 and 105.
5. `NextWordModel(sentences: NextWordModel.wallySentences)`: `guesses(after: "and")` gives big .5, shiny .25, sour .25; `after: "tomatoes"` gives are .8, into .2; `after: "red"` gives and 2/3, tomatoes 1/3.
6. `PixelArt.tomato(redness:)` returns `tomatoGreen` below 1/3, `tomatoOrange` below 2/3, else `tomatoRed`; the three sprites have the old apple sprites' width and height, and are all different from each other.
7. `PixelArt.all` has the renamed entries (`wally*`, `tomato*`) and none with `pip` or `apple`.
8. UI: with `-startStage <stage> -skipIntros` each scene shows `<scene>.wally` (label `Wally, a tiny robot`) and no element with a `pip` identifier; `teach.tomato` exists in Teach.
9. UI: the exact texts in the "Text rule" examples above appear in their scenes. No visible string, label, hint or value in the app contains `Pip`, `pip`, `apple` or `Apple` (search the accessibility tree of each scene).
10. Spec 001–009 behaviours are unchanged (same flow, counts, scores, percent values).
11. Visual review (Design): the tomatoes are clearly tomatoes at the sizes used in Teach, Train cards and Test cards; the green, orange and red ones read apart; nothing in the game looks like an apple; the layouts did not move.

## Out of scope
Gohan, the new story and dialogue split (011, 012), the icon (013), README (014),
changing the ripe rule, bruised or rotten tomatoes (not needed for the lesson).
