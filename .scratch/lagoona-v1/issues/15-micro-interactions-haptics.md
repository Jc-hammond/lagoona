# 15: Micro-interactions and haptics

**What to build:** Every in-game moment animates and gives haptic feedback per the Micro-interactions board: select ripple, number pop, key bulge, mistake shake, note fade-in, notes shrinking away, unit-complete wave, number used up, hint pulse/drop, undo/erase shrink, pause blur, solve wave + confetti, switches/segments. Driven by the game model's feedback events; respects the Haptics toggle.

**Blocked by:** 04, 05, 06, 07

**Status:** ready-for-agent

- [ ] Feedback events carry the cells and stagger distances; tests assert them
- [ ] Timings/springs/haptic types match the board
- [ ] Haptics toggle disables all haptics
