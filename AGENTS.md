# Working agreement

Read this before changing anything in this repository. It states what must stay true, not how to
do a task.

## What this repository is

`eutopia-agency` — the peripheral capabilities a complete agent carries but the harness core
does not.

The design this implements is [Eutopia's architecture](https://github.com/Astra-Lab-Group/eutopia).

## Hard rules

1. **These are not core, and they are not made core.** The harness runs without them: an
   instance that pins its channels and stops records nothing and tracks no goal. A component
   that made the harness depend on it would belong in the core repository instead.
2. **They do not belong to a layer the existing repositories own.** The principles are not a
   session, a context, a tool or an extension; the goal is not the session it is recorded
   in. That is what places them here rather than in a layer's repository.
3. **A principle is not a step, and neither is a fact.** What must be followed is delivered
   in layers; how to do something is a skill; what is true is retrieved. The split runs
   where the reading mechanism changes, not where the subject matter changes.
4. **A goal is state inside one session.** It is not a child, not a job, and not a team
   member's agent — `subagent.md` says so, and this repository agrees.
5. **`master` receives nothing but merges.** Work on `feature/<topic>`, merge into
   `development`, reach `master` through a pull request.
6. **No private topology in committed content.**

## Document rules

- Type first: reference states *what*, explanation states *why*, how-to states *steps*.
- Each document has a scope section stating what it fixes and at what granularity.
- Links, never copies. Mermaid for diagrams.

## Commits

- Signed; the identity is in `AGENTS.local.md`.
