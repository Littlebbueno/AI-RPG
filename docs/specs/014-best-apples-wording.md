# 014 · Pip picks only the best apples (best / not best)

Issue: #42 · Round 5, item 2 · Amends 003, 004, 005, 007, 008, 010, 012 · Builds on 013 (damage) · Pip and apples stay

## Context
Owner feedback: it must be explicit that Pip picks **only the best apples**: red and
undamaged. So "ripe / not yet" becomes **"best / not best"** everywhere the player reads or
hears it. This spec is **only words and identifiers**: same screens, same lines count, same
buttons. The rule, the numbers and the Swift names are spec 013.

## Contract

### Words (exact)
| Where | Old | New |
|---|---|---|
| Teach baskets | `Ripe` / `Not yet` | `Best` / `Not best` |
| `TeachView.askLine` | `Ripe or not yet?` | `Best apple, or not?` |
| Test cards (`GuessCard`, `MiniGuessCard`) answer | `Ripe` / `Not yet` | `Best` / `Not best` |
| Test card VoiceOver | `... Pip says ripe|not yet, N% sure. ...` | `... Pip says best|not best, N% sure. ...` |
| Train card VoiceOver | `..., taught ripe|not yet, Pip agrees|disagrees` | `..., taught best|not best, Pip agrees|disagrees` |
| Brain output readout (`train.brainOutput`) | `ripe? NN%` | `best? NN%` |
| Legend items (`train.brainLegend`) | `ripe` / `not yet` | `best` / `not best` |

### Accessibility identifiers
`teach.ripe` → `teach.best`, `teach.notYet` → `teach.notBest`. Every other identifier is unchanged.
Basket buttons keep their label equal to their title (`Best`, `Not best`).

### Teach intro (`TeachView.introLines`, 3 lines; line 1 unchanged)
1. `Beep! I'm Pip. My brain is brand new… it knows nothing yet.`
2. `Help me pick only the best apples! I see two numbers: how red and how damaged.`
3. `Tip: the best apples are red and undamaged. Drop each apple in a basket!`

### Help lines (`TrainHelp`, same counts, `focus(for:line:)`, `lineStarts`, `introTopics` unchanged)
`.brain` (6 lines):
1. `This is my brain! Each dot is a neuron, a tiny part that holds a number.` (unchanged)
2. `Left dots: the two numbers I see in an apple, how red and how damaged. Tap an apple to see them.`
3. `Middle dots: my thinking. The brighter a dot, the bigger its number.` (unchanged)
4. `Right dot: my answer, how sure I am it is a best apple. Bright means best!`
5. `Lines are connections. Solid pushes to best, dashed to not best. Thicker is stronger.`
6. `Training changes the lines a little at each step, until I pick the same best apples as you.`

`.oops` (2 lines): both unchanged (spec 012 line 2 already says "check marks show we agree").

Legend label (`train.brainLegend`): `Solid line pushes toward best. Dashed line pushes toward not best. Thicker line is stronger. Brighter dot means a bigger number.`

Design measures each line in the 6-line bubble as in 012; if one does not fit, Produto amends
it, the meaning stays ("pick only the best, red and undamaged").

### Test and wrap-up
- `TestView.badDataLine`: `This Pip only ever saw red apples. Now it thinks any clean apple is best!`
- `WrapUpView.lines[3]`: `Your turn! I read a few sentences. Which word comes next? Best apples are red and…`
  (other wrap-up lines unchanged; the green-apple line stays).
- `NextWordModel.pipSentences` (Core, same 6 sentences count):
  `best apples are red and clean`, `best apples are sweet and clean`, `best apples are red and shiny`,
  `green apples are hard and sour`, `pip likes red apples`, `pip sorts apples into baskets`.
  So `guesses(after: "and")` is `clean` 50%, then `shiny` 25% and `sour` 25% (ties by word, as before).
  The wrap-up star goes next to the top word, now `clean`.

### README
README intro: replace "which apples are ripe" with "which apples are the best: red and undamaged". Nothing else in README changes.
(The agent table and the experiment text stay as they are.)

## Acceptance criteria
1. UI, `-startStage teach -skipIntros`: `teach.best` and `teach.notBest` exist with labels `Best` and `Not best`; `teach.ripe` and `teach.notYet` do not exist. Tapping `teach.best` then `teach.notBest` counts two apples sorted and `teach.progress` updates as before.
2. `TeachView.introLines` equals the three lines above; `TeachView.askLine == "Best apple, or not?"`; no teach text contains `ripe`, `Ripe`, `big` or `size`.
3. UI, `-startStage teach` (with intro): the intro bubble shows those 3 lines in order, the same Next flow as before.
4. UI, `-startStage train -skipIntros`: every `train.example.<i>` label ends `taught best, Pip agrees|disagrees` or `taught not best, Pip agrees|disagrees`; none contains `ripe`.
5. UI, Train: `train.brainOutput` label matches `best? <0-100>%`; `train.brainLegend` label equals the legend text above; no readout or legend text contains `ripe`.
6. `TrainHelp.lines(for: .brain)` equals the six lines above and `.oops` is unchanged; `introLines` count is 8; `lineStarts == [0, 6]`; `focus` is still `[nil, .inputs, .hidden, .output, .connections, .connections]`.
7. UI, Train: tapping the brain `?` plays the six lines in order with the same highlights as before, and the oops `?` plays its two lines; the bubble shows each line fully (no cut text) on the team's iPhones.
8. UI, `-startStage test`: each `test.card.<i>` label contains `Pip says best` or `Pip says not best`; none contains `ripe` or `not yet`. After the bad-data reveal (`test.badData`) the dialogue equals `badDataLine` above and each `test.badCard.<i>` label says `best` or `not best`.
9. `WrapUpView.lines[3]` and `badDataLine` equal the texts above. `NextWordModel(sentences: NextWordModel.pipSentences).guesses(after: "and")` is exactly `clean` 0.5, `shiny` 0.25, `sour` 0.25 in that order. UI, `-startStage wrapUp`: the word buttons are `wrap.word.clean`, `wrap.word.shiny`, `wrap.word.sour`; after a pick the dialogue is `"clean" came next most often in what I read. That's next-word guessing!`.
10. Searching all in-game strings and VoiceOver labels of Teach, Train, Test and Wrap-up finds no `ripe`, `Ripe`, `not yet` or `Not yet` (the old tests that read them are updated by QA).
11. README intro says the best apples (red and undamaged) and does not contain `ripe`; the README contains no email address.
12. Visual review (Design): the basket label `Not best` fits its button on the smallest iPhone; the card answer `Not best` fits both Test card sizes at the same text size; the six brain lines and the intro lines fit the bubble.
13. Specs 003 to 013 behaviour unchanged otherwise.

## Out of scope
Rule, numbers and sprites (013), button size (015), new lines or screens, renaming the app or Pip, new characters or story.
