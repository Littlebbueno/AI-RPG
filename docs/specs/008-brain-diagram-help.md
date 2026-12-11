# 008 · Explain Pip's brain diagram

Issue: #14 · Round 2, item 3 · Amends 004 (Train scene) and 007 (TrainHelp) · Builds on 006
Visual reference: Design adds `design/screens/09-brain-*.png` and a section in `design/README.md`. Design decides the look.

## Context
The player did not understand the network drawing in the Train scene. A layperson
needs to know, without math:
- **dots = neurons**: left = what Pip sees in the apple (red, size), middle = Pip's
  "thinking", right = the answer (ripe or not);
- **lines = connections (weights)**: thicker = stronger, solid pushes toward "ripe",
  dashed pushes toward "not yet";
- **training changes the lines** a little at each step until Pip's answers match the
  player's.

**Product decisions**
- Always visible: a **label over each column** of the diagram and a small **legend**
  for the lines.
- A **guided tour** in Pip's bubble, the first time the Train scene opens: it plays
  **before** the Oops explanation from 007 (brain first, then the meter). While Pip
  talks about one part, that part of the diagram is **highlighted** (Design decides how;
  the other parts may dim).
- A **"?" button** on the brain panel replays the brain tour at any time.
- Same mechanics as 007: Next arrow, Train/Test/"?" disabled while Pip explains,
  "seen" only for the app launch, `-skipIntros` skips it.
- The existing input labels "red", "size" and output label "ripe?" stay.

## User story
As a player who has never seen a neural network, I read the labels and Pip's short
tour, and I can say what the dots and lines mean and what training changes.

## Contract

### Core changes (`AI RPG/Core/`, amends 007)

```swift
nonisolated enum HelpTopic: String, CaseIterable, Sendable {
    case brain, oops
}

/// Part of the diagram that the view highlights while Pip says a line.
nonisolated enum BrainPart: String, CaseIterable, Sendable {
    case inputs, hidden, output, connections
}

nonisolated enum TrainHelp {
    static func lines(for topic: HelpTopic) -> [String]
    /// Now [.brain, .oops].
    static let introTopics: [HelpTopic]
    static var introLines: [String] { get }
    /// The part highlighted while line `index` of `topic` shows; nil = no highlight.
    /// For .brain: [nil, .inputs, .hidden, .output, .connections, .connections].
    /// For .oops: always nil. Out-of-range index: nil.
    static func focus(for topic: HelpTopic, line index: Int) -> BrainPart?
}
```

Exact lines for `.brain`:
1. `This is my brain! Each dot is a neuron, a tiny part that holds a number.`
2. `Left dots: what I see in an apple, how red it is and how big it is.`
3. `Middle dots: my thinking. Each one mixes red and size in its own way.`
4. `Right dot: my answer. When it glows, I say ripe!`
5. `Lines are connections. Thicker means stronger. Solid pushes toward ripe, dashed toward not yet.`
6. `Training changes the lines a little at each step, until my answers match yours.`

The `.oops` lines stay as in 007.

### Screen (Train)
- Column labels over the diagram, left to right: `What Pip sees`, `Thinking`, `Answer`.
- Legend near the panel showing a sample solid line, a sample dashed line and thin vs.
  thick, with short words (Design picks them).
- `train.brainHelp` shows the `.brain` lines with `train.dialogueNext`, like `train.oopsHelp`.
- While a `.brain` line shows (intro or "?"), the part from `TrainHelp.focus` is highlighted.
- Disabled while any help sequence shows: `train.train`, `train.test`, `train.oopsHelp`,
  `train.brainHelp`. `train.brainHelp` is also disabled while a round runs.
- `train.brain` keeps its identifier and label. The panel may become an accessibility
  container so that the new labels can be found inside it.

### Accessibility identifiers (new)

| Element | Identifier | Notes |
|---|---|---|
| Inputs column label | `train.brainLabel.inputs` | text `What Pip sees` |
| Middle column label | `train.brainLabel.hidden` | text `Thinking` |
| Output column label | `train.brainLabel.output` | text `Answer` |
| Line legend | `train.brainLegend` | label `Solid line pushes toward ripe. Dashed line pushes toward not yet. Thicker line is stronger.` |
| "?" on the brain panel | `train.brainHelp` | button, label `What is Pip's brain?`, at least 44×44 pt |

## Acceptance criteria
1. `TrainHelp.lines(for: .brain)` equals the 6 exact lines above; `lines(for: .oops)` is unchanged from 007.
2. `TrainHelp.introTopics == [.brain, .oops]`, so `introLines` has 8 lines: the 6 brain lines, then the 2 oops lines.
3. `TrainHelp.focus(for: .brain, line:)` for 0…5 is `nil, .inputs, .hidden, .output, .connections, .connections`; for 6 and −1 it is nil; for `.oops` lines 0 and 1 it is nil.
4. Launching with `-startStage train -skipIntros`: `train.brainLabel.inputs`, `.hidden`, `.output` exist with the exact texts, and their frames are ordered left to right (`inputs.midX < hidden.midX < output.midX`).
5. Their frames are horizontally inside the frame of `train.brain` (minX ≥ brain.minX, maxX ≤ brain.maxX), and each label's midY is above the brain's midY.
6. `train.brainLegend` exists with the exact label above.
7. `train.brainHelp` exists with label `What is Pip's brain?` and a frame at least 44×44 pt.
8. Launching with `-startStage train` (no `-skipIntros`): the dialogue starts at the first `.brain` line; tapping `train.dialogueNext` goes through all 8 `introLines` in order; after the last tap the dialogue is `Press Train and watch my brain learn!` and `train.train` is enabled.
9. With `-skipIntros`, tapping `train.brainHelp` shows the 6 brain lines in order, then the normal line again.
10. While any help sequence shows, `train.train`, `train.test`, `train.oopsHelp` and `train.brainHelp` are disabled; while a round runs `train.brainHelp` is disabled, and it is enabled again after the round.
11. Spec 004 criteria 10–13 and 15–16 and all criteria of 006 and 007 still hold (with `-skipIntros` where needed; 007's intro criteria now go through the 8 `introLines`).
12. During the brain tour, the highlighted part matches `focus` (inputs on line 2, middle on line 3, answer on line 4, lines on lines 5–6), visibly and not by colour alone (visual review).
13. Labels, legend and "?" fit on the team's iPhones without scrolling and keep the diagram readable (visual review against Design's reference).

## Out of scope
Showing weight numbers, tapping a single neuron or line for details, the brain on the
Wrap-up screen, explaining the Oops chart separately.
