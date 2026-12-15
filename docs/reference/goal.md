# Goal

A goal that advances across rounds, recorded in the session. The goal is state inside one
session: it is not a child, not a job, and not a team member's agent.

## Scope

This document fixes `eutopia-goal`: what a goal is, how it advances, when it terminates,
and what it deliberately does not do. It does not fix the loop that runs the rounds — that
is `eutopia-agent-loop`'s — nor how a child agent is started, which is
`eutopia-subagent`'s. It does not fix where a goal is stored, which is a value of
configuration.

## What a goal is

State inside one session that advances across rounds. A round is one complete advance: a
model call and tool execution.

**A goal is not a child.** A child is an agent with a parent; a goal is state. `subagent.md`
says so, and this repository agrees.

**A goal is not a job.** A job is background work with no agent of its own; a goal is
advanced by rounds that run an agent.

## The interface

```scheme
;; eutopia-goal — a goal's rounds, recorded in its session
(define goal
  (make-goal (id "coverage") (statement "Raise coverage to 80%") (round-limit 5)))

(goal-record! goal session)        ;; the goal enters the record; no session, no advance
(goal-advance! goal (conclusion "added tests") (reason "coverage 68 → 74"))
(goal-advance! goal (conclusion "coverage reached 80%") (reason "the target was the
                                                        statement") (met #t))
(goal-status goal)                 ;; active | met | cancelled | exhausted
(goal-cancel! goal)
(goal-rounds goal)                 ;; every round, in order
```

| Call | Meaning |
|:--|:--|
| `make-goal` | A goal: an id, a statement, and the limit on rounds |
| `goal-record! goal session` | Puts the goal in a session's record; a goal with no session cannot advance |
| `goal-advance! goal conclusion reason` | Records one completed round; `(met #t)` declares the goal met |
| `goal-status` | `active`, `met`, `cancelled` or `exhausted` |
| `goal-cancel!` | Ends the goal; its record stays in the session |
| `goal-rounds` | Every round, in order |

**A round is recorded as a `note` entry.** The session's vocabulary is not extended for state
the session does not own: a round is a statement the record keeps, and the projections that
read it are this component's.

**A goal advances only when a round completes.** Recording the round is this component's work;
deciding that a round is complete is the loop's, and the component takes the conclusion it is
given rather than asking a model whether it is done.

**An ended goal does not advance again.** The three ends are the whole set, so a fourth round
after any of them is refused rather than appended — a goal that could keep recording rounds
after it ended would have a status that means nothing.

## How it advances

Each round records a conclusion and its reason. The goal advances when a round's conclusion
advances it; it does not advance on a timer or on a model's say-so alone.

**The goal is met, is cancelled, or reaches the round limit** — those are the three ways a
goal ends. There is no fourth.

## Preconditions and postconditions

| Precondition | Postcondition |
|:--|:--|
| A goal exists in a session | It can be advanced by a round |
| A round completes | Its conclusion and reason are recorded |
| The goal is met | The goal ends, and its record remains in the session |
| The goal is cancelled | The goal ends, and its record remains in the session |
| The round limit is reached | The goal ends, and its record remains in the session |
| The session is unread | The goal cannot be advanced: it is state, and state needs a session |

## What this component does not do

It does not decide when to stop. The loop stops when the model requests no further tool, or
when the task is cancelled — there is no step budget and no notion of having done enough.

It does not start a child. A child is an agent with a parent, started by a provider; a goal
is state that a child's rounds may advance.

It does not decide what a goal is. A goal is a value the deployment supplies; this component
advances it and records it.

## Composition

`goal` is named in the composition alongside the sessions it is recorded in, so a deployment
that runs one round and stops — one that never advances — carries no goal.

## The obligation it carries

The layer this belongs to is necessary: a complete agent can be given something to
accomplish over more than one round. `goal` ships with the harness, and it has no "disabled"
configuration — a deployment that runs one round records no goal, rather than switching the
component off.
