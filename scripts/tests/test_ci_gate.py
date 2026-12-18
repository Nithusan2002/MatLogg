from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ci_gate import SUITES, changed_paths, classify_paths, gate_errors


class ScopeTests(unittest.TestCase):
    def assert_suites(self, paths, *expected):
        self.assertEqual(
            classify_paths(paths),
            {suite: str(suite in expected).lower() for suite in SUITES},
        )

    def test_documentation_and_skills_only(self):
        self.assert_suites(["docs/testing.md", "AGENTS.md", ".agents/skills/qa-release/SKILL.md"])

    def test_app_and_supabase_preserve_combined_checks(self):
        for path in ("MatLogg/App/AppState.swift", "MatLoggTests/Test.swift",
                     "supabase/migrations/new.sql", "deno.lock", "ci_scripts/check.sh",
                     "package.json", "Config/Supabase-QA.xcconfig"):
            with self.subTest(path=path):
                self.assert_suites([path], "supabase")

    def test_legacy_and_web(self):
        self.assert_suites(["backend/src/foo.ts"], "backend")
        self.assert_suites(["matlogg-web/src/App.tsx"], "web")
        self.assert_suites(["backend/src/foo.ts", "matlogg-web/src/App.tsx"], "backend", "web")

    def test_contract_requires_both_platforms(self):
        self.assert_suites(["docs/sync-contract-v1.md"], "supabase", "backend")

    def test_unknown_shared_or_workflow_changes_run_all(self):
        for path in (".github/workflows/merge-ci.yml", "scripts/ci_gate.py", "new-platform/file"):
            with self.subTest(path=path):
                self.assert_suites([path], *SUITES)

    def test_diff_detects_paths_on_both_sides_of_rename(self):
        # Disposable Git repository; no actual project data are changed.
        with tempfile.TemporaryDirectory() as directory:
            def git(*args):
                return subprocess.check_output(["git", "-C", directory, *args])

            git("init", "-q")
            git("config", "user.name", "CI Test")
            git("config", "user.email", "ci@example.invalid")
            git("config", "commit.gpgsign", "false")
            root = Path(directory)
            (root / "backend").mkdir()
            (root / "docs").mkdir()
            (root / "backend/old.txt").write_text("synthetic data")
            git("add", ".")
            git("commit", "-qm", "base")
            base = git("rev-parse", "HEAD").decode().strip()
            git("mv", "backend/old.txt", "docs/new.txt")
            git("commit", "-qm", "rename")
            paths = changed_paths(base, cwd=directory)
            self.assertCountEqual(paths, ["backend/old.txt", "docs/new.txt"])
            self.assert_suites(paths, "backend")


class GateTests(unittest.TestCase):
    def results(self, selected=()):
        return {
            "scope": {"result": "success", "outputs": {
                suite: str(suite in selected).lower() for suite in SUITES}},
            "secrets": {"result": "success"},
            **{suite: {"result": "success" if suite in selected else "skipped"}
               for suite in SUITES},
        }

    def test_docs_only_and_selected_success(self):
        self.assertEqual(gate_errors(self.results()), [])
        self.assertEqual(gate_errors(self.results(SUITES)), [])

    def test_required_suite_failure_cancellation_skip_or_missing_blocks(self):
        for suite in SUITES:
            for result in ("failure", "cancelled", "skipped", None):
                with self.subTest(suite=suite, result=result):
                    needs = self.results([suite])
                    needs[suite]["result"] = result
                    self.assertTrue(gate_errors(needs))

    def test_nonselected_failure_also_blocks(self):
        needs = self.results()
        needs["web"]["result"] = "failure"
        self.assertTrue(gate_errors(needs))

    def test_scope_and_secret_scan_must_succeed(self):
        for job in ("scope", "secrets"):
            for result in ("failure", "cancelled", "skipped", None):
                with self.subTest(job=job, result=result):
                    needs = self.results()
                    needs[job]["result"] = result
                    self.assertTrue(gate_errors(needs))

    def test_missing_or_invalid_scope_output_blocks(self):
        for value in (None, "", "False", "unexpected"):
            needs = self.results()
            needs["scope"]["outputs"]["backend"] = value
            self.assertTrue(gate_errors(needs))

    def test_missing_job_blocks(self):
        needs = self.results()
        del needs["backend"]
        self.assertTrue(gate_errors(needs))


if __name__ == "__main__":
    unittest.main()
