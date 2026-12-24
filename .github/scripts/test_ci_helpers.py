from pathlib import Path
import os
import unittest
from unittest.mock import patch

from ci_changes import changed_paths, classify
from shard_ui_tests import TEST_WEIGHTS, assign_shards, discover_tests

REPO_ROOT = Path(__file__).resolve().parents[2]


class ChangeClassificationTests(unittest.TestCase):
    def test_path_classification(self):
        cases = [
            (None, {"build": True, "benchmark": True, "ui_tests": True}),
            ([], {"build": False, "benchmark": False, "ui_tests": False}),
            (["docs/specs/lagoona-v1.md", "README.md", "AGENTS.md"], {"build": False, "benchmark": False, "ui_tests": False}),
            ([".github/workflows/sudoku.yml"], {"build": True, "benchmark": True, "ui_tests": True}),
            (["future/config.json"], {"build": True, "benchmark": True, "ui_tests": True}),
            (["Sudoku/Home/HomeView.swift"], {"build": True, "benchmark": False, "ui_tests": True}),
            (["SudokuUITests/SmokeTests.swift"], {"build": True, "benchmark": False, "ui_tests": True}),
            (["Packages/LagoonaKit/Sources/LagoonaKit/Game/GameModel.swift"], {"build": True, "benchmark": False, "ui_tests": True}),
            (["Packages/LagoonaKit/Tests/LagoonaKitTests/GameModelTests.swift"], {"build": True, "benchmark": False, "ui_tests": False}),
            (["Packages/LagoonaKit/Tests/LagoonaKitTests/PerformanceTests.swift"], {"build": True, "benchmark": True, "ui_tests": False}),
            (["README.md", "Packages/LagoonaKit/Sources/LagoonaKit/Engine/Grader.swift"], {"build": True, "benchmark": True, "ui_tests": True}),
            (["Packages/LagoonaKit/Package.swift"], {"build": True, "benchmark": True, "ui_tests": True}),
            (["Sudoku.xcodeproj/project.pbxproj"], {"build": True, "benchmark": True, "ui_tests": True}),
        ]
        for paths, expected in cases:
            with self.subTest(paths=paths):
                self.assertEqual(classify(paths), expected)

    def test_fail_open_events(self):
        for event, ref, base in [
            ("push", "refs/heads/main", "abc123"),
            ("push", "refs/tags/v1.0", "abc123"),
            ("workflow_dispatch", "refs/heads/main", "abc123"),
        ]:
            with patch.dict(os.environ, {"GITHUB_EVENT_NAME": event, "GITHUB_REF": ref, "BASE_SHA": base}, clear=True):
                self.assertIsNone(changed_paths())


class ShardingTests(unittest.TestCase):
    def test_discovers_real_ui_tests_and_partitions_cleanly(self):
        tests_dir = REPO_ROOT / "SudokuUITests"
        discovered = discover_tests(tests_dir)
        self.assertGreaterEqual(len(discovered), 14)
        self.assertIn("PlayerJourneyTests/testAboutLinks", discovered)
        self.assertIn("SmokeTests/testTabsOpen", discovered)

        shards = assign_shards(discovered, 3)
        self.assertEqual(len(shards), 3)
        flattened = [test for shard in shards for test in shard]
        self.assertEqual(sorted(flattened), discovered)
        self.assertEqual(len(flattened), len(set(flattened)))

        # Verify balanced shard weights (max/min ratio <= 1.25).
        loads = [sum(TEST_WEIGHTS.get(t, 35) for t in shard) for shard in shards]
        self.assertLessEqual(max(loads) / min(loads), 1.25)

    def test_unknown_future_test_is_included(self):
        tests = ["PlayerJourneyTests/testAboutLinks", "SmokeTests/testNewFeature"]
        shards = assign_shards(tests, 2)
        self.assertEqual(sorted(t for s in shards for t in s), sorted(tests))
