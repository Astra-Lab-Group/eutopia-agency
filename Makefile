# The automation entry point. CI calls `make check`; so does a contributor.
#
# Nothing here installs anything. The toolchain arrives from `guix shell -D -f guix.scm`.

SHELL := bash

.PHONY: check docs contract invariants pairing contracts site clean test

# Everything a change must satisfy before it can land.
check: docs test

# The documents themselves: they hold together, and they say what the architecture says about
# this repository. Nothing here needs an implementation.
docs: pairing contracts
test: contract

# The contracts as executable assertions, against the implementation.
contract: invariants

# Every bilingual pair was edited together.
pairing:
	python3 scripts/verify-pairing.py

# Every component the architecture names for this repository has a contract document.
contracts:
	python3 scripts/verify-contracts.py

# The contracts in docs/reference/, as executable assertions. The suite is written against the
# documents, so it runs before there is anything to run it against: with no implementation it
# fails loudly rather than passing by having nothing to check.
invariants:
	@if [ ! -f src/eutopia/goal.scm ]; then \
	  echo "no implementation at src/eutopia/goal.scm"; \
	  echo "the contract suite cannot run"; \
	  exit 1; \
	fi
	guile -L src -L ../eutopia/src -L ../eutopia-cordis/src test/invariants.scm

# The site builds in strict mode, so a link that resolves nowhere fails here.
site:
	mkdocs build --clean --strict

clean:
	rm -rf site
