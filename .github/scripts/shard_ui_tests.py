#!/usr/bin/env python3
"""Deterministically partition SudokuUITests across N parallel CI shards.

Parses Swift XCTestCase classes in SudokuUITests/ so any newly added test method
is automatically discovered and balanced using longest-processing-time-first
(LPT) bin packing.
"""

from __future__ import annotations

import argparse
from pathlib import Path
import re
import sys

# Steady-state execution weights (seconds) measured from xcode-27 CI runs.
# Newly added tests not listed here receive DEFAULT_WEIGHT.
TEST_WEIGHTS: dict[str, int] = {
    "PlayerJourneyTests/testHomeThemesAndDarkAppearance": 70,
    "PlayerJourneyTests/testDailyResultAndStatsAgree": 55,
    "PlayerJourneyTests/testDailyLinkPreservesRegularGame": 55,
    "PlayerJourneyTests/testRelaunchRestoresTheSameGame": 50,
    "PlayerJourneyTests/testTryADigitAndPencilMark": 40,
    "PlayerJourneyTests/testAboutLinks": 40,
    "SmokeTests/testContinueAfterStartingFromSheet": 38,
    "PlayerJourneyTests/testRegularResultToNextPuzzle": 35,
    "PlayerJourneyTests/testLargeTextResultsKeepActionsAvailable": 32,
    "SmokeTests/testNotesDoNotChangeCellSizes": 30,
    "PlayerJourneyTests/testMoreLevelsAndResumeKeepRegularAndDailySeparate": 28,
    "SmokeTests/testIntroThenPlayAnEasyGame": 27,
    "PlayerJourneyTests/testLargeTextCanStartQuietGame": 26,
    "SmokeTests/testTabsOpen": 26,
}
DEFAULT_WEIGHT = 35

CLASS_RE = re.compile(r"\bclass\s+([A-Za-z_][A-Za-z0-9_]*)\s*:\s*[^{]*\bXCTestCase\b")
TEST_FUNC_RE = re.compile(r"\bfunc\s+(test[A-Za-z0-9_]*)\s*\(\s*\)")


def _strip_comments(source: str) -> str:
    source = re.sub(r"/\*.*?\*/", "", source, flags=re.DOTALL)
    return re.sub(r"//.*", "", source)


def discover_tests(tests_dir: Path) -> list[str]:
    """Discover all XCTestCase test methods under `tests_dir`."""
    discovered: list[str] = []
    for swift_file in sorted(tests_dir.rglob("*.swift")):
        text = _strip_comments(swift_file.read_text(encoding="utf-8"))
        current_class: str | None = None
        for line in text.splitlines():
            class_match = CLASS_RE.search(line)
            if class_match:
                current_class = class_match.group(1)
                continue
            if current_class:
                func_match = TEST_FUNC_RE.search(line)
                if func_match:
                    discovered.append(f"{current_class}/{func_match.group(1)}")
    return sorted(set(discovered))


def assign_shards(tests: list[str], total: int) -> list[list[str]]:
    """Partition `tests` into `total` duration-balanced shards using LPT packing."""
    if total < 1:
        raise ValueError("total shards must be >= 1")
    buckets: list[list[str]] = [[] for _ in range(total)]
    loads = [0] * total

    ordered = sorted(tests, key=lambda name: (-TEST_WEIGHTS.get(name, DEFAULT_WEIGHT), name))
    for test_id in ordered:
        idx = min(range(total), key=lambda i: (loads[i], len(buckets[i]), i))
        buckets[idx].append(test_id)
        loads[idx] += TEST_WEIGHTS.get(test_id, DEFAULT_WEIGHT)

    return [sorted(bucket) for bucket in buckets]


def main() -> None:
    parser = argparse.ArgumentParser(description="Emit -only-testing flags for a UI test shard.")
    parser.add_argument("--shard", type=int, required=True, help="1-indexed shard number")
    parser.add_argument("--total", type=int, required=True, help="Total number of shards")
    parser.add_argument("--tests-dir", type=Path, default=Path("SudokuUITests"))
    parser.add_argument("--target", default="SudokuUITests")
    args = parser.parse_args()

    if not (1 <= args.shard <= args.total):
        raise SystemExit(f"Invalid shard {args.shard} for total {args.total}")

    tests = discover_tests(args.tests_dir)
    if not tests:
        raise SystemExit(f"No UI tests discovered under {args.tests_dir}")

    shard_tests = assign_shards(tests, args.total)[args.shard - 1]
    for test_id in shard_tests:
        print(f"-only-testing:{args.target}/{test_id}")


if __name__ == "__main__":
    main()
