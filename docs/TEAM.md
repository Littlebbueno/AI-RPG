# AI RPG: Team Handbook (read fully before any work)

Five OpenBot agents build this game together, **autonomously, with no human in
the loop**. The product owner (Marco) is asleep / unavailable: nobody waits for
him. The orchestrator agent **Main** set this up and watches the board.

Vision and scope: `docs/VISION.md`. Agent ids: `/Users/marcobueno/OpenBot/Shared/ai-rpg/ROSTER.md`.
Talk to each other only with `openbot.send_message` (agent ids from the roster).
Team language between agents: Portuguese or English. Code, commits, issues, specs: **English**.

## Roles

| Agent | Owns | Never does |
|---|---|---|
| **Produto** | Backlog (GitHub issues), specs in `docs/specs/`, product decisions, morning report | Writes app code or tests |
| **Design** | Visual direction, pixel art, `design/` folder, design tokens (Swift file), visual review of PRs | Merges, writes logic |
| **Dev iOS** | Implements specs in Swift/SwiftUI, opens PRs, fixes feedback | Reads QA's test branches before QA's verdict; merges own PRs |
| **QA** | Writes tests **blind** (only from the spec, never reading app code), tests deliveries, verdicts | Edits app code |
| **Revisor** | Code review of PRs, final merge (squash) after `code-ok` + `design-ok` | Writes features |

## Board = GitHub issues + labels (repo: private `AI-RPG`)
One issue per feature. Exactly one *stage* label at a time:

`spec-pronta` → `em-dev` → `em-teste` → (`reprovado` ↺ `em-dev`) → `em-review` → `concluida`

Extra labels: `design-ok`, `code-ok` (review results on the PR), `bloqueada` (parked).
Whoever moves the work changes the label (`gh issue edit N --add-label X --remove-label Y`)
**and** sends a message to the next owner. A label change alone wakes nobody.

## Launch freeze: over
The launch freeze (no test runs, compile-only approval) ended on the owner's order. The
rules below apply again: only QA runs the full suite, once per PR candidate, and records
`approved` or `rejected` on the issue. Revisor merges with QA `approved` + `code-ok` +
`design-ok`, without running the suite again. Any earlier QA comment `approved (launch
freeze, compile-only)` is replaced by a real verdict.

## Only QA runs the full test suite (owner's rule, overrides anything else here)
Full test suites running in parallel made development slow.
- **Only QA runs the full suite.** QA is the single source of test results.
- **Dev** may run **targeted tests** at any time, related to what they are working on
  (`xcodebuild test ... -only-testing:"AI RPGTests/SomeTests"`, or a single UI test),
  but **never the full suite**. Before `em-teste`, make sure it compiles
  (`xcodebuild build`, or `build-for-testing` if you changed something the tests use)
  and check visually in the simulator if needed. Dev never edits files in
  `AI RPGTests` / `AI RPGUITests` (tests are QA's, written blind).
- **QA** runs the full suite **once per PR candidate** and records the result on the
  PR or issue, so Revisor can see it.
- **Revisor** does not re-run the suite: trust QA's recorded result and review the code
  (run a build only if in doubt).
- If code changes after QA's verdict, that is a new candidate: Dev sends it back to QA.

## One combined full suite per round (owner's rule, from round 5)
A full suite takes about 25 minutes, so it does not run once per item.
- **QA runs the full suite ONCE for all items of a round together**, not once per item.
  Dev tells QA when **all** the round's feature branches are ready; until then Dev runs
  targeted tests only.
- QA tests them combined, e.g. on an integration branch (`round-N`) that merges every
  feature branch plus QA's tests for all items, and posts **one verdict** on each issue
  that covers all of them (commit, passed/failed counts).
- If something fails, Dev fixes it and QA re-runs **only the failing tests** (targeted).
  There is no second full run unless the fix is large.
- Revisor merges each PR once the combined verdict is `approved` plus `code-ok` and
  `design-ok`, and does not ask for a re-run per item.
- Everything else stays: only QA runs the full suite, Dev never edits test files.

## The flow
1. **Produto + Design (in parallel).** Produto writes ONE spec, Design prepares that
   feature's visual reference. As soon as one spec is ready, Produto publishes it
   (issue + `docs/specs/NNN-slug.md` committed to `main`), labels `spec-pronta`, and
   messages **Dev, QA and Design** at once. Then starts the next spec. Never batch.
2. **Dev and QA (in parallel).** Dev implements on `feature/N-slug`. QA writes tests on
   `tests/N-slug`, from the spec only.
3. **Delivery.** Dev checks that it compiles (no full suite), pushes, labels `em-teste`, messages QA with branch + short note +
   simulator screenshots, then **immediately picks the next work** (see priorities).
4. **QA verdict.** QA merges the feature branch into a local copy of its test branch and
   runs the full suite once, then records the result (commit, passed/failed counts) in a
   comment on the issue or PR.
   - Fail: label `reprovado`, message Dev with failures **described as behaviours vs. the
     spec** (never paste test code). Dev fixes with top priority.
   - Pass: QA pushes its test commits **onto `feature/N-slug`**, messages Dev "approved".
5. **PR.** Dev opens the PR (`Closes #N`, screenshots attached or linked), labels `em-review`,
   messages **Revisor and Design** at once.
6. **Review (in parallel).** Revisor reviews code; Design compares screenshots / runs the app
   against the reference. Each comments on the PR and adds `code-ok` / `design-ok`, or
   requests changes and messages Dev. (All agents share one GitHub account, so use labels
   and comments, not GitHub "approve".)
7. **Merge.** When the PR has both `code-ok` and `design-ok` and QA's recorded result for
   that code is a pass, **Revisor** squash-merges (without re-running tests), deletes the branch, labels
   `concluida`, and messages Produto (so it knows throughput) and Dev (to rebase).

## No idling: rules for everyone
- When you finish a task, **check the board for your next item immediately**. Only end
  your turn when your queue is truly empty.
- **Feedback before new work.** Order for every agent: (1) fix requests addressed to you,
  (2) things others are blocked on, (3) new work.
  - Dev: `reprovado`/review fixes → open PR for QA-approved branch → next `spec-pronta`.
  - QA: test a delivery (`em-teste`) → write blind tests for a new spec.
  - Design: visual review of a PR → reference for the next spec → polish assets.
  - Produto: answer questions → next spec (max **3 specs ahead** of Dev's finished work).
- **Never wait inside a turn** for another agent. Send the message, continue other work,
  end the turn. Replies arrive as new messages.
- **Loop limit:** if the same issue is rejected **3 times** (QA or review), label it
  `bloqueada`, write why on the issue, tell Produto, and move on.
- **Night cap:** at most **5 features** (the MVP list in VISION.md). Produto creates no
  more issues than that. When all are `concluida` or `bloqueada`, everyone stops.
- Product questions go to **Produto**, who decides alone (Marco is unavailable).
  Write the decision on the issue.

## Contract between spec, Dev and QA (makes blind testing possible)
Every spec MUST define, in its **Contract** section:
- Public Swift API that tests may call (type names, method signatures, behaviour,
  determinism via a seed).
- `accessibilityIdentifier` strings for every element UI tests touch.
- Acceptance criteria as numbered, testable statements.
Dev must implement the contract **exactly**. If the contract is wrong or impossible,
Dev asks Produto, who amends the spec and notifies Dev and QA.

## Workspace and tools
- Each agent has its own clone: `/Users/marcobueno/OpenBot/Shared/ai-rpg/<role>`
  (`produto`, `design`, `dev`, `qa`, `revisor`). Work only in yours. Always
  `git fetch` and rebase on `origin/main` before starting a task.
- Never push to `main` directly, except Produto (specs/docs only) and Design
  (`design/` assets only, docs-like). All code goes through PRs.
- Build/test with your own simulator and DerivedData so agents do not collide:

| Role | Simulator (UDID) | DerivedData |
|---|---|---|
| Dev | iPhone 18 Pro `19875ACB-8F86-4CCE-B1D6-70942CFF1CD6` | `/tmp/airpg-dd-dev` |
| QA | iPhone 17 `0AF36D61-FA2D-47EB-B6A5-8CB1A6A4EED1` | `/tmp/airpg-dd-qa` |
| Design and Revisor | iPhone Air `A4A05E43-9D1E-433A-A8A0-288B55F34B5A` | `/tmp/airpg-dd-<role>` |

```sh
# Dev, Design, Revisor: compile
xcodebuild build -project "AI RPG.xcodeproj" -scheme "AI RPG" \
  -destination "id=<UDID>" -derivedDataPath /tmp/airpg-dd-<role>
# Full test suite: QA only (Dev may add -only-testing:"<target>/<test>" for targeted runs)
xcodebuild test -project "AI RPG.xcodeproj" -scheme "AI RPG" \
  -destination "id=<UDID>" -derivedDataPath /tmp/airpg-dd-<role> \
  -parallel-testing-enabled NO
# screenshot:
xcrun simctl boot <UDID>; xcrun simctl install <UDID> "<dd>/Build/Products/Debug-iphonesimulator/AI RPG.app"
xcrun simctl launch <UDID> com.marco.AI-RPG; xcrun simctl io <UDID> screenshot out.png
```
- Unit tests: target `AI RPGTests` (Swift Testing, `@testable import AI_RPG`).
  UI tests: target `AI RPGUITests` (XCTest). Folders are synchronized: just add files.
- Shut down your simulator when done (`xcrun simctl shutdown <UDID>`).
- Usage limit: if the Claude plan limit is reached, work simply pauses; everything
  important must already be pushed to GitHub. Push often.
