# 1. Engineering records live in the repository

2026-12-24. Accepted.

## Context

OMG and OMG OS are developed by agents, several at a time, whose
sessions end. What a session learned was in pull requests, commit
messages and a list of known issues. A new session had to work out the
state of everything again.

## Decision

These files hold it, and each fact has one home:

| File | Holds |
| ---- | ----- |
| `STATUS.md` | What works, how well, on what evidence |
| `BACKLOG.md` | What to do next, in lanes that can run at the same time |
| `ROADMAP.md` | Where it leads: milestones that can be checked |
| `ARCHITECTURE.md` | How the whole fits together, and its principles |
| `CHANGELOG.md` | What changed |
| `docs/adr/` | Decisions and their reasons |
| `docs/engineering/` | Dated notes: audits, investigations, measurements |
| `benchmarks/` | Programs that measure, and results worth keeping |
| `docs/agents/` | How to work here, and [known issues](../agents/known-issues.md) for users of the language |

One thread keeps the first five current. Others put what belongs there
in the description of their pull request, so that two threads do not
edit the same lines. Anyone may add a decision record or a dated note.

## Why not something else

GitHub issues would need the network and a token to read, and a session
in a container without either could not start. A wiki would not change
together with the code it describes.

## Consequences

The files can go out of date. The rule that a rating needs evidence
someone can repeat, and the `docs` suite that checks every link, are
there to slow that down.
