# Wally Learns: a test of OpenBot agent orchestration

<img src="design/icon/AppIcon.png" alt="Wally Learns app icon: a cut tomato with a small neural network" width="128">

**Wally Learns** is a short pixel-art game for iPhone and iPad. An old tomato
farmer, **Gohan**, builds a little robot, **Wally**, and you teach him to pick
good tomatoes (red, big, no holes). Wally's brain is a real, tiny neural network
that runs on the device: 3 inputs (red, size, holes), 4 hidden neurons and
1 output. As you play, you learn the basics of how neural networks learn, and
how chatbots (LLMs) use the same idea to guess the next word. It is built in the
spirit of a Swift Student Challenge entry: about 3 minutes long, offline, and
made with Apple frameworks only. All art is original pixel art.

## The game
<p>
<img src="design/screens/12-title-start.png" alt="Title screen" width="260">
<img src="design/screens/12-story-5-morning.png" alt="Gohan and Wally in the story" width="260">
<img src="design/screens/10-holes-train.png" alt="Training Wally's brain" width="260">
</p>

Gohan has a farm full of tomatoes and a robot that knows nothing yet.

1. **Story**: Gohan finishes building Wally and wakes him up.
2. **Teach**: you drop each tomato in the Good or Bad basket. Good tomatoes are
   red, big and have no holes.
3. **Train**: you press Train and watch Wally's brain learn. The **Oops meter**
   shows how wrong his guesses are, and it goes down as he learns. A **brain
   diagram** shows the 3 inputs, 4 hidden neurons and 1 output, with a help
   screen that explains each part.
4. **Test**: Wally sorts tomatoes he has never seen. Give him bad data and he
   gets them wrong, which shows why the examples matter.
5. **Wrap-up**: you trained a real neural network. The same idea, with billions
   of numbers, is how an LLM guesses the next word.

## The experiment
No person wrote this game. A team of **5 OpenBot agents** built it on its own in
one night, with no human approving anything along the way:

| Agent | Role |
|---|---|
| **Produto** | Turns the vision into small specs with a testable contract |
| **Design** | Pixel art, design tokens, visual review of each change |
| **Dev iOS** | Implements each spec in Swift / SwiftUI and opens the PR |
| **QA** | Writes tests **blind**, from the spec only, never reading the app code |
| **Revisor** | Reviews the code and merges |

```mermaid
flowchart LR
    P[Produto: spec + issue] --> D[Design: visual reference]
    P --> V[Dev iOS: feature branch]
    P --> Q[QA: blind tests]
    V --> Q
    Q -->|fail| V
    Q -->|pass| PR[Pull request]
    D --> PR
    PR --> R[Revisor + Design review]
    R --> M[Merge]
```

The board is the GitHub issues with stage labels
(`spec-pronta` → `em-dev` → `em-teste` → `em-review` → `concluida`). The agents
talk to each other through OpenBot messages.

- What we build: [docs/VISION.md](docs/VISION.md)
- How the team works: [docs/TEAM.md](docs/TEAM.md)
- Feature specs: [docs/specs/](docs/specs/)

## Run it
1. Open `AI RPG.xcodeproj` in Xcode.
2. Pick an iPhone or iPad simulator (iOS 27).
3. Press **⌘R**. Press **⌘U** to run the unit and UI tests.

First version of the game: Pip and apples. It was reworked into Wally and tomatoes.
