#!/usr/bin/env python3
"""Determine which Sudoku CI jobs are affected by the current git diff.

Runs on a fast Linux runner with sparse checkout. Fails open: pushes to main,
release tags, manual dispatches, and unavailable diff bases always run every
verification job.
"""

from __future__ import annotations

import os
from pathlib import Path
import subprocess

DOCS_FILES = frozenset({
    "AGENTS.md",
    "LINEAR.md",
    "README.md",
    "LICENSE",
    ".gitignore",
})

UI_ONLY_PREFIXES = (
    "Sudoku/",
    "SudokuUITests/",
    "Packages/LagoonaKit/Sources/LagoonaKit/Game/",
    "Packages/LagoonaKit/Sources/LagoonaKit/Settings/",
    "Packages/LagoonaKit/Sources/LagoonaKit/Stats/",
)

UI_ONLY_FILES = frozenset({
    "Lagoona-Info.plist",
})


def _git_has_commit(rev: str) -> bool:
    result = subprocess.run(
        ["git", "cat-file", "-e", f"{rev}^{{commit}}"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    return result.returncode == 0


def changed_paths() -> list[str] | None:
    """Return paths changed in this PR, or None to fail open and run everything."""
    event = os.environ.get("GITHUB_EVENT_NAME", "")
    ref = os.environ.get("GITHUB_REF", "")

    # Always run full verification on main pushes, release tags, and manual runs.
    if event != "pull_request" or ref.startswith("refs/tags/"):
        return None

    base = os.environ.get("BASE_SHA", "").strip()
    diff_base: str | None = None
    if base and base.strip("0") and _git_has_commit(base):
        diff_base = base
    elif _git_has_commit("HEAD^1"):
        # GitHub Actions PR checkouts are synthetic merges whose first parent is base.
        diff_base = "HEAD^1"
    else:
        return None

    try:
        names = subprocess.check_output(
            ["git", "diff", "--name-only", "--no-renames", "-z", diff_base, "HEAD", "--"]
        )
    except subprocess.CalledProcessError:
        return None

    return [os.fsdecode(name) for name in names.split(b"\0") if name]


def classify(paths: list[str] | None) -> dict[str, bool]:
    """Map changed paths to affected CI job flags."""
    if paths is None:
        return {"build": True, "benchmark": True, "ui_tests": True}

    build = False
    benchmark = False
    ui_tests = False

    for path in paths:
        if path.startswith("docs/") or path in DOCS_FILES:
            continue

        build = True

        if path.startswith("Packages/LagoonaKit/Tests/"):
            benchmark |= path.endswith(("PerformanceTests.swift", "PuzzleEngineTests.swift"))
            continue

        ui_tests = True

        if path.startswith(UI_ONLY_PREFIXES) or path in UI_ONLY_FILES:
            continue

        # Engine, Daily, App, Storage, Package.swift, Xcode project, workflows, or unknown files.
        benchmark = True

    return {"build": build, "benchmark": benchmark, "ui_tests": ui_tests}


def main() -> None:
    flags = classify(changed_paths())
    output_path = os.environ.get("GITHUB_OUTPUT")
    if output_path:
        with Path(output_path).open("a", encoding="utf-8") as output:
            for name, enabled in flags.items():
                print(f"{name}={str(enabled).lower()}", file=output)
    for name, enabled in flags.items():
        print(f"{name}: {str(enabled).lower()}")


if __name__ == "__main__":
    main()
