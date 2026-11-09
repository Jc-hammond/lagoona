# Recovery details

Original files, current HEADs and real indexes were retained. New recovery refs preserve branch tips, unfinished work and stashes. No builds or product tests were rerun.

## Working folders

- `/Users/connorhammond/Documents/Projects/SideProjects/Sudoku`: unfinished work preserved on recovery branch

## Restore

Clone this private repository, then check out the GitHub recovery branch listed in the guide. Original branch names and SHA mappings are recorded in MIGRATION-REFS.json. Restore ignored credentials, private data, signing assets and excluded files separately from encrypted backup. Reflog-only commits are not comprehensively covered.
