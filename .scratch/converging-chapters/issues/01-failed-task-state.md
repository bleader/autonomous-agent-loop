# 01: Failed task state [F]

**What to build:** When the loop cannot run a Task, it marks it Failed (`[F]`) instead of Blocked (`[!]`), so the human can tell loop problems from agent-reported ones. This covers a Task whose type has no prompt and a Task that crashed 3 times in a row. Blocked (`[!]`) stays for a `BLOCKED:` reply.

**Blocked by:** None (can start immediately)

**Status:** resolved

Spec: `.scratch/converging-chapters/spec.md`. Detailed steps: the matching task in `docs/superpowers/plans/2026-11-22-converging-chapters.md`. Behaviour source of truth: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking files, commits and exit status only. (Task 1)

- [x] An unknown-type Task is marked `[F]` without running the agent, and a journal line is written
- [x] A Task that crashes 3 times in a row is marked `[F]`, and the next Task then runs
- [x] A `BLOCKED:` reply still marks `[!]`
- [x] The test suite passes

## Comments

- 2026-11-22 Implemented in 9ef4092.
