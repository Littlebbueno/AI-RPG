# 012 · Short, clearer lines: how Pip learns

Issue: #35 · Round 4, item 2 · Amends 003 (Teach intro), 007 (Oops help) and 008 (brain help)
Builds on 010 (neuron brightness and numbers).

## Context
Owner feedback: laypeople should understand how training works without long screens.
No new screens, buttons or lines: we **reword the existing help lines** (same count, same
`?` buttons, same tour order and highlights) so they say, in plain words:
1. Teach: you label apples, and Pip sees only **two numbers** per apple (how red, how big).
2. Train: Pip adjusts the lines to agree with you; **Oops goes down**, the **check marks** show agreement.
3. Solid line pushes toward ripe, dashed toward not yet, thicker is stronger.
4. A **brighter dot** means a bigger number.

## Contract (exact texts)

`TeachView.introLines` (3 lines, only line 2 changes):
1. `Beep! I'm Pip. My brain is brand new… it knows nothing yet.` (unchanged)
2. `Can you teach me which apples are ripe? I only see two numbers: how red and how big.`
3. `Tip: ripe apples are red and big. Drop each apple in a basket!` (unchanged)

`TrainHelp.lines(for: .brain)` (6 lines; `focus(for:line:)` unchanged:
`[nil, .inputs, .hidden, .output, .connections, .connections]`):
1. `This is my brain! Each dot is a neuron, a tiny part that holds a number.`
2. `Left dots: the two numbers I see in an apple, how red and how big. Tap an apple to see them.`
3. `Middle dots: my thinking. The brighter a dot, the bigger its number.`
4. `Right dot: my answer, how sure I am the apple is ripe. Bright means ripe!`
5. `Lines are connections. Solid pushes toward ripe, dashed toward not yet. Thicker means stronger.`
6. `Training changes the lines a little at each step, until my answers match yours.`

`TrainHelp.lines(for: .oops)` (2 lines):
1. `See the Oops meter? It shows how wrong my guesses are. Full means very wrong, empty means right!` (unchanged)
2. `Each time you press Train, I nudge my lines to agree with you. The oops shrinks and the check marks show where I agree.`

Legend (`train.brainLegend`, spec 008) label: `Solid line pushes toward ripe. Dashed line pushes toward not yet. Thicker line is stronger. Brighter dot means a bigger number.`
(Design adds the brightness sample to the legend row if it fits; the label is exact either way.)

Nothing else changes: `lineStarts`, `introTopics`, `introLines`, ids, buttons, who speaks.

## Acceptance criteria
1. `TeachView.introLines` equals the 3 lines above.
2. `TrainHelp.lines(for: .brain)` equals the 6 lines above; `.oops` equals the 2 lines above; `introLines.count == 8`; `lineStarts(for: introTopics) == [0, 6]`.
3. `focus(for: .brain, line:)` is `[nil, .inputs, .hidden, .output, .connections, .connections]` for 0...5 and nil for 6; `.oops` always nil.
4. UI, `-startStage teach` (no `-skipIntros`): the first bubble line is line 1; after one tap the bubble reads line 2 above; after another, line 3.
5. UI, `-startStage train` (no `-skipIntros`): the intro shows the 6 brain lines then the 2 oops lines, in order, as in 007 and 008.
6. UI, `-skipIntros`: `train.brainHelp` plays the 6 brain lines and `train.oopsHelp` plays the 2 oops lines.
7. `train.brainLegend` has the exact label above.
8. Every bubble line fits without clipping at the largest Dynamic Type size the app supports (visual review).
9. Specs 003 to 011 otherwise unchanged. QA updates the old tests that read the replaced texts.

## Out of scope
New lines, screens or buttons, new characters or story, changing the network or the numbers.
