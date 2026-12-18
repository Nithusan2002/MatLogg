#!/usr/bin/env python3
"""Select existing CI suites conservatively and fail closed on missing results."""

import json
import os
import subprocess
import sys

SUITES = ("supabase", "backend", "web")
CONTRACT_DOCS = {
    "docs/sync-contract-v1.md",
    "docs/specs/05-data-model-sync.md",
    "docs/specs/06-api-endpoints.md",
    "docs/specs/07-edge-cases.md",
}


def classify_paths(paths):
    required = set()
    for path in paths:
        if path in CONTRACT_DOCS:
            required.update(("supabase", "backend"))
        elif path.startswith(("docs/", ".agents/")) or path in {
            "AGENTS.md", "README.md", "LICENSE",
        }:
            continue
        elif path.startswith("backend/"):
            required.add("backend")
        elif path.startswith("matlogg-web/"):
            required.add("web")
        elif path.startswith((
            "MatLogg/", "MatLoggTests/", "MatLoggUITests/", "MatLogg.xcodeproj/",
            "Config/", "supabase/", "ci_scripts/",
        )) or path in {"package.json", "package-lock.json", "deno.json", "deno.lock"}:
            # Preserve the existing combined client/server checks.
            required.add("supabase")
        else:
            # Shared scripts, workflows and unknown paths may affect any suite.
            required.update(SUITES)
    return {suite: str(suite in required).lower() for suite in SUITES}


def changed_paths(base, *, cwd=None):
    # HEAD is the tested PR merge commit; compare it with the event's base.
    # Disable rename detection to classify both old and new paths.
    output = subprocess.check_output([
        "git", "diff", "--name-only", "--no-renames", "-z", base, "HEAD", "--",
    ], cwd=cwd)
    return [os.fsdecode(path) for path in output.split(b"\0") if path]


def gate_errors(needs):
    errors = []
    for job in ("scope", "secrets"):
        result = needs.get(job, {}).get("result")
        if result != "success":
            errors.append(f"{job}: expected success, got {result!r}")
    outputs = needs.get("scope", {}).get("outputs", {})
    for suite in SUITES:
        selected = outputs.get(suite)
        if selected not in ("true", "false"):
            errors.append(f"{suite}: missing or invalid scope output {selected!r}")
            continue
        expected = "success" if selected == "true" else "skipped"
        result = needs.get(suite, {}).get("result")
        if result != expected:
            errors.append(f"{suite}: expected {expected}, got {result!r}")
    return errors


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "scope":
        for suite, selected in classify_paths(changed_paths(sys.argv[2])).items():
            print(f"{suite}={selected}")
        return 0
    if sys.argv[1:] == ["gate"]:
        errors = gate_errors(json.loads(os.environ["CI_NEEDS"]))
        if errors:
            print("CI gate failed:\n" + "\n".join(errors), file=sys.stderr)
            return 1
        print("CI gate passed: all selected suites and secret scan succeeded.")
        return 0
    print("Usage: ci_gate.py scope BASE_SHA | gate", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
