# 07: Timer and pause

**What to build:** A timer that counts only while the board is visible and uncovered, can be hidden (still recorded), shows m:ss under an hour and h:mm:ss after, and a pause button that blurs the board and shows the pause sheet. The game auto-pauses when the app goes inactive.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Elapsed time driven by the injectable clock; tests advance a fake clock
- [ ] Paused, inactive and sheet-presented time is not counted
- [ ] Show timer off hides the display only
- [ ] Pause blurs the board; Resume returns
- [ ] Elapsed time persists and round-trips
