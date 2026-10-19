# 03: Save and restore

**What to build:** The in-progress game autosaves and comes back exactly after quitting/relaunching; settings persist. Storage is a small interface with a JSON-files implementation (Application Support, atomic writes, format version per file, debounced writes plus write on app inactive) and an in-memory implementation for tests.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Relaunch restores numbers, selection and status exactly
- [ ] Writes are atomic and debounced; a write also happens when the app goes inactive
- [ ] Each stored file carries a format version
- [ ] Round-trip tests run against the in-memory store through the game model
- [ ] Later tickets extend the saved state (notes, undo, mistakes, hints, time) and add their own round-trip tests
