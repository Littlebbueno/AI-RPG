# 013 · Apples have damage (holes), not size

Issue: #41 · Round 5, item 1 · Amends 001, 003, 004, 005, 010, 011 · Pip and apples stay

## Context
Owner feedback: the second input "size" does not make sense. It becomes **damage**: how many
holes and bruises an apple has. The two inputs are now **redness + damage**. Apples no longer
vary in size. The words on screen that say ripe / not yet change in spec 014; this spec owns
the numbers, the rule, the Swift names and the apple art.

The new truth rule is stricter on purpose: Pip must pick **only the best apples**, which are
red *and* undamaged. Checked offline with the real network (seed 2026, `TrainingSession`,
learning rate 2.0): after one `trainRound()` on the new teaching batch Pip gets all 12
examples right and all 6 exam apples right.

## Contract

### Core (`AI RPG/Core`)
```swift
nonisolated struct Apple {
    let id: Int
    let redness: Double          // 0 (green) ... 1 (deep red)
    let damage: Double           // 0 (perfect) ... 1 (full of holes)
    init(id: Int, redness: Double, damage: Double)
    var isBest: Bool             // redness - damage > 0.4     (was isRipe: redness + size > 1.0)
    var features: [Double]       // [redness, damage]
    var spokenDescription: String // "Apple: <colour>, <damage word>"
}
```
- Colour words unchanged: `redness < 1/3` green, `< 2/3` orange, else red.
- Damage words: `damage < 1/3` → `undamaged`, `< 2/3` → `a few holes`, else `many holes`.
  Example: `Apple: red, undamaged`.
- `Orchard.teachingMargin` stays `0.15`, measured around the new line:
  every teaching apple has `abs(redness - damage - 0.4) >= 0.15`.
- `Orchard.teachingBatch(seed:)` is unchanged in shape: 12 apples, ids 0...11, exactly 6
  `isBest` and 6 not, values in [0, 1], deterministic per seed. It draws `redness` then
  `damage` from the generator in the same order as before (`(nextUnit() + 1) / 2` each).
- Renames (behaviour the same, names follow the new idea). `1` means **best** in the network target:

| Old | New |
|---|---|
| `Apple.size` | `Apple.damage` |
| `Apple.isRipe` | `Apple.isBest` |
| `LabelledApple.saidRipe` | `LabelledApple.saidBest` |
| `TeachingSession.label(ripe:)` | `TeachingSession.label(best:)` |
| `PipGuess.ripeProbability` / `saysRipe` | `PipGuess.bestProbability` / `saysBest` |

  `GameFlow` (autoplay) labels with `apple.isBest`. `GameFlow.freshBrain()` still
  `NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)`.
- `Exam.newApples` (ids 100...105):

| id | redness | damage | best |
|---|---|---|---|
| 100 | 0.90 | 0.05 | yes |
| 101 | 0.90 | 0.70 | no (red but damaged) |
| 102 | 0.10 | 0.05 | no (clean but green) |
| 103 | 0.20 | 0.80 | no |
| 104 | 0.75 | 0.20 | yes |
| 105 | 0.40 | 0.30 | no |

- `Exam.unvariedExamples` (the "bad data" Pip sees only red apples; `input` is `[redness, damage]`):
  `([0.85, 0.05] → 1)`, `([0.80, 0.15] → 1)`, `([0.90, 0.10] → 1)`,
  `([0.85, 0.70] → 0)`, `([0.80, 0.85] → 0)`, `([0.90, 0.60] → 0)`.
  `Exam.unvariedPip()` is unchanged (2-4-1, seed 2026, `train(on:learningRate: 2.0, epochs: 300)`).
  Checked offline: it gets exam apples 100, 101, 103, 104 right and 102 and 105 wrong (4 of 6),
  because it never saw a green apple.

### Apple art (`PixelArt`, Design draws it)
- 6 new 12 × 12 sprites, existing palette keys only: `appleRedFew`, `appleOrangeFew`,
  `appleGreenFew`, `appleRedMany`, `appleOrangeMany`, `appleGreenMany`.
  The existing `appleRed`, `appleOrange`, `appleGreen` are the **undamaged** ones.
  "Few" = a few holes or bruises; "Many" = clearly eaten and bruised. Each reads at scale 3
  (36 pt). Reference: round 3's tomato hole sprites in git history (`b7993b2`) adapted to the apple.
- All 9 are listed in `PixelArt.all`.
```swift
/// Same buckets as Apple.spokenDescription: redness picks the colour, damage picks undamaged / few / many.
static func apple(redness: Double, damage: Double) -> PixelSprite
```
  `apple(redness:)` stays and means undamaged (title and wrap-up props).

### Apple scale (`AIRPGTheme.AppleScale`)
Every apple is drawn at one fixed integer scale per place. Remove `small`, `medium`, `big`,
`forSize`, `forCard`, `forMiniCard`, `forExample`. Add (CGFloat, integers; Design may adjust
the values but the order must hold):
```swift
static let teach: CGFloat      // was 6 / 8 / 10        (suggest 8)
static let card: CGFloat       // Test cards, was 4 / 5 / 6 (suggest 5)
static let miniCard: CGFloat   // "Unvaried Pip" cards, was 2 / 3 / 4 (suggest 3)
static let example: CGFloat    // Train example cards, was 2 / 3 / 4 (suggest 3)
```
`exampleSlot` stays. Order: `teach >= card >= miniCard >= example >= 2`.

### Screens
- Teach (`teach.apple`), the apples peeking out of the baskets, Train example cards, Test
  cards and Unvaried cards all draw `PixelArt.apple(redness:damage:)`. Nothing varies in size any more.
- Train brain: the second input label is `damage` (was `size`); its readout is `damage NN%`
  (`BrainReadout.inputText(name: "damage", value:)`). Identifier `train.brainInput.size`
  becomes `train.brainInput.damage`. `train.brainInput.red` and `train.brainOutput` are unchanged.
  The `ripe?` label and every other word is spec 014.
- `train.example.<i>` labels keep their shape; the description part now holds the damage word
  (`Apple: red, undamaged, taught ripe, Pip agrees`). The words ripe / not yet change in 014.
- Test: the `badDataLine` and card words are spec 014.

## Acceptance criteria
1. `Apple(id:redness:damage:)`: `isBest` is true for `(0.9, 0.1)` and `(0.8, 0.39)`, false for `(0.9, 0.5)`, `(0.5, 0)`, `(0.3, 0)` and `(0.4, 0.0)`. At the line (`redness - damage == 0.4`) it is false.
2. `features == [redness, damage]`; `spokenDescription` is `Apple: red, undamaged` for `(0.9, 0.1)`, `Apple: orange, a few holes` for `(0.5, 0.5)`, `Apple: green, many holes` for `(0.1, 0.9)`. Cut points: `0.333 → undamaged`, `0.334 → a few holes`, `0.666 → a few holes`, `0.667 → many holes`.
3. `Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed)`: 12 apples, ids 0...11, exactly 6 best and 6 not best, all values in [0, 1], every apple `abs(redness - damage - 0.4) >= 0.15`; same seed gives the same batch; a different seed gives a different batch.
4. Golden values for the default seed (tolerance 0.01): apple 0 is `(0.79, 0.73)` not best; apple 1 is `(0.95, 0.80)` not best; apple 2 is `(0.33, 0.23)` not best; apple 6 is `(0.69, 0.13)` best.
5. Training: a `TrainingSession` on the 12 taught-correctly examples of that batch (`target` 1 for best), from `GameFlow.freshBrain()`, after one `trainRound()` has `accuracy == 1.0` and `oopsPercent <= 10`.
6. `Exam.newApples` equals the table above (ids, redness, damage). A network trained with one `trainRound()` as in criterion 5 gets all 6 right (`Exam.score == 6`).
7. `Exam.unvariedPip()`: `Exam.score(Exam.guesses(of: unvariedPip)) == 4`; guesses 102 and 105 are wrong and the other four are right.
8. `PixelArt.apple(redness:damage:)` returns `appleRed` for `(0.9, 0.0)`, `appleRedFew` for `(0.9, 0.5)`, `appleRedMany` for `(0.9, 0.9)`, the Orange variants for redness 0.5 and the Green variants for redness 0.1 at the same damage levels. `apple(redness:)` still returns the undamaged sprite. The 6 new sprites are 12 × 12, are in `PixelArt.all`, and differ from each other and from the undamaged ones.
9. `AppleScale` has the four constants as integers in the stated order, and `forSize`, `forCard`, `forMiniCard`, `forExample`, `small`, `medium`, `big` no longer exist.
10. UI, `-startStage teach -skipIntros`: the `teach.apple` label contains `undamaged`, `a few holes` or `many holes` and no `small`, `medium` or `big`; across the 12 apples at least two different damage words appear.
11. UI, `-startStage train -skipIntros`: `train.brainInput.damage` exists with a label matching `damage <0-100>%`; `train.brainInput.size` does not exist; `train.brainInput.red` and `train.brainOutput` still exist; every `train.example.<i>` label contains a damage word and none contains `small`, `medium` or `big`.
12. UI, `-startStage test`: each `test.card.<i>` label starts with `Apple: ` and contains a damage word; none contains `small`, `medium` or `big`.
13. Visual review (Design): no apple differs in size; the three damage levels differ at a glance on a Teach apple, a Train card and a Test card; holes still read on the smallest card; nothing is clipped on the team's iPhones; the baskets still show their apples.
14. Specs 001 to 012 behaviour is otherwise unchanged (old tests that read `size`, `isRipe`, `forSize` and friends are updated by QA).

## Out of scope
Words ripe / not yet / best (014), button size (015), new characters or story, new screens,
tomatoes, a third input, changes to the network shape or the learning rate.
