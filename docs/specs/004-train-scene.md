# 004 · Train scene: watch Pip's brain learn

Issue: #5 · MVP item 4 · Builds on 001 (network), 002 (GameFlow, sprites), 003 (teaching examples)
Visual reference: `design/screens/04-train-start.png`, `04-train-running.png`, `04-train-trained.png`, `design/README.md` §7.

## Context
Pip now has the examples the player taught. Pressing **Train** runs real gradient
descent steps of Pip's on-device network (spec 001) and the player **sees** it learn:
connections get thicker or thinner and flip between solid (positive) and dashed
(negative), neurons light up, the **oops meter** (loss) drops, a small chart draws the
oops over time, and a row of the taught apples shows Pip's guesses turning to agree.

Learning moment: *training = make a guess, measure the mistake, nudge the weights, repeat.*

**Product decisions**
- One press of **Train** = one *round* = 30 ticks × 10 steps = 300 gradient steps at
  learning rate 2.0, animated over about 3 seconds (Reduce Motion: no animation, the
  round completes at once). The player can press Train again for more rounds.
- The oops meter shows `oopsPercent` (an untrained Pip shows about 100%, a trained one
  about 0%). Plain words on screen: "Oops meter" (no "loss" jargon in the UI, but the
  VoiceOver hint may say "how wrong Pip's guesses are").
- **Test** unlocks after the first round.

## User story
As a player, I press Train and watch Pip's brain change and its mistakes drop, until
Pip agrees with the examples I taught; then I go test Pip on new apples.

## Contract

### Core (`AI RPG/Core/`, `nonisolated` + `Sendable`)

```swift
nonisolated struct TrainingSession: Equatable, Sendable {
    static let learningRate: Double = 2.0
    static let stepsPerTick = 10
    static let ticksPerRound = 30

    init(network: NeuralNetwork, examples: [TrainingExample])
    private(set) var network: NeuralNetwork
    let examples: [TrainingExample]
    /// Total gradient steps run so far (starts at 0).
    private(set) var stepCount: Int
    /// Starts as [loss of the initial network]; tick() appends the loss after its steps.
    private(set) var lossHistory: [Double]

    /// network.loss(on: examples)
    var currentLoss: Double { get }
    /// min(1, currentLoss / 0.25), as a whole percent: Int((that * 100).rounded())
    var oopsPercent: Int { get }
    /// network.accuracy(on: examples)
    var accuracy: Double { get }
    /// For each example, in order: does Pip's guess (predict ≥ 0.5) match the taught target?
    var agreements: [Bool] { get }

    /// Runs stepsPerTick calls of network.trainStep(on: examples, learningRate: learningRate),
    /// adds stepsPerTick to stepCount, appends currentLoss to lossHistory.
    mutating func tick()
    /// ticksPerRound × tick()
    mutating func trainRound()
}

nonisolated enum BrainVisual {
    /// Connection thickness step: |w| < 0.5 → 1 (weak), |w| < 2.0 → 2, otherwise 3.
    static func thickness(forWeight w: Double) -> Int
    /// w ≥ 0 → true (solid line); w < 0 → false (dashed line).
    static func isPositive(_ w: Double) -> Bool
}
```

### GameFlow additions (amends 002/003, same type)

```swift
// in GameFlow:
private(set) var training: TrainingSession?
/// Called automatically whenever the stage becomes .train (from advance() or -startStage train).
/// If teaching.labelled.count < TeachingSession.minimumExamples, first labels the
/// current apples truthfully (label(ripe: apple.isRipe)) until it has exactly 6.
/// Then sets training = TrainingSession(network: brain, examples: teaching.examples).
func beginTraining()
/// Runs one round on `training` and copies the result into `brain`.
func trainRound()
// restart() sets training to nil.
```
The view may animate a round by calling tick-sized updates on the session itself (for
example, a `Task` that ticks every ~100 ms); the end state must equal
`trainRound()`'s, and `brain` must equal `training.network` when the round ends.

### Screen (layout per Design's reference)
- Top: Pip (`PixelArt.pipThinking` while training, `pipHappy` when accuracy is 1,
  `pip` otherwise) with a speech bubble.
- Brain panel: the 2-4-1 network. Inputs labelled "red" and "size", output "ripe?".
  Every connection drawn with `BrainVisual` thickness and solid/dashed style from the
  current weight; neurons lit by their activation for the **selected** apple.
- Apple row: one small apple per taught example (left to right, in order), each with a
  mark showing whether Pip currently agrees (✓) or not (✗) with the label taught (shape,
  not colour alone). Tapping an apple selects it (the brain shows its activations).
  The first apple is selected initially.
- Oops meter with the percent, a small "oops over time" chart of `lossHistory`, and a
  "Steps: N" text.
- Buttons: **Train** (primary) and **Test** (secondary).

Dialogue (`train.dialogue`), exact texts:
- Before any round: "Press Train and watch my brain learn!"
- While a round runs: "Thinking… nudging my connections!"
- After a round, accuracy 1: "I agree with all your examples now!"
- After a round, accuracy < 1: "I still mix some up. Train me again?"

### Accessibility identifiers

| Element | Identifier | Notes |
|---|---|---|
| Screen container | `train.screen` | |
| Pip sprite | `train.pip` | label `Pip, a tiny robot` |
| Speech bubble text | `train.dialogue` | exact texts above |
| Brain panel | `train.brain` | label `Pip's brain: 2 inputs, 4 hidden neurons, 1 output` |
| Oops meter | `train.oops` | value (accessibilityValue) = `"<oopsPercent>%"`, label `Oops meter` |
| Oops chart | `train.chart` | |
| Step counter text | `train.steps` | text `Steps: <stepCount>` |
| Taught apple i (0-based) | `train.example.<i>` | label `"<spokenDescription>, taught <ripe/not yet>, Pip <agrees/disagrees>"` e.g. `Apple: red, big, taught ripe, Pip agrees` |
| Train button | `train.train` | label `Train`; disabled while a round runs |
| Test button | `train.test` | label `Test Pip`; disabled until stepCount > 0 and while a round runs |

## Acceptance criteria
1. A new `TrainingSession` has `stepCount == 0`, `lossHistory == [network.loss(on: examples)]`, and `network` equal to the one passed in.
2. `tick()` equals 10 manual `trainStep(on:learningRate: 2.0)` calls on a copy of the network (`==`), adds 10 to `stepCount`, appends exactly one value (the new `currentLoss`) to `lossHistory`.
3. `trainRound()` adds 300 to `stepCount` and 30 entries to `lossHistory`.
4. `oopsPercent`: loss 0.25 or more → 100; loss 0.125 → 50; loss 0 → 0 (check via networks/examples that give those losses, or via the formula on `currentLoss`).
5. `agreements[i] == ((network.predict(examples[i].input)[0] >= 0.5) == (examples[i].target[0] >= 0.5))`.
6. With 6 truthfully labelled apples (any batch from `Orchard.teachingBatch`) and `GameFlow().brain`, one `trainRound()` gives `accuracy == 1.0` and `currentLoss < 0.05`, and `currentLoss` is lower than `lossHistory[0]`.
7. `BrainVisual.thickness`: 0.1 → 1, −0.49 → 1, 0.5 → 2, −1.9 → 2, 2.0 → 3, −5 → 3. `isPositive`: 0 → true, 0.3 → true, −0.3 → false.
8. `GameFlow.beginTraining()` with 8 labels uses those 8 examples; with 2 labels it first adds truthful labels up to exactly 6. `training.network == brain`.
9. `GameFlow.trainRound()` makes `brain == training!.network` and `training!.stepCount` grows by 300. `restart()` sets `training` to nil.
10. Launching with `-startStage train` shows `train.screen` with 6 `train.example.*` apples, `train.steps` = "Steps: 0", dialogue "Press Train and watch my brain learn!", `train.test` disabled.
11. Tapping `train.train` disables Train and Test while running; within 6 seconds the round ends, `train.steps` shows "Steps: 300", `train.oops` shows a lower percent than before, and `train.test` is enabled.
12. After a round with truthful examples the dialogue is "I agree with all your examples now!" and every `train.example.*` label ends with "Pip agrees".
13. Coming from Teach (sorted 6+ apples, tapped `teach.train`) shows `train.screen` with one `train.example.*` per sorted apple.
14. Tapping `train.test` moves to the test stage (`placeholder.test` until spec 005).
15. Connections visibly change thickness/style as training runs; solid vs dashed (not colour alone) shows sign. (Visual review.)
16. With Reduce Motion on, a round completes without animation. (Visual review / manual.)

## Out of scope
Testing on new apples, bias demo and wrap-up (005), choosing the learning rate or
network size in the UI, hold-to-train, decision-boundary map.
