# AI RPG: Product Vision

> Owner: Marco (product owner). This file is the source of truth for *what* we build.
> The Produto agent may refine details, but must not change the core idea below.

## One-liner
A cute **pixel-art** game for iPhone and iPad where you **train a little robot**.
The robot's brain **is a real, tiny neural network running on the device**. By
teaching it, a layperson learns the basics of how neural networks (and, at the
end, LLMs) learn.

## Audience
People with **no technical background**. No math required. Every concept is
shown visually and through play before it is named.

## Style target: Swift Student Challenge
- Feels like a polished **Swift Student Challenge** submission: a focused,
  delightful experience you can complete in **about 3 minutes**, fully **offline**,
  no accounts, no network, no third-party packages.
- Built only with Apple frameworks (SwiftUI; SpriteKit only if truly needed).
- Style reference (for *quality and feel only*, never copy its art, names, story or
  layout): "Yummy Spellbook", a Swift Student Challenge Distinguished Winner.
  Look at it for: charm, short guided narrative, playful interaction, clear
  learning moments. Our game must be **100% original**.
- All art must be original: pixel art drawn in code (pixel grids rendered with
  nearest-neighbour scaling) or generated original images. No assets copied from
  the internet.

## Core loop (the robot is the neural network)
1. **Meet the robot.** A tiny pixel robot wakes up and knows nothing. Its "brain"
   is visibly a small network of glowing neurons.
2. **Teach by examples.** The player shows the robot examples and tells it the
   right answer (labelled data). Suggested first task (Produto may adjust):
   the robot works in a garden/workshop and must learn to **sort things**
   (e.g. ripe vs. rotten fruit, by colour and size).
3. **Train.** Pressing *Train* runs real training steps of the on-device network.
   The player *sees* it learn: connections (weights) get thicker/thinner and
   change colour, the robot's guesses improve, an "oops meter" (loss) goes down.
4. **Test.** The robot meets **new** items it has never seen and guesses. The
   player sees it generalise, and sees what happens with too few or biased examples.
5. **Bridge to LLMs (final beat, short).** The same idea, scaled up: an LLM is a
   giant network trained on text to **predict the next word**. A tiny playful
   next-word moment with the robot closes the story.

## Learning goals (in plain words)
- A neural network is made of simple units (neurons) connected by weights.
- It learns from **examples**, not from rules someone wrote.
- Training = make a guess, measure the mistake, nudge the weights, repeat.
- Good, varied data matters; bad data teaches bad habits.
- LLMs are the same idea at huge scale, predicting the next word.

## Technical non-negotiables
- The neural network is implemented **from scratch in pure Swift** (e.g. a small
  MLP: 2 to 4 inputs, one hidden layer, 1 to 3 outputs, sigmoid/ReLU, gradient
  descent). It **really trains on device**, in real time, deterministic when
  seeded (for tests).
- Core logic (network, training, game state) lives in plain Swift types that can
  be unit-tested without UI.
- iPhone and iPad, portrait first; iOS 27.0+. In-game text in **English**
  (Swift Student Challenge convention).
- Accessibility: Dynamic Type where sensible, VoiceOver labels, never rely on
  colour alone.

## Scope for the first overnight run (MVP)
At most **5 features**, in this order of value:
1. Visual foundation: pixel-art style, palette/tokens, title screen.
2. On-device neural network core (pure Swift) + training, fully unit-tested.
3. "Teach" scene: the robot, the items, labelling examples.
4. "Train" scene: live network visualisation + oops meter while training.
5. "Test" scene + short narrative wrap-up (LLM bridge can be a stretch goal).
