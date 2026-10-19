# 05: Mistake rules, ••• menu and game settings

**What to build:** The 3-strike mistake limit with one second chance per game and the lost sheet (Second chance / Start over); turning off "Show mistakes instantly" hides wrong numbers until the board is full and greys out the limit. The ••• glass menu offers Restart (with confirm), How to play (placeholder until 17), Game settings; the Game settings sheet has the five gameplay toggles.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Mistakes count only with instant mistakes on; third mistake loses when the limit is on
- [ ] Second chance resets to 2 mistakes, once per game; afterwards only Start over
- [ ] Instant-off: wrong numbers look normal and are revealed when the board is full; limit forced off/greyed
- [ ] Toggles: highlight matching, highlight row/column/box, auto-remove notes, instant mistakes, mistake limit; changes re-derive game state mid-game
- [ ] Restart (confirmed) resets numbers, notes, mistakes, hints, second chance, timer and undo for the same puzzle
- [ ] Menu and sheet match the GameMenu / GameSettings artboards
