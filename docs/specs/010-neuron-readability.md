# 010 · Readable neurons: brightness steps and the numbers

Issue: #33 · Round 4, item 1a · Amends 004 (brain diagram) and 008 (labels) · Pip and apples stay (round 3 was reverted)

## Context
Owner feedback: after training, tapping an **orange** apple lit the "red" input fully, so the
diagram seemed to say the apple was red. Cause: a neuron is on/off (on at activation ≥ 0.35,
halo at ≥ 0.5); orange redness (0.33 to 0.66) looks the same as deep red.

Fix: a neuron's brightness has **5 steps** that follow its value, and the diagram **writes
the numbers** of the selected apple: `redness 50%`, `size 70%`, `ripe? 12%`.
No new characters, screens or story. The game stays short.

## Contract

### Core (`nonisolated`, in `AI RPG/Core/`)
```swift
nonisolated enum BrainReadout {
    /// Brightness step of a neuron: 0 (dark) ... 4 (brightest). Value clamped to 0...1.
    ///  [0, 0.15) -> 0   [0.15, 0.35) -> 1   [0.35, 0.55) -> 2   [0.55, 0.8) -> 3   [0.8, 1] -> 4
    static func level(for activation: Double) -> Int
    static let levelCount = 5
    /// 0...100, `(clamped value * 100).rounded()`
    static func percent(_ value: Double) -> Int
    /// "redness 50%", "size 70%", "ripe? 12%"
    static func inputText(name: String, value: Double) -> String   // "\(name) \(percent)%"
}
```
Names used by the diagram: inputs `redness` and `size`, output `ripe?`.

### Diagram (TrainView)
- Every neuron (inputs, 4 hidden, output) is drawn with its `level`: **five clearly different
  looks** (Design draws them: e.g. 5 sprites or colours from dark to bright; the glow/halo only
  from level 3). Levels 2 and 4 must be easy to tell apart at a glance.
- Next to each input neuron: the text `redness NN%` and `size NN%` (value of the **selected
  apple**); next to the output neuron: `ripe? NN%` (Pip's output for that apple). They update
  when another apple is tapped and after each training round. Design decides the layout (the
  label may wrap into two lines, name over number); it must not clip on the team's iPhones.
- The focus/dim behaviour of the help tour (008) is unchanged.
- The "?" / legend / column labels of 008 are unchanged.

### Accessibility identifiers
| Element | Identifier | Notes |
|---|---|---|
| Redness input readout | `train.brainInput.red` | text and label `redness NN%` |
| Size input readout | `train.brainInput.size` | text and label `size NN%` |
| Output readout | `train.brainOutput` | text and label `ripe? NN%` |
| Brain panel | `train.brain` | label unchanged: `Pip's brain: 2 inputs, 4 hidden neurons, 1 output` |

## Acceptance criteria
1. `BrainReadout.level`: `0 -> 0`, `0.149 -> 0`, `0.15 -> 1`, `0.349 -> 1`, `0.35 -> 2`, `0.549 -> 2`, `0.55 -> 3`, `0.799 -> 3`, `0.8 -> 4`, `1 -> 4`; values below 0 give 0 and above 1 give 4. `levelCount == 5`.
2. An orange apple (redness 0.5) and a red apple (0.9) give different levels (2 and 4); a green one (0.1) gives 0.
3. `percent(0.5) == 50`, `percent(0.704) == 70`, `percent(0.125) == 13` (rounded), `percent(-1) == 0`, `percent(2) == 100`.
4. `inputText(name: "redness", value: 0.5) == "redness 50%"`; `inputText(name: "ripe?", value: 0.12) == "ripe? 12%"`.
5. UI, `-startStage train -skipIntros`: `train.brainInput.red`, `train.brainInput.size` and `train.brainOutput` exist. Tapping `train.example.<i>` for each apple of `Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed)` makes `train.brainInput.red` read `redness <percent(redness)>%` and `train.brainInput.size` read `size <percent(size)>%` for that apple.
6. After tapping an example, `train.brainOutput` reads `ripe? NN%` with NN equal to `percent` of `GameFlow().brain.predict(that apple's features)[0]` before training (initial network, seed 2026), and after one `train.train` round it changes to the trained network's value (use `TrainingSession` in a unit test for the expected number).
7. The three readouts are left of / right of the neurons they name: `train.brainInput.red` and `.size` are ordered top to bottom and sit left of the hidden column; `train.brainOutput` sits right of it. Their frames are inside `train.brain`.
8. Visual review (Design): five distinguishable steps for the neurons; an orange apple no longer looks like a red one in the input neurons; readouts legible and not clipped on the team's iPhones.
9. Specs 004 to 009 behaviour is unchanged otherwise (help tour, legend, labels, training numbers).

## Out of scope
Apple sizes on cards (011), the new help lines (012), changing the network, new screens.
