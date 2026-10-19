# 08: Puzzle engine

**What to build:** Pure, deterministic puzzle generation and grading: a seeded RNG, randomized-backtracking full-grid fill, clue removal that keeps exactly one solution (solution counter stopping at 2), a human-technique grader using the standard ladder (Easy singles → Master chains), and candidate computation. Same seed → same puzzle on every device.

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] Generate(difficulty, seed) returns givens + solution; deterministic for a seed
- [ ] Grade(puzzle) returns difficulty + hardest technique per the spec's ladder
- [ ] Property test over thousands of seeds per level: exactly one solution, givens agree, grade matches (Expert/Master tagged slow)
- [ ] Generation time per level measured on device and noted in the ticket
