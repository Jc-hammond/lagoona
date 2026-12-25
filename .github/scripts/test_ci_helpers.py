import os
import unittest
from unittest.mock import patch

from ci_changes import changed_paths, classify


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
