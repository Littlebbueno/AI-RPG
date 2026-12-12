# 011 · Apples show their size on the Train cards

Issue: #34 · Round 4, item 1b · Amends 004 · Pip and apples stay

## Context
Owner feedback: in Train, every example card draws the same apple, so when the "size" input
neuron lights up nothing on screen explains it. Teach (spec 003: `AppleScale.forSize`, 6/8/10)
and Test (spec 005: `forCard` 4/5/6 and `forMiniCard` 2/3/4) **already** draw small, medium
and big apples. Only the Train example cards ignore size. The title and wrap-up props are
decorative samples and stay as they are.

## Contract

### Design token (`AIRPGTheme.AppleScale`, `AI RPG/Design/AIRPGTheme.swift`)
```swift
/// Train example cards: 24 / 36 / 48 pt apples (12 px sprite at scale 2 / 3 / 4).
/// Same buckets as Apple.spokenDescription: small < 1/3, medium < 2/3, else big.
static func forExample(_ size: Double) -> CGFloat   // 2, 3 or 4
```

### Train example card
- `ExampleCard` receives the apple's size (`session.examples[i].input[1]`) and draws the apple
  at `AppleScale.forExample(size)`, still tinted by redness.
- All apples **stand on the same baseline** in a fixed-height slot (48 pt) so the cards and
  the ✓/✗ marks do not move when sizes differ.
- The row's minimum card width becomes **48 pt** so the big apple fits. The row already scrolls
  sideways when the cards do not fit; no other layout change. Selection, the ✓/✗ marks,
  `train.example.<i>` identifiers and labels are unchanged (the label already says small,
  medium or big).

## Acceptance criteria
1. `AppleScale.forExample`: `0 -> 2`, `0.333 -> 2`, `0.334 -> 3`, `0.666 -> 3`, `0.667 -> 4`, `1 -> 4` (same cut points as `spokenDescription`: below 1/3 small, below 2/3 medium).
2. For the 12 apples of `Orchard.teachingBatch(seed: Orchard.defaultTeachingSeed)`, `forExample(apple.size)` agrees with the size word of `spokenDescription` (2 = small, 3 = medium, 4 = big).
3. UI, `-startStage train -skipIntros`: every `train.example.<i>` label still ends `taught ripe|not yet, Pip agrees|disagrees` and contains `small`, `medium` or `big` as before.
4. UI: there are at least two different size words among the 12 example labels (the batch is varied), so the cards are not all drawn alike.
5. UI: all `train.example.<i>` buttons are at least 44×44 pt and at least 48 pt wide; scrolling the row reaches the last card.
6. Tapping a card still selects it (`isSelected`) and the brain readouts of spec 010 change.
7. Visual review (Design): a small, a medium and a big apple on the same row differ at a glance, bottoms aligned, ✓/✗ marks in line, nothing clipped on the team's iPhones; Teach and Test unchanged.
8. Specs 003 to 010 behaviour unchanged otherwise.

## Out of scope
Title and wrap-up props, new art, sprite redraws, Teach and Test cards (already sized), the help lines (012).
