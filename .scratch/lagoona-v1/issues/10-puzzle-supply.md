# 10: Puzzle supply queue

**What to build:** Starting any level, including Expert and Master, is instant: a small persisted ready-queue per difficulty is refilled in the background; if empty, a brief generating state shows instead of blocking the UI.

**Blocked by:** 08, 09

**Status:** ready-for-agent

- [ ] Queue per level persisted and refilled off the main thread
- [ ] Empty-queue path shows a generating state
- [ ] Tests cover take/refill behaviour via the in-memory store
