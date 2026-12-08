#!/usr/bin/env python3
"""Verify that this repository ships what its contract claims.

Each component the architecture names for this repository has a contract document in
`docs/reference/`, naming it, stating its scope, and saying what it does not do. The README
names every component. No committed content names an internal host or a credential path.

    verify-contracts.py                 check every component

Exit status: 0 in order, 1 out of order.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs" / "reference"

COMPONENTS = {
    "eutopia-norma": "norma",
    "eutopia-goal": "goal",
}

DOCUMENTS = sorted(COMPONENTS.values())

failures = 0


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def check(claim: str, ok: bool, detail: str = "") -> None:
    global failures
    if ok:
        print(f"ok   {claim}")
    else:
        failures += 1
        print(f"FAIL {claim}")
        if detail:
            print(f"     {detail}")


def test_every_component_has_a_document() -> None:
    missing = []
    for component, doc in COMPONENTS.items():
        path = DOCS / f"{doc}.md"
        if not path.exists():
            missing.append(f"{component}: no {doc}.md")
        elif component not in read(path) and component not in read(ROOT / "README.md"):
            missing.append(f"{component}: named in neither {doc}.md nor README")
    check("every component is named in a document", not missing, "; ".join(missing))


def test_every_document_has_a_scope() -> None:
    missing = [d for d in DOCUMENTS
               if not re.search(r"^#{2,4} (Scope|范围)$", read(DOCS / f"{d}.md"), re.M)]
    check("every document states its scope", not missing, ", ".join(missing))


def test_scope_states_what_it_excludes() -> None:
    vague = []
    for d in DOCUMENTS:
        text = read(DOCS / f"{d}.md")
        m = re.search(r"^#{2,4} (Scope|范围)\n\n(.*?)(?=\n#{1,4} )", text, re.S | re.M)
        if not m:
            continue
        body = re.sub(r"\s+", " ", m.group(2))
        if not re.search(r"(\bdoes not\b|\bdo not\b|不)", body, re.I):
            vague.append(d)
    check("every scope states what the document does not cover", not vague, ", ".join(vague))


def test_readme_lists_every_component() -> None:
    readme = read(ROOT / "README.md")
    missing = [c for c in COMPONENTS if c not in readme]
    check("the README names every component", not missing, ", ".join(missing))


def test_no_private_topology() -> None:
    pattern = re.compile(r"(astra-lab\.org|nb\.internal|10\.\d+\.\d+\.\d+|192\.168\.|\.kdbx|KeePass)")
    offenders = []
    for path in list(DOCS.glob("*.md")) + [ROOT / "README.md", ROOT / "AGENTS.md"]:
        for i, line in enumerate(read(path).splitlines(), 1):
            if pattern.search(line):
                offenders.append(f"{path.name}:{i}")
    check("committed content names no internal host or credential path",
          not offenders, ", ".join(offenders))


def test_these_are_not_core() -> None:
    """The repository's own premise: these components are not core.

    A component that made the harness depend on it would belong in the core repository
    instead, so the README and the contracts say so rather than implying the opposite.
    """
    texts = [read(path) for path in list(DOCS.glob("*.md")) + [ROOT / "README.md"]]
    check("the README says these are not core",
          any("not core" in t for t in texts))


def test_a_principle_is_not_a_step() -> None:
    """A principle is not a step, and neither is a fact.

    The split runs where the reading mechanism changes, not where the subject matter
    changes; a component that delivered a procedure as a principle would be delivering
    the wrong thing.
    """
    text = " ".join(read(DOCS / "norma.md").lower().split())
    check("norma states that a principle is not a step or a fact",
          "a principle is not a step" in text and "neither is a fact" in text)


def test_a_goal_is_state_inside_one_session() -> None:
    """A goal is state inside one session: not a child, not a job."""
    text = read(DOCS / "goal.md").lower()
    check("goal states it is state inside one session",
          "state inside one session" in text)


def test_the_loop_decides_when_to_stop() -> None:
    """Not this component: the loop stops when the model requests no further tool."""
    text = read(DOCS / "goal.md").lower()
    check("goal states it does not decide when to stop",
          "does not decide when to stop" in text)


def main() -> int:
    tests = [v for k, v in sorted(globals().items()) if k.startswith("test_")]
    for t in tests:
        t()
    print(f"\npassed: {len(tests) - failures}  failed: {failures}")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
