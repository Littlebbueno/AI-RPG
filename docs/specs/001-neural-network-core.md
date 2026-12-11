# 001 · Neural network core (pure Swift)

Issue: #1 · MVP item 2 (built first: it needs no design and unblocks every scene)

## Context
The robot **Pip** is the hero of the game, and Pip's brain is a real, tiny neural
network that trains on the device. This spec delivers only that brain: plain Swift
types with no UI and no dependency on design work.

**Product decision (game theme, for all later specs):** Pip works in a small orchard
and learns to sort **apples** into two baskets, **"Ripe"** and **"Not yet"**. Each
apple has two features, each a number from 0 to 1: **redness** (0 = green,
1 = deep red) and **size** (0 = tiny, 1 = big). So the game network has 2 inputs,
a small hidden layer, and 1 output (the chance the apple is ripe). The core below is
generic (any small sizes) so later scenes, and the final next-word moment, can reuse it.

## User story
As the game, I need a small multilayer network (MLP) that I can create from a seed,
ask for guesses, measure the mistake of, and train step by step, so the player
can watch Pip learn in real time.

## Contract

### Files and isolation
- Put the code in `AI RPG/Core/` (for example `NeuralNetwork.swift`, `SeededGenerator.swift`).
- The project uses `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`. Declare every type
  below `nonisolated` (and `Sendable`) so it can be used from any context.
  Tests may still mark suites `@MainActor`; both must compile.
- Only Foundation (or the Swift standard library). No UI imports in `Core/`.

### Public API (tests may call exactly this)

```swift
/// SplitMix64. Deterministic random numbers from a seed.
nonisolated struct SeededGenerator: RandomNumberGenerator, Sendable {
    init(seed: UInt64)
    mutating func next() -> UInt64
    /// Uniform Double in [-1, 1): Double(next() >> 11) * 0x1p-53 * 2 - 1
    mutating func nextUnit() -> Double
}

nonisolated struct TrainingExample: Equatable, Sendable {
    var input: [Double]
    var target: [Double]
    init(input: [Double], target: [Double])
}

nonisolated struct NeuralNetwork: Equatable, Sendable {
    let inputCount: Int
    let hiddenCount: Int
    let outputCount: Int

    /// hiddenWeights[j][i]: weight from input i to hidden neuron j. Size hiddenCount × inputCount.
    var hiddenWeights: [[Double]]
    /// Size hiddenCount.
    var hiddenBiases: [Double]
    /// outputWeights[k][j]: weight from hidden neuron j to output k. Size outputCount × hiddenCount.
    var outputWeights: [[Double]]
    /// Size outputCount.
    var outputBiases: [Double]

    /// Random weights from SeededGenerator(seed:), biases all 0 (see Initialisation).
    init(inputCount: Int, hiddenCount: Int, outputCount: Int, seed: UInt64)

    /// Activations of the hidden layer for one input (for the brain visualisation).
    func hiddenActivations(for input: [Double]) -> [Double]
    /// Output values, each in (0, 1).
    func predict(_ input: [Double]) -> [Double]

    /// Mean squared error (the "oops meter").
    func loss(on examples: [TrainingExample]) -> Double
    /// Fraction (0...1) of examples where every output, thresholded at 0.5, matches its target thresholded at 0.5.
    func accuracy(on examples: [TrainingExample]) -> Double

    /// One full-batch gradient descent step on all examples. Returns the loss AFTER the step.
    @discardableResult
    mutating func trainStep(on examples: [TrainingExample], learningRate: Double) -> Double
    /// Calls trainStep `epochs` times. Returns the loss after the last step.
    @discardableResult
    mutating func train(on examples: [TrainingExample], learningRate: Double, epochs: Int) -> Double
}
```

### Maths (exact behaviour)
- Activation everywhere: sigmoid `σ(z) = 1 / (1 + exp(-z))`.
- Hidden: `h_j = σ( Σ_i hiddenWeights[j][i] · x_i + hiddenBiases[j] )`.
- Output: `y_k = σ( Σ_j outputWeights[k][j] · h_j + outputBiases[k] )`.
- Loss over N examples and K outputs: `L = (1 / (N·K)) · Σ_n Σ_k (y_k − t_k)²`.
  Empty example list: loss is 0 and accuracy is 0.
- `trainStep`: compute the exact gradient of L (as defined above, averaged over the
  whole batch) for every weight and bias with backpropagation, then update all of
  them at once: `p ← p − learningRate · ∂L/∂p`. For reference:
  - `δ_k = (2 / (N·K)) · (y_k − t_k) · y_k · (1 − y_k)` per example
  - `∂L/∂outputWeights[k][j] += δ_k · h_j`, `∂L/∂outputBiases[k] += δ_k`
  - `δ_j = (Σ_k δ_k · outputWeights[k][j]) · h_j · (1 − h_j)` (using weights from before the update)
  - `∂L/∂hiddenWeights[j][i] += δ_j · x_i`, `∂L/∂hiddenBiases[j] += δ_j`
- `train(…, epochs: 0)` leaves the network unchanged and returns the current loss.

### Initialisation
`var g = SeededGenerator(seed: seed)`, then fill `hiddenWeights` row by row
(j = 0…, i = 0…) with `g.nextUnit()`, then `outputWeights` row by row (k, j) the same
way. All biases are 0. Same seed and sizes ⇒ identical network.

### Inputs out of contract
Inputs whose length differs from `inputCount` (or targets from `outputCount`) are a
programmer error (a `precondition` is fine). Tests do not exercise them.

## Acceptance criteria
1. `SeededGenerator(seed: 0)` returns `0xE220A8397B1DCDAF`, `0x6E789E6AA1B965F4`, `0x06C45D188009454F` from its first three `next()` calls.
2. `SeededGenerator(seed: 42)`'s first `next()` is `0xBDD732262FEB6E95`. Two generators with the same seed produce the same sequence.
3. `nextUnit()` always returns values in `[-1, 1)`. For seed 7 its first two values are `-0.22034050321745702` and `-0.9664234109436878` (± 1e-12).
4. `NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: s)` has arrays of the documented shapes, all biases are 0, all weights are in `[-1, 1)`.
5. Two networks built with the same sizes and seed are `==`. Built with seeds 1 and 2, they are `!=`.
6. With every weight and bias set to 0, `predict` returns `[0.5]` for any input (2-1-1 net).
7. Worked example (2-1-1 net): `hiddenWeights = [[1, -1]]`, `hiddenBiases = [0.5]`, `outputWeights = [[2]]`, `outputBiases = [-1]`, input `[1, 0.5]`:
   `hiddenActivations` = `[0.7310585786300049]`, `predict` = `[0.6135163043587272]`, and with target `[1]` the loss is `0.14936964699653602` (all ± 1e-9).
8. Same network and single example, after `trainStep(learningRate: 0.5)`: `hiddenWeights = [[1.0360353158111089, -0.9819823420944456]]`, `hiddenBiases = [0.5360353158111089]`, `outputWeights = [[2.0669947299816145]]`, `outputBiases = [-0.9083592861913176]`, and the returned loss is `0.11996777021011286` (all ± 1e-9).
9. Gradient check: for any small network and dataset, the change made by `trainStep` with learning rate `η` to any single weight or bias equals `−η` times the central finite-difference slope of `loss(on:)` for that parameter (step 1e-5), within 1e-6 relative or absolute.
10. `trainStep` with a small learning rate (0.1) never increases the loss on a fixed dataset for a freshly seeded 2-4-1 network (checked over 100 steps).
11. XOR (`[0,0]→[0]`, `[0,1]→[1]`, `[1,0]→[1]`, `[1,1]→[0]`): for each seed 1…5, a 2-4-1 network trained with `learningRate: 2.0, epochs: 10_000` reaches loss `< 0.01` and accuracy `1.0`.
12. Apples: on a linearly separable apple set (inputs `[redness, size]` in 0…1, target `[1]` ⇔ redness + size > 1.0, at least 20 examples, none closer than 0.1 to the line redness + size = 1.0; e.g. the 6×6 grid in steps of 0.2 minus near-line points), a 2-4-1 network (seed 1) trained with `learningRate: 2.0, epochs: 2_000` reaches accuracy `1.0`.
13. `train(on:learningRate:epochs: 0)` leaves the network `==` to before. Empty dataset: `loss` returns 0, `accuracy` returns 0.
14. `predict` and `hiddenActivations` do not change the network (it is a value type; calls are pure).
15. Speed: training a 2-4-1 network on 20 examples for 1_000 epochs finishes in under 1 second in a Debug build on the simulator.
16. Multi-output: a 3-5-2 network has outputs of length 2, and criterion 9 holds for it.

## Out of scope
UI, apple data generation for the game, saving/loading, ReLU and other activations,
batching/momentum optimisers. Later specs build the scenes on top of this.
