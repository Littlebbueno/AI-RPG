# 015 · README: Wally Learns

Issue: #26 · Round 3, item 6 · Docs only, no code · Do it after 010 to 014 are on main (or write it from the specs and fix it at the end)

## Context
The README (spec of round 2, PR #11) still says "Pip Learns" and talks about apples.
It must tell the new story and stay what it was: a short page about the **OpenBot agent
orchestration test** that built the game.

## Contract
Update `README.md` (Dev edits it on `docs/readme-wally`; Design checks any image):
- Title `Wally Learns: a test of OpenBot agent orchestration`; one-line pitch: an old tomato
  farmer, **Gohan**, builds a little robot, **Wally**, and the player teaches him to pick good
  tomatoes (red, big, no holes) with a real neural network (3 inputs, 4 hidden neurons, 1 output).
- Short "The game" section: story (Gohan, Wally), the 5 steps (story, teach, train, test,
  wrap-up with the bridge to LLMs), the Oops meter and the brain diagram with its help.
- Keep: the table of the 5 agents, the mermaid diagram, the links to `docs/VISION.md`,
  `docs/TEAM.md` and `docs/specs/`, and "how to run" (open `AI RPG.xcodeproj`, Run on a simulator).
- Say all art is original pixel art. No mention of Pip or apples, except one line in the
  history ("first version: Pip and apples").
- No private data: no email, no personal names of the owner, no keys.
- If a screenshot is included, it is a PNG from `design/screens/` (original art) in `docs/img/` or linked from `design/`.

## Acceptance criteria
1. The first line of `README.md` is `# Wally Learns: a test of OpenBot agent orchestration` (or equivalent with the words Wally Learns).
2. The text mentions Gohan, Wally and tomatoes; it mentions Pip and apples at most once, as history.
3. It still has the 5-agent table, a mermaid block and links to `docs/VISION.md`, `docs/TEAM.md` and `docs/specs/`.
4. It says the network has 3 inputs (red, size, holes), 4 hidden neurons and 1 output.
5. Every relative link and image path in it exists in the repo.
6. It contains no email address.
7. The project builds (no code touched, QA checks only that the diff changes `README.md` and optional images).

## Out of scope
Code, tests, new art, a website.
