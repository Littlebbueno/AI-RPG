# 003 · Teach scene: Pip meets the apples

Issue: #3 · MVP item 3 · Builds on 001 (network core) and 002 (sprites, GameFlow)

## Context
After **Start**, Pip wakes up in the orchard with an empty brain. The player is the
teacher: Pip is shown apples one at a time and the player drops each into the
**"Ripe"** or **"Not yet"** basket. Every answer becomes a labelled example (input
`[redness, size]`, target `[1]` for ripe, `[0]` for not yet) that Pip will train on
in spec 004. Pip believes whatever the player teaches: wrong labels are allowed and
become "bad data" that later scenes reveal.

Learning moment: *a neural network learns from examples, not from rules someone wrote.*

**Product decisions**
- Truth rule of the orchard: an apple is ripe when `redness + size > 1.0`.
  The player is told in plain words: "Ripe apples are red and big."
- One teaching round = 12 apples (6 ripe, 6 not yet, in mixed order). The player
  must label at least 6 before **Train** unlocks, and may label all 12.
- Pip does not judge answers (it does not know the truth yet).

## User story
As a player, I meet Pip, read a short friendly intro, and teach Pip by sorting
apples into two baskets, then press Train when I've given enough examples.

## Contract

### Core types (`AI RPG/Core/`, `nonisolated` + `Sendable`)

```swift
nonisolated struct Apple: Identifiable, Equatable, Sendable {
    let id: Int
    let redness: Double   // 0 (green) … 1 (deep red)
    let size: Double      // 0 (tiny) … 1 (big)
    init(id: Int, redness: Double, size: Double)
    /// Truth rule: redness + size > 1.0
    var isRipe: Bool { get }
    /// [redness, size]
    var features: [Double] { get }
    /// Words, not colour: "Apple: <colour>, <size>"
    /// colour: redness < 1/3 → "green", < 2/3 → "orange", else "red"
    /// size:   size < 1/3 → "small", < 2/3 → "medium", else "big"
    /// e.g. Apple(id: 0, redness: 0.9, size: 0.2) → "Apple: red, small"
    var spokenDescription: String { get }
}

nonisolated enum Orchard {
    /// 12 apples, ids 0…11 in order, exactly 6 ripe and 6 not ripe, every value in [0, 1],
    /// none with |redness + size − 1.0| < 0.15 (clear examples). Built only from
    /// SeededGenerator(seed:), so the same seed gives the same apples.
    static func teachingBatch(seed: UInt64) -> [Apple]
    /// Seed the app uses for the teaching round.
    static let defaultTeachingSeed: UInt64 = 2026
}

nonisolated struct LabelledApple: Equatable, Sendable {
    let apple: Apple
    let saidRipe: Bool
    /// saidRipe == apple.isRipe
    var isCorrect: Bool { get }
}

nonisolated struct TeachingSession: Equatable, Sendable {
    static let minimumExamples = 6
    init(apples: [Apple])
    private(set) var apples: [Apple]
    private(set) var labelled: [LabelledApple]
    /// First apple not labelled yet; nil when all are labelled.
    var currentApple: Apple? { get }
    /// Labels currentApple and moves on. Does nothing if currentApple is nil.
    mutating func label(ripe: Bool)
    /// Removes the last label (that apple becomes current again). Does nothing if none.
    mutating func undo()
    var canTrain: Bool { get }          // labelled.count >= minimumExamples
    var isFinished: Bool { get }        // currentApple == nil
    var mistakeCount: Int { get }       // labelled where !isCorrect
    /// One TrainingExample per labelled apple, in order: input features, target [1] or [0].
    var examples: [TrainingExample] { get }
}
```

### GameFlow additions (amends 002, same type)

```swift
// in GameFlow:
var teaching: TeachingSession   // initially TeachingSession(apples: Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed))
var brain: NeuralNetwork        // initially NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)
// restart() also resets teaching and brain to these initial values.
```

### Launch argument (for UI tests, applies to the whole app)
`-startStage <title|teach|train|test|wrapUp>` makes `GameFlow` start at that stage
(default `title`). Example: `app.launchArguments = ["-startStage", "teach"]`.

### Screen
Layout and art come from Design's reference for this scene. Top: Pip with a speech
bubble. Middle: the current apple (pixel sprite; tint shows redness, sprite scale
shows size). Bottom: two baskets as big buttons, a progress text, Undo, and Train.

Intro dialogue (one bubble at a time, tap the bubble or `teach.dialogueNext` to continue):
1. "Beep! I'm Pip. My brain is brand new… it knows nothing yet."
2. "Can you teach me which apples are ripe?"
3. "Tip: ripe apples are red and big. Drop each apple in a basket!"

The baskets are disabled until the intro is finished. After the intro the bubble
shows "Ripe or not yet?" while labelling, and "I think I've got enough examples. Let's train!"
once `canTrain` is true.

### Accessibility identifiers

| Element | Identifier | Notes |
|---|---|---|
| Screen container | `teach.screen` | |
| Pip sprite | `teach.pip` | label `Pip, a tiny robot` |
| Speech bubble text | `teach.dialogue` | current line, exact text above |
| Next-line button | `teach.dialogueNext` | label `Next`; exists only during the intro |
| Current apple | `teach.apple` | label = `currentApple.spokenDescription`; absent when finished |
| "Ripe" basket button | `teach.ripe` | label `Ripe` |
| "Not yet" basket button | `teach.notYet` | label `Not yet` |
| Progress text | `teach.progress` | `"<labelled> of 12 apples sorted"` |
| Undo button | `teach.undo` | label `Undo`; disabled when nothing labelled |
| Train button | `teach.train` | label `Train Pip`; disabled until `canTrain` |

## Acceptance criteria
1. `Apple(id: 0, redness: 0.8, size: 0.3).isRipe == true`; `Apple(id: 0, redness: 0.5, size: 0.5).isRipe == false`; `features == [redness, size]`.
2. `spokenDescription`: (0.9, 0.2) → "Apple: red, small"; (0.1, 0.9) → "Apple: green, big"; (0.5, 0.5) → "Apple: orange, medium".
3. `Orchard.teachingBatch(seed: s)` for seeds 1, 2, 2026: 12 apples, ids 0…11, exactly 6 ripe, all values in [0, 1], all with |redness + size − 1| ≥ 0.15.
4. Same seed → equal arrays; seeds 1 and 2 → different arrays.
5. New `TeachingSession(apples: batch)`: `currentApple == batch[0]`, `labelled` empty, `canTrain == false`, `isFinished == false`, `examples` empty.
6. After `label(ripe: true)`: `labelled == [LabelledApple(apple: batch[0], saidRipe: true)]`, `currentApple == batch[1]`.
7. After 6 labels `canTrain == true`; after 12 `isFinished == true`, `currentApple == nil`, and another `label` changes nothing.
8. `undo()` removes the last label and makes that apple current; `undo()` on an empty session changes nothing.
9. `mistakeCount` counts labels where `saidRipe != apple.isRipe`.
10. `examples` has one entry per label, in order, with `input == apple.features` and `target == [1]` (said ripe) or `[0]`.
11. `GameFlow().teaching` uses `Orchard.teachingBatch(seed: 2026)`; `GameFlow().brain == NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)`; `restart()` resets both.
12. Launching with `-startStage teach` shows `teach.screen` directly; with `-startStage train` it shows the train screen (placeholder until 004).
13. From the title, tapping `title.start` shows `teach.screen`, with `teach.dialogue` showing intro line 1.
14. Tapping `teach.dialogueNext` twice shows lines 2 and 3; tapping it a third time ends the intro (`teach.dialogueNext` gone, dialogue "Ripe or not yet?"). During the intro `teach.ripe` and `teach.notYet` are disabled.
15. After the intro: tapping `teach.ripe` or `teach.notYet` updates `teach.progress` ("1 of 12 apples sorted", …) and changes the `teach.apple` label to the next apple's description (when it differs).
16. `teach.train` is disabled until 6 apples are sorted, then enabled, and the dialogue becomes "I think I've got enough examples. Let's train!".
17. `teach.undo` is disabled at 0 sorted; tapping it after sorting decrements `teach.progress`.
18. After 12 sorted, `teach.apple` is absent and both baskets are disabled.
19. Tapping enabled `teach.train` moves to the train stage (placeholder `placeholder.train` until 004). The labelled examples stay in `GameFlow.teaching`.
20. The apple sprite never relies on colour alone: size is also shown by scale, and VoiceOver reads `spokenDescription`. (Visual review.)

## Out of scope
Training and the brain visualisation (004), testing on new apples and wrap-up (005),
drag-and-drop (tapping baskets is enough; a drop animation is welcome), sound.
