# Pip Learns: a test of OpenBot agent orchestration

**Pip Learns** is a short pixel-art game for iPhone and iPad. You teach a tiny
robot, Pip, which apples are ripe. Pip's brain is a real, tiny neural network
that runs on the device. As you play, you learn the basics of how neural networks
learn, and how chatbots (LLMs) use the same idea to guess the next word. It is
built in the spirit of a Swift Student Challenge entry: about 3 minutes long,
offline, and made with Apple frameworks only.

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
