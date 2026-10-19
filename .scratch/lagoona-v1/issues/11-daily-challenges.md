# 11: Daily challenges

**What to build:** One daily per calendar day, identical for everyone and offline: date → seed, weekday → difficulty (Mon–Tue Easy, Wed–Thu Medium, Fri–Sat Hard, Sun Expert), pinned daily-generator version, puzzle stored the first time a date is opened. Dailies save separately from the regular game and can be restarted freely. Daily tab calendar (solved / started / not played / today / future, month navigation back to launch date), today's daily on Home when nothing is in progress, Past dailies row.

**Blocked by:** 08, 09

**Status:** ready-for-agent

- [ ] Golden test: fixed dates yield fixed puzzles
- [ ] Weekday rotation and launch-date floor covered by tests
- [ ] Stored daily reused even if generation changes
- [ ] Calendar and Home empty state match the artboards
