# Spec 017: the first teaching apples show both kinds

Issue: see the issue titled "First six teaching apples must include both kinds". Same round as spec 016 (one combined suite, branch `round-6` / the feature branches as the Team flow says).

## Why
Since spec 013 the first six teaching apples for seed 2026 are all "not best". The player sorts six apples (that unlocks Train) without ever seeing a best one. Round 1's product decision stands: the first six apples must contain both kinds.

## Contract
`Orchard.teachingBatch(seed:)` keeps every existing guarantee (12 apples, ids 0…11 equal to the array index, exactly 6 best and 6 not best, values in [0, 1], margin `teachingMargin`, deterministic per seed) and adds:

1. The batch is the same 12 apples as today, only reordered: best and not-best apples alternate, starting with a best apple (index 0 best, 1 not best, 2 best, and so on). Inside each kind the order of generation is kept. Ids are reassigned to the new index.
2. Therefore the first six apples contain exactly 3 best and 3 not best, for every seed.

No API, identifier or text changes.

## Acceptance criteria
1. For seeds 2026, 1, 7 and 42: ids are 0…11 in order; exactly 6 best; the first six contain at least 2 best and at least 2 not best (exactly 3 and 3 by contract); the pattern best, not best, best… holds.
2. The set of (redness, damage) pairs for seed 2026 equals the set of the current batch (reordered only); every apple is still at least `teachingMargin` from the line.
3. After one `trainRound()` on `GameFlow.freshBrain()` with the new order, all 12 teaching examples are classified correctly and the 6 exam apples (spec 013) are 6/6 correct. The Dev checks this offline before pushing; if it fails, change only the order inside each kind (not the set) until it holds, and tell Produto.
4. The existing tests of specs 001 to 016 pass; tests that assumed a fixed apple id in Teach (by id, not by kind) are updated by QA, not by the Dev.
