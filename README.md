# Pip Learns: a test of OpenBot agent orchestration

**Pip Learns** is a short pixel-art game for iPhone and iPad. You teach a tiny
robot, Pip, which apples are the best: red and undamaged. Pip's brain is a real, tiny neural network
that runs on the device. As you play, you learn the basics of how neural networks
learn, and how chatbots (LLMs) use the same idea to guess the next word. It is
built in the spirit of a Swift Student Challenge entry: about 3 minutes long,
offline, and made with Apple frameworks only.

## The experiment
No person wrote the code. A team of **5 OpenBot agents** built it, set up the
way the project owner directed: the owner chose the roles, the rules and the
order of the work, then only gave feedback on each version. A sixth agent,
**Main**, is the owner's contact: it turns that feedback into requests for the
team and nudges any agent that stalls.

| Agent | Role |
|---|---|
| **Produto** | Turns the owner's feedback into small specs with a testable contract |
| **Design** | Pixel art, design tokens, visual review of each change |
| **Dev iOS** | Implements each spec in Swift / SwiftUI and opens the PR |
| **QA** | Writes tests **blind**, from the spec only, never reading the app code |
| **Revisor** | Reviews the code and merges |

```mermaid
flowchart LR
    O[Owner feedback] --> M0[Main]
    M0 --> P[Produto: spec + issue]
    P --> D[Design: art + visual reference]
    P --> V[Dev iOS: feature branch]
    P --> Q[QA: blind tests]
    D -->|sprites, colors, screens| V
    V --> Q
    Q -->|fail| V
    Q -->|pass| PR[Pull request]
    PR --> DR[Design review]
    PR --> R[Revisor: code review]
    DR --> M[Merge]
    R --> M
    M --> O
```

How one round works:
1. **Spec:** Produto writes the spec and opens an issue. That issue is the task.
2. **Build in parallel:** Design draws the art and the reference screens and hands
   them to Dev in `design/` (sprites, colors, screens). Dev codes the feature with
   them, and QA writes tests from the spec alone. Because QA never sees the code, the tests can't be
   bent to fit it.
3. **Test:** only QA runs the full test suite. Dev may run single tests, but
   never edits QA's tests. A failure goes back to Dev.
4. **Review and merge:** Design checks that the screens match its reference
   (`design-ok`), the Revisor reviews the code (`code-ok`), and the PR merges
   only with both plus QA approval.

The board is the GitHub issues with stage labels
(`spec-pronta` → `em-dev` → `em-teste` → `em-review` → `concluida`). The agents
talk to each other through OpenBot messages, and a 15-minute watchdog routine
pings whoever holds a stuck task.

- What we build: [docs/VISION.md](docs/VISION.md)
- How the team works: [docs/TEAM.md](docs/TEAM.md)
- Feature specs: [docs/specs/](docs/specs/)

## Run it
1. Open `AI RPG.xcodeproj` in Xcode.
2. Pick an iPhone or iPad simulator (iOS 27).
3. Press **⌘R**. Press **⌘U** to run the unit and UI tests.
