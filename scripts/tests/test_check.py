"""Contrats de check.sh dans un dépôt jetable, sans SDK ni réseau."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


class CheckScriptTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.out = self.root / "calls"
        (self.root / "scripts").mkdir()
        shutil.copy(ROOT / "scripts/check.sh", self.root / "scripts")
        self.git("init", "--quiet")
        self.write("pubspec.yaml", "environment:\n  flutter: 3.47.9\n")
        self.write("lib/sample.dart")
        self.write("test/sample_test.dart")
        self.git("add", ".")
        self.git("-c", "user.name=Test", "-c", "user.email=test@example.org", "commit", "-qm", "base")
        self.git("update-ref", "refs/remotes/origin/main", "HEAD")
        for tool in ("dart", "flutter"):
            sdk = self.write(f".fvm/flutter_sdk/bin/{tool}", """#!/usr/bin/env python3
import json, os, sys
if sys.argv[1] == '--version':
    print(json.dumps({'frameworkVersion':os.environ.get('VERSION', '3.47.9')}))
else:
    with open('calls', 'a') as f:
        print(json.dumps(sys.argv[1:]), file=f)
    if os.environ.get('FAIL') == sys.argv[1]:
        sys.exit(7)
""")
            sdk.chmod(0o755)

    def git(self, *args):
        subprocess.run(["git", *args], cwd=self.root, check=True)

    def write(self, name, content=""):
        target = self.root / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content)
        return target

    def check(self, *args, expected=0, **env):
        result = subprocess.run(["./scripts/check.sh", *args], cwd=self.root, env={**os.environ, **env},
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, expected, result.stdout + result.stderr)
        return [json.loads(line) for line in self.out.read_text().splitlines()] if self.out.exists() else []

    def test_selects_staged_unstaged_and_new_paths_once(self):
        self.write("lib/sample.dart", "changed")
        self.git("add", "lib/sample.dart")
        self.write("test/sample_test.dart", "changed")
        self.write("test/with spaces_test.dart")
        analyze, fmt, tests = self.check()
        self.assertIn("--set-exit-if-changed", fmt)
        self.assertIn("--output=none", fmt)
        self.assertEqual(analyze, ["analyze"])
        self.assertEqual(tests, ["test", "test/sample_test.dart", "test/with spaces_test.dart"])

    def test_unmapped_code_runs_whole_suite(self):
        self.write("lib/other.dart")
        self.assertEqual(self.check()[-1], ["test"])

    def test_explicit_tests_override_selection(self):
        self.write("lib/other.dart")
        self.assertEqual(self.check("test/sample_test.dart")[-1], ["test", "test/sample_test.dart"])

    def test_default_base_includes_committed_changes(self):
        self.write("lib/sample.dart", "changed")
        self.git("add", "lib/sample.dart")
        self.git("-c", "user.name=Test", "-c", "user.email=test@example.org", "commit", "-qm", "ticket")
        self.assertEqual(self.check()[-1], ["test", "test/sample_test.dart"])

    def test_format_failure_stops_tests(self):
        self.write("lib/sample.dart", "changed")
        self.assertEqual(self.check(expected=7, FAIL="format")[-1][0], "format")

    def test_analysis_only_leaves_tests_to_ci(self):
        self.assertEqual(self.check("--analysis-only", "--base", "HEAD"), [["analyze"]])

    def test_tests_only_collects_coverage(self):
        calls = self.check("--tests-only")
        self.assertEqual(len(calls), 1)
        self.assertEqual(calls[0][:2], ["test", "--coverage"])

    def test_full_builds_only_requested_flavor(self):
        analyze, suite, apk = self.check("--full", "--app", "brsa")
        self.assertEqual(analyze, ["analyze"])
        self.assertIn("--coverage", suite)
        self.assertEqual(apk, ["build", "apk", "--debug", "--flavor", "brsaStaging", "-t", "lib/brsa_main.dart"])

    def test_failure_stops_build(self):
        calls = self.check("--full", expected=7, FAIL="test")
        self.assertEqual([cmd[0] for cmd in calls], ["analyze", "test"])

    def test_rejects_mismatched_sdk(self):
        self.assertEqual(self.check(expected=2, VERSION="0.0.0"), [])
