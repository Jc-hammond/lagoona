from pathlib import Path
import subprocess
import os


def changed_paths():
    # PR checkouts are synthetic merges. Compare their tree to the base parent.
    # Push comparisons span every commit and include both sides of renames.
    if os.environ["GITHUB_EVENT_NAME"] == "workflow_dispatch" or os.environ["GITHUB_REF"].startswith("refs/tags/"):
        return None
    base = os.environ.get("BASE_SHA")
    if not base or not base.strip("0"):
        return None
    try:
        names = subprocess.check_output(["git", "diff", "--name-only", "--no-renames", "-z", base, "HEAD", "--"])
    except subprocess.CalledProcessError:
        return None  # Missing history must never skip verification.
    return [os.fsdecode(name) for name in names.split(b"\0") if name]


def scope(paths):
    if paths is None:
        return {"benchmark": True, "devices": True}
    benchmark = devices = False
    for path in paths:
        if path.startswith("docs/") or path in ("AGENTS.md", "LINEAR.md", "README.md", "LICENSE", ".gitignore"):
            continue
        if path.startswith("Packages/LagoonaKit/Tests/"):
            benchmark |= path.endswith(("PerformanceTests.swift", "PuzzleEngineTests.swift"))
            continue
        devices = True
        if not path.startswith(("Sudoku/", "SudokuUITests/", "Packages/LagoonaKit/Sources/LagoonaKit/Game/",
                                "Packages/LagoonaKit/Sources/LagoonaKit/Settings/",
                                "Packages/LagoonaKit/Sources/LagoonaKit/Stats/")):
            benchmark = True
    return {"benchmark": benchmark, "devices": devices}


if __name__ == "__main__":
    with Path(os.environ["GITHUB_OUTPUT"]).open("a") as output:
        for name, enabled in scope(changed_paths()).items():
            print(f"{name}={str(enabled).lower()}", file=output)
            print(f"{name}: {enabled}")
