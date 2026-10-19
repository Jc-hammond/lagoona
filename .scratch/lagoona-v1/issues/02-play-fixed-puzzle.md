# 02: Play one fixed puzzle end to end

**What to build:** A player can open a game on a fixed sample puzzle, select cells, place numbers from the glass dock, see wrong numbers flagged against the solution, see remaining counts per number, and reach a solved state. Introduces the game model (the single test seam: intents in, state + feedback events out) with injectable clock, store and seed source.

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] Game model exposes select / move selection / place intents and cell, selection, remaining-count, progress and status state
- [ ] Givens are locked; given vs player numbers render differently
- [ ] Peer (row/column/box) and same-number highlighting follow the design
- [ ] Wrong numbers are judged against the unique solution and shown orange + underlined
- [ ] Solving every cell switches status to won
- [ ] Board + glass dock layout matches the Game artboard on iPhone sizes without scrolling
- [ ] Tests drive only the game model (no UI) for all of the above
