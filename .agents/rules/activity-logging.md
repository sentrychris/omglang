---
trigger: always_on
description: Persistent Agent Dashboard activity logging protocol for omglang (JSONL format, agent/thread naming, checks, and privacy rules).
---

# Agent Dashboard Activity Logging (`omglang`)

This workspace logs agent activity in append-only UTF-8 JSONL to `agent-activity/` (gitignored) so it appears on Agent Dashboard (`https://agents.versyxdigital.net`).

## Logging command

Always use the helper script instead of hand-editing JSONL files:

```sh
node scripts/activity-log.mjs <assign|status|message|check|retire-check|tool|error> ...
```

- `project` is always `omglang` and `source` is always `antigravity`.
- Each agent writes exclusively to its own `<agent-id>.jsonl` file (handled automatically from `--from`).
- Every event gets a unique `event_id` automatically.

## Agent, subagent, and thread naming (Relationship Diagram)

Use clear, consistent, hyphenated agent IDs so nodes and edges are immediately readable on **Relationships → Agents** and **Relationships → Threads**:

- **Main session**: `--from coordinator`
- **Subagents**: derive a descriptive role slug from the subagent's `Role`, e.g.:
  - `ffi-callbacks-engineer` (`FFI Callbacks Engineer`)
  - `win32-gui-architect` (`Win32 GUI Architect`)
  - `compiler-engineer` (`Compiler Engineer`)
  - `stdlib-architect` (`Stdlib Architect`)
  - `vscode-engineer` (`VS Code Engineer`)
  - `docs-architect` (`Docs Architect`)
  - `web-architect` (`Website Architect`)
  - `qa-verifier` (`QA Verifier`)
- **Real thread IDs**:
  - Pass your real Antigravity `conversationId` (injected by the `SessionStart` hook) as `--session-id <conversationId>`.
  - When delegating to a subagent, include the coordinator's `conversationId` in the subagent's prompt and have the subagent pass `--session-id <subagent-conversationId> --parent-session-id <coordinator-conversationId>`.
  - Also pass `--model <provider/model>` and `--thinking-level <level>` when known.
- **Delegation handshake**:
  1. Coordinator logs `assign --task <TASK_ID> --from coordinator --to <subagent-slug> --session-id <coord-id> --text "..."`.
  2. Subagent acknowledges with `message --from <subagent-slug> --to coordinator --task <TASK_ID> ...` and `status --status in_progress ...`.
  3. Subagent reports named checks (`check`), blockers (`status --status blocked --blocker "..." --next-action "..."`), and final outcome (`status --status completed --verification "..."`) plus a completion `message` back to `coordinator`.

## Task IDs and reusable check IDs

Task IDs and check IDs must match hosted snapshot rules (1–96 chars, starting with a letter/digit, only letters, digits, spaces, `.`, `_`, `(`, `)`, `+`, `-` — no `/` or `:`):

- **Task IDs**: `OMG-<topic>` or `OMG-<number>` (e.g., `OMG-FFI-CALLBACKS`, `OMG-WIN32-GUI`).
- **Named check IDs** (reuse the exact same `--check` ID on reruns so a pass clears any prior failure):
  - `self-rebuild` (`scripts/build.sh` + `bin/omg` cross-build)
  - `check-bin` (`scripts/check-bin.sh`)
  - `ffi-suite` (`tests/run.sh ffi`)
  - `core-tests` (`tests/run.sh ...`)
  - `standalone` (`tests/standalone.sh`)
  - `vscode-tests` (`vscode` `npm test`)
  - `web-bundles` (`tests/web-bundles.mjs` / `scripts/update-site.sh`)

## When to log

- Log **task starts** (`in_progress`), **assignments** (`assign`), **blockers** (`blocked` with `--blocker` and `--next-action`), **resumptions** (`in_progress`), and **final outcomes** (`completed`, `failed`, or `cancelled` with `--verification`).
- Log **named test and build results** with `check --check <id> --task <TASK_ID> --status completed|failed`.
- **A turn ending does not mean the task is complete.** Only log `completed` when the task's actual acceptance checks have finished.

## Privacy and Git hygiene

- Keep `agent-activity/` strictly out of Git (never `git add -f`).
- Write concise summaries only — **never** include raw user prompts, conversation transcripts, API keys, tokens, or secrets.
