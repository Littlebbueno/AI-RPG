# 011 · Tomato holes: a third trait, Good / Bad

Issue: #21 · Round 3, item 2 · Builds on 010 (merge 010 first) · Amends 003, 004, 005, 007, 008, 010
Visual reference: Design adds `design/screens/10-holes-*.png` and a section in `design/README.md`.

## Context
Wally must learn to look at **everything**. Tomatoes get a third visible trait, **holes**
(bug holes, spots), from 0 to 1. A beautiful red, big tomato full of holes is a **bad**
tomato. The network gets a **third input**, so the player sees why one trait is not
enough, and the bad-data lesson at the end gets sharper.

**Product decisions**
- Truth rule: a tomato is **good** when `redness + size > 1.0` **and** `holes < 1/3`.
  Otherwise it is **bad**.
- The labels stay in the code (`isRipe`, `saidRipe`, `saysRipe`, `ripeProbability`,
  `teach.ripe`, `teach.notYet`): in this spec "ripe" means "good". Only the **words the
  player sees** change: `Ripe` → `Good`, `Not yet` → `Bad`.
- Network: **3 inputs**, 4 hidden, 1 output (seed 2026): 21 numbers (16 weights + 5 biases).
  Inputs in order: `[redness, size, holes]`.
- Training constants do not change (lr 2.0, 10 steps × 30 ticks = 300 steps per round).
  Verified: one round gives accuracy 1 for every prefix (6 to 12 labelled tomatoes) of
  the seed-2026 batch, and for 200 other seeds.
- Everything stays seeded and deterministic.

## Contract (Core, same files as before)

```swift
nonisolated struct Tomato {
    init(id: Int, redness: Double, size: Double, holes: Double = 0)   // 0 none … 1 many
    let holes: Double
    static let holesLimit = 1.0 / 3.0
    /// redness + size > 1.0 && holes < Tomato.holesLimit   ("good")
    var isRipe: Bool { get }
    /// [redness, size, holes]
    var features: [Double] { get }
    /// "Tomato: <green/orange/red>, <small/medium/big>, <no holes/some holes/many holes>"
    /// holes < 1/3 → "no holes", < 2/3 → "some holes", else "many holes"
    /// e.g. "Tomato: red, big, no holes"
    var spokenDescription: String { get }
}

nonisolated enum TomatoField {
    static let defaultTeachingSeed: UInt64 = 2026
    static let teachingMargin = 0.15          // from the colour line AND from the holes limit
    /// 12 tomatoes, ids 0…11, values in [0, 1], deterministic per seed.
    static func teachingBatch(seed: UInt64) -> [Tomato]
}
```

**`teachingBatch(seed:)` algorithm** (so every implementation gives the same batch).
`g = SeededGenerator(seed:)`. Slot kinds, in order for ids 0…11:
`G H G C G H C G H G C G`
(G = good, H = beautiful but holey, C = clean but wrong colour/size).
For each slot, repeat: draw `redness = (g.nextUnit()+1)/2`, `size = (g.nextUnit()+1)/2`,
`holes = (g.nextUnit()+1)/2` (always all three, in this order), `m = teachingMargin`,
`c = redness + size`; accept when `abs(c - 1) >= m` and
- G: `c > 1` and `holes <= 1/3 - m`
- C: `c < 1` and `holes <= 1/3 - m`
- H: `c > 1` and `holes >= 1/3 + m`

Result: 6 good (G) and 6 bad (3 H + 3 C); every prefix of the first 6 to 12 has both
kinds. Seed 2026 starts with (redness, size, holes), to 1e-12:
- id 0: 0.6518054188393808, 0.6866205714479614, 0.15203683835908122 (good)
- id 1: 0.9695485406982934, 0.9023637553636121, 0.7523510408079669 (bad, holes)
- id 2: 0.5079353096308274, 0.6893317793052701, 0.12544363733442376 (good)

`GameFlow.freshBrain()`: `NeuralNetwork(inputCount: 3, hiddenCount: 4, outputCount: 1, seed: 2026)`.

`Exam` (replaces the fixed tomatoes and the unvaried set of 010):

| id | redness | size | holes | good? |
|---|---|---|---|---|
| 100 | 0.90 | 0.85 | 0.00 | yes |
| 101 | 0.85 | 0.80 | 0.85 | no (beautiful but holey) |
| 102 | 0.90 | 0.25 | 0.10 | yes |
| 103 | 0.20 | 0.20 | 0.00 | no |
| 104 | 0.75 | 0.60 | 0.15 | yes |
| 105 | 0.80 | 0.90 | 0.70 | no (beautiful but holey) |

`Exam.unvariedExamples`: the same six red, **hole-free** examples as before with a third
input 0: `[.85,.90,0]→1, [.80,.65,0]→1, [.90,.45,0]→1, [.85,.05,0]→0, [.80,.10,0]→0, [.90,.00,0]→0`.
`Exam.unvariedWally()`: `NeuralNetwork(3, 4, 1, seed 2026)`, 300 epochs, lr 2.0.
Verified: it scores 3 of 6, right on 100, 103 and 104, wrong on **101, 102 and 105**
(it never saw holes, so it calls the holey tomatoes good).

`PixelArt` additions (Design draws, Dev copies):
```swift
/// holes < 1/3 → clean sprite (identical to 010's tomato(redness:)), < 2/3 → 1–2 holes, else many holes.
static func tomato(redness: Double, holes: Double = 0) -> PixelSprite
/// Small icon for the third input neuron of the brain diagram.
static let holesIcon: PixelSprite
```
Names in `PixelArt.all`: `tomatoRed/Orange/Green` (clean), `tomatoRedFew/OrangeFew/GreenFew`,
`tomatoRedMany/OrangeMany/GreenMany`, `holesIcon`. All nine tomato sprites have the same
width and height and all differ from each other. Holes are dark pixels placed **inside
the body**, readable on green, orange and red (never colour alone).

## Text changes (every visible string and VoiceOver label)
Replace: `Ripe` → `Good`, `ripe` → `good`, `Not yet` → `Bad`, `not yet` → `bad`
(buttons `teach.ripe` / `teach.notYet` read `Good` / `Bad`; train example labels read
`…, taught good, Wally agrees`; test labels `Wally says good/bad`). Then these exact
lines override everything else:

- Teach intro line 2: `Can you teach me which tomatoes are good?`
- Teach intro line 3: `Tip: good tomatoes are red, big and have no holes. Drop each tomato in a basket!`
- Teach ask line: `Good or bad?`
- Train brain label (and `train.brain`): `Wally's brain: 3 inputs, 4 hidden neurons, 1 output`
- Train output label in the diagram: `good?`; input labels `red`, `size`, `holes`
- Legend label (`train.brainLegend`): `Solid line pushes toward good. Dashed line pushes toward bad. Thicker line is stronger.`
- `TrainHelp.lines(for: .brain)`:
  1. `This is my brain! Each dot is a neuron, a tiny part that holds a number.`
  2. `Left dots: what I see in a tomato. How red it is, how big it is and how many holes it has.`
  3. `Middle dots: my thinking. Each one mixes red, size and holes in its own way.`
  4. `Right dot: my answer. When it glows, I say good!`
  5. `Lines are connections. Thicker means stronger. Solid pushes toward good, dashed toward bad.`
  6. `Training changes the lines a little at each step, until my answers match yours.`
  (`.oops` lines and `focus(for:line:)` unchanged.)
- Test bad-data line: `This Wally never saw a tomato with holes. Now it calls holey ones good!`
- Wrap-up line 1: `You trained a real neural network! My brain has 21 numbers, and training nudged them until my guesses got good.`
- Wrap-up line 2: `Good, varied examples matter. A robot that never saw a tomato with holes gets fooled.`
- Wrap-up word line: `Your turn! I read a few sentences. Which word comes next? Good tomatoes are red and…`
- Wrap brain label: `Wally's brain: 3 inputs, 4 hidden neurons, 1 output, 21 numbers: 16 weights + 5 biases`
- `NextWordModel.wallySentences`: `good tomatoes are red and big`, `good tomatoes are sweet and big`, `good tomatoes are red and shiny`, `green tomatoes are small and sour`, `wally likes red tomatoes`, `wally sorts tomatoes into baskets` (probabilities unchanged: after `and` big .5, shiny .25, sour .25; after `tomatoes` are .8, into .2; after `red` and 2/3, tomatoes 1/3).
- Any other string that used ripe / not yet follows the replacement rule.

## Screens
- Teach: the tomato on show has its holes (`PixelArt.tomato(redness:holes:)`).
- Train: the brain diagram has **3 input neurons** (red, size, holes; the third carries
  `holesIcon`), the training cards show holes too. New label identifiers:
  `train.brainInput.red`, `train.brainInput.size`, `train.brainInput.holes` (text `red`,
  `size`, `holes`). The tour highlight `.inputs` covers all three.
- Test and Wrap-up: cards show holes; the wrap-up mini brain has 3 inputs.
- Layouts must not break: the diagram stays readable on the team's iPhones.

## Acceptance criteria
1. `Tomato(id: 0, redness: 0.9, size: 0.9, holes: 0.1).isRipe` is true; same with `holes: 0.33` true; `holes: 0.34` false; `redness 0.9, size 0.9, holes 0.9` false; `0.2/0.2/0` false. `Tomato(id: 0, redness: 0.9, size: 0.9)` has `holes == 0` (default). `features == [redness, size, holes]`.
2. `spokenDescription`: `0.9/0.9/0.0` → `Tomato: red, big, no holes`; `0.5/0.5/0.5` → `Tomato: orange, medium, some holes`; `0.1/0.1/0.9` → `Tomato: green, small, many holes`.
3. `TomatoField.teachingBatch(seed: 2026)`: 12 tomatoes, ids 0…11, the slot pattern `G H G C G H C G H G C G` (good, holey, good, clean-bad, …), 6 `isRipe` and 6 not, every value in [0, 1], every tomato at least 0.15 from the colour line and from the holes limit 1/3; ids 0–2 match the values above (1e-12); same seed gives the same batch.
4. `GameFlow().brain` has `inputCount == 3`, `hiddenWeights.count == 4`, each row of 3, and 21 numbers in total (12 + 4 + 4 + 1).
5. With the seed-2026 batch labelled truthfully, for the first k = 6…12 tomatoes: `TrainingSession.trainRound()` once gives `accuracy == 1.0`, `currentLoss < 0.05`, and `oopsPercent >= 95` before training (the new network starts with loss 0.24 to 0.26).
6. `Exam.newTomatoes` equals the table; `isRipe` answers are yes/no/yes/no/yes/no.
7. `Exam.unvariedWally()` scores 3 of 6 on `Exam.newTomatoes` and is wrong on exactly 101, 102 and 105.
8. A Wally trained one round on all 12 tomatoes of the seed-2026 batch (truthful labels) scores 6 of 6 on `Exam.newTomatoes`; trained on the first 6 only, it scores at least 5.
9. `NextWordModel(sentences: NextWordModel.wallySentences)` gives the probabilities listed above.
10. `PixelArt.tomato(redness:holes:)`: holes 0, 0.5, 0.9 give three different sprites per colour; holes below 1/3 returns the same sprite as `tomato(redness:)`; the nine sprites have the same width and height; `PixelArt.all` has the names above.
11. UI, `-startStage teach -skipIntros`: `teach.ripe` reads `Good`, `teach.notYet` reads `Bad`; `teach.tomato`'s label starts with `Tomato:` and ends with `holes`.
12. UI, `-startStage train -skipIntros`: `train.brain` has the 3-input label; `train.brainInput.red`, `.size`, `.holes` exist with text `red`, `size`, `holes`, ordered top to bottom, left of the hidden column; `train.brainLegend` has the new label; `train.example.<i>` labels end with `taught good|bad, Wally agrees|disagrees`.
13. UI: with `-startStage train` (no `-skipIntros`) the intro lines equal the new `.brain` lines followed by the `.oops` lines; `TrainHelp.lines(for: .brain)` equals the 6 lines above.
14. UI: the new texts above appear in Teach, Test and Wrap-up. No visible string or label in the app contains `Ripe`, `ripe`, `Not yet` or `not yet` (search each scene's accessibility tree; identifiers excluded).
15. Spec 003–010 behaviours otherwise unchanged (flow, counts, undo, mistakeCount, buttons enabled/disabled).
16. Visual review (Design): holes read at the sizes of Teach, Train cards and Test cards; the third input is clear in the diagram; layouts did not break; holes are not colour alone.

## Out of scope
Gohan and the new story (012), dialogue split (013), icon (014), README (015), changing
network size or learning rate, more than three traits.
