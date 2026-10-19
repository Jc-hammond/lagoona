# 04: Undo, erase and hints

**What to build:** The player can undo any number of moves for the whole game, erase their own numbers (tap Erase or long-press a cell), and use 3 hints per game. Correct numbers are locked. Undo never refunds mistakes and reselects the changed cell. A hint fills the selected cell if empty/wrong, else the first unsolved cell in reading order, and marks the game hint-assisted.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Unlimited undo persisted with the game (extends 03 once landed)
- [ ] Undo restores numbers and notes but never mistakes or hints
- [ ] Erase and long-press erase clear player numbers/notes; givens and correct numbers can't be erased
- [ ] Hint badge shows hints left; hint targeting rule covered by tests
- [ ] Hint-assisted flag recorded on the game
