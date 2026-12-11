# 005 · Test scene + wrap-up (good data, and the bridge to LLMs)

Issue: #6 · MVP item 5 (last feature of the night) · Builds on 001–004
Visual reference: `design/screens/05-test-*.png`, `06-wrap-*.png`, `design/README.md` §8–9.

## Context
Pip is trained. Now Pip meets **six new apples it has never seen** and guesses each
one. The player sees Pip **generalise** (it learned the idea, not just the examples).
Then the player sees what **bad data** does: a second Pip that was only ever shown red
apples gets fooled by a big green apple. A short wrap-up names what the player just
did and bridges to **LLMs** with a tiny, honest next-word moment.

Learning moments:
- *It generalises to new items it never saw.*
- *Good, varied data matters; unvaried data teaches bad habits.*
- *An LLM is the same idea at huge scale, predicting the next word.*

**Product decisions**
- The six new apples are fixed (below), chosen so they include a big green apple and a
  small red apple: the cases where "big means ripe" fails.
- The bad-data demo uses "Unvaried Pip": the same starting brain (seed 2026) trained
  one round (300 steps, lr 2.0) on six **correctly labelled but all-red** apples. It
  learns "big means ripe" and gets 3 of 6 new apples right (checked with a reference
  simulation: wrong on the big green, the small red and the small orange apple).
- The next-word moment uses a real (tiny) word-counting model on a fixed set of
  sentences, so it is honest: Pip counts which word came next most often.

## User story
As a player, I watch Pip guess new apples and see how well my teaching worked, see how
unvaried examples fool a robot, learn in one minute how this relates to chatbots, pick
Pip's next word, and can play again.

## Contract

### Core (`AI RPG/Core/`, `nonisolated` + `Sendable`)

```swift
nonisolated struct PipGuess: Equatable, Sendable {
    let apple: Apple
    /// network.predict(apple.features)[0]
    let ripeProbability: Double
    var saysRipe: Bool { get }        // ripeProbability >= 0.5
    var isCorrect: Bool { get }       // saysRipe == apple.isRipe
    /// Whole percent of confidence in its answer: Int(((saysRipe ? p : 1 − p) * 100).rounded())
    var confidencePercent: Int { get }
}

nonisolated enum Exam {
    /// Exactly these, in this order (id, redness, size):
    /// (100, 0.90, 0.85) ripe · (101, 0.10, 0.75) not · (102, 0.90, 0.25) ripe
    /// (103, 0.20, 0.20) not · (104, 0.75, 0.60) ripe · (105, 0.40, 0.30) not
    static let newApples: [Apple]
    static func guesses(of network: NeuralNetwork, on apples: [Apple] = newApples) -> [PipGuess]
    /// Number of correct guesses.
    static func score(_ guesses: [PipGuess]) -> Int
    /// Six correctly labelled, all-red apples, inputs [redness, size] → target:
    /// [0.85, 0.90]→[1], [0.80, 0.65]→[1], [0.90, 0.45]→[1],
    /// [0.85, 0.05]→[0], [0.80, 0.10]→[0], [0.90, 0.00]→[0]
    static let unvariedExamples: [TrainingExample]
    /// NeuralNetwork(inputCount: 2, hiddenCount: 4, outputCount: 1, seed: 2026)
    /// trained with train(on: unvariedExamples, learningRate: 2.0, epochs: 300).
    static func unvariedPip() -> NeuralNetwork
}

nonisolated struct WordGuess: Equatable, Sendable {
    let word: String
    let probability: Double
}

nonisolated struct NextWordModel: Equatable, Sendable {
    /// Lower-cases each sentence and splits it on spaces; counts every pair (word, next word).
    init(sentences: [String])
    /// All words seen right after `word` (case-insensitive), with probability =
    /// count / total count after `word`; sorted by probability descending, ties alphabetical.
    /// Empty if `word` was never followed by anything.
    func guesses(after word: String) -> [WordGuess]
    /// The sentences Pip "read":
    /// "ripe apples are red and big", "ripe apples are sweet and big",
    /// "ripe apples are red and shiny", "green apples are small and sour",
    /// "pip likes red apples", "pip sorts apples into baskets"
    static let pipSentences: [String]
}
```

### GameFlow additions
None required beyond 002–004: the test screen uses `brain`; "Play again" calls
`restart()`. Entering `.test` via `-startStage test` uses `brain` as is (untrained is fine).

### Test screen
- Pip + speech bubble at top.
- **"Show new apples"** button reveals six cards in a 3×2 grid (order of `Exam.newApples`).
  Each card: apple sprite (tint = redness, scale = size), "Ripe"/"Not yet" for what
  Pip says, the confidence percent, and a ✓/✗ mark (`PixelArt.markYes`/`markNo`) for correct/wrong.
- Score text, then the **"What if my examples were bad?"** button. It shows a
  second row of six small cards for Unvaried Pip with its own score.
- **Next** goes to the wrap-up (available after the cards are shown).

Dialogue (`test.dialogue`), exact texts:
- Start: "New apples I've never seen! Let's see what I learned."
- After reveal, score 6: "6 of 6! I learned the idea, not just your examples!"
- After reveal, score < 6: "I got <N> of 6. More good examples would help me learn!"
- After bad-data demo: "This Pip only ever saw red apples. Now it thinks big means ripe!"

### Wrap-up screen
Pip + bubble, one line at a time, `wrap.next` advances:
1. "You trained a real neural network! My brain has 17 numbers, and training nudged them until my guesses got good."
2. "Good, varied examples matter. A robot that never saw a green apple gets fooled."
3. "Chatbots use the same idea, with billions of numbers, trained on tons of text to guess the next word."
4. "Your turn! I read a few sentences. Which word comes next? Ripe apples are red and…"
   Shows one button per guess from `NextWordModel(sentences: pipSentences).guesses(after: "and")`
   (big 50%, shiny 25%, sour 25%), with a bar per word. `wrap.next` is hidden until the player taps a word.
   After a tap: "\"<top word>\" came next most often in what I read. That's next-word guessing!"
   (top word = first guess, i.e. "big", whatever the player tapped). Bars show the percentages.
5. "The end. Thanks for teaching me!" with a **Play again** button (calls `restart()` → title).

### Accessibility identifiers

| Element | Identifier | Notes |
|---|---|---|
| Test screen | `test.screen` | |
| Pip sprite | `test.pip` | label `Pip, a tiny robot` |
| Test dialogue | `test.dialogue` | exact texts above |
| Reveal button | `test.reveal` | label `Show new apples`; gone after tapping |
| New apple card i (0…5) | `test.card.<i>` | label `"<spokenDescription>. Pip says <ripe/not yet>, <confidencePercent>% sure. <Correct/Wrong>"` |
| Score text | `test.score` | `"Pip got <N> of 6 right"` |
| Bad-data button | `test.badData` | label `What if my examples were bad?`; appears after reveal; gone after tapping |
| Unvaried card i | `test.badCard.<i>` | same label format as `test.card.<i>` |
| Unvaried score | `test.badScore` | `"Unvaried Pip got <N> of 6 right"` |
| Next button | `test.next` | label `Next`; appears after reveal |
| Wrap-up screen | `wrap.screen` | |
| Wrap dialogue | `wrap.dialogue` | exact texts above |
| Wrap next button | `wrap.next` | label `Next` |
| Word button | `wrap.word.<word>` | e.g. `wrap.word.big`, label = the word |
| Word bar | `wrap.bar.<word>` | accessibilityValue `"<percent>%"`, e.g. `50%` |
| Play again | `wrap.playAgain` | label `Play again` |

## Acceptance criteria
1. `Exam.newApples` has exactly the 6 apples listed (ids, values, order); `isRipe` is true, false, true, false, true, false.
2. `PipGuess` with probability 0.92 on a ripe apple: `saysRipe`, `isCorrect`, `confidencePercent == 92`. With 0.3 on a ripe apple: not `saysRipe`, not `isCorrect`, `confidencePercent == 70`. Exactly 0.5 counts as ripe.
3. `Exam.guesses(of:)` returns 6 guesses in order, each `ripeProbability == network.predict(apple.features)[0]`; `score` counts `isCorrect`.
4. `Exam.unvariedExamples` matches the 6 listed examples exactly.
5. `Exam.unvariedPip() ==` a network built and trained as documented (seed 2026, 300 epochs, lr 2.0); calling it twice gives equal networks.
6. Unvaried Pip on `newApples`: says ripe for apple 101 (big green, wrong), not ripe for 102 (small red, wrong), ripe for 105 (wrong), and is correct on 100, 103, 104; `score == 3`.
7. A Pip trained one round on all 12 truthfully labelled apples of `Orchard.teachingBatch(seed: 2026)` scores at least 4 on `newApples` and more than Unvaried Pip does.
8. `NextWordModel(sentences: pipSentences).guesses(after: "and")` == [big 0.5, shiny 0.25, sour 0.25] (in that order); `guesses(after: "AND")` is the same; `guesses(after: "baskets")` and `guesses(after: "zebra")` are empty.
9. `guesses(after: "apples")` == [are 0.8, into 0.2] (see note*); `guesses(after: "red")` == [and 2/3, apples 1/3] (probabilities ± 1e-9).
10. Launching with `-startStage test` shows `test.screen`, `test.reveal`, dialogue "New apples I've never seen! Let's see what I learned.", and no `test.card.*`.
11. Tapping `test.reveal` shows `test.card.0`…`test.card.5`, `test.score` ("Pip got N of 6 right", N matching the number of card labels ending in "Correct"), `test.badData` and `test.next`; the dialogue matches the score rule.
12. Tapping `test.badData` shows `test.badCard.0`…`5` and `test.badScore` = "Unvaried Pip got 3 of 6 right"; `test.badCard.1` label ends with "Pip says ripe, <n>% sure. Wrong"; dialogue "This Pip only ever saw red apples. Now it thinks big means ripe!".
13. Tapping `test.next` shows `wrap.screen` with wrap line 1; `wrap.next` steps through lines 2, 3, 4 exactly.
14. On line 4, `wrap.word.big`, `wrap.word.shiny`, `wrap.word.sour` exist, `wrap.bar.big` value "50%", the others "25%", and `wrap.next` is hidden. Tapping any word shows "\"big\" came next most often in what I read. That's next-word guessing!" and shows `wrap.next`.
15. Next shows line 5 and `wrap.playAgain`; tapping it shows `title.screen`. Starting again from the title shows the Teach intro with 0 apples sorted.
16. The full flow title → teach (6 apples) → train (1 round) → test → wrap-up → play again works in one UI test run, in under 3 minutes of simulated play.
17. Cards never rely on colour alone (✓/✗ shapes, text "Ripe"/"Not yet", sprite scale). (Visual review.)

\*Criterion 9 detail: in `pipSentences`, the words after "apples" are: are, are, are, are, into (from "ripe apples are…" ×3, "green apples are…", "pip sorts apples into…"; "pip likes red apples" ends the sentence). So `guesses(after: "apples")` == [are 0.8, into 0.2].

## Out of scope
Real LLMs or downloads, typing free text, more apple types, saving progress, scores
across plays, sound.
