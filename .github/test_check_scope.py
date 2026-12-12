import os
import unittest
from unittest.mock import patch

from check_scope import changed_paths, scope


class ScopeTests(unittest.TestCase):
    def test_paths(self):
        for paths, expected in [
            (None, (True, True)),
            (["docs/guide.md", "README.md"], (False, False)),
            ([".github/workflows/sudoku.yml"], (True, True)),
            (["future/config.json"], (True, True)),
            (["Sudoku/Home/HomeView.swift"], (False, True)),
            (["SudokuUITests/SmokeTests.swift"], (False, True)),
            (["Packages/LagoonaKit/Tests/LagoonaKitTests/PerformanceTests.swift"], (True, False)),
            (["Packages/LagoonaKit/Tests/LagoonaKitTests/GameModelTests.swift"], (False, False)),
            (["README.md", "Packages/LagoonaKit/Sources/LagoonaKit/Engine/Grader.swift"], (True, True)),
        ]:
            with self.subTest(paths=paths):
                self.assertEqual(scope(paths), dict(zip(("benchmark", "devices"), expected)))

    def test_full_verification(self):
        for event, ref, base in [
            ("workflow_dispatch", "refs/heads/main", "HEAD"),
            ("push", "refs/tags/v1.0", "HEAD"),
            ("push", "refs/heads/main", "0" * 40),
        ]:
            with patch.dict(os.environ, GITHUB_EVENT_NAME=event, GITHUB_REF=ref, BASE_SHA=base):
                self.assertIsNone(changed_paths())
