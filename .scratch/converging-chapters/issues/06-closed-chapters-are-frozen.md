# 06: Closed Chapters are frozen

**What to build:** Before each pick, open Tasks tagged with a Closed Chapter are marked Dropped. If a Session edits, creates or deletes files under a Closed Chapter's `book/src/<slug>/`, they are restored the same way as `AGENTS.md` and `prompts/`: restored from HEAD, the diff saved in `logs/`, a warning journaled. The exception is a `fix book build` Task, which may edit them. Prompts: the common prompt forbids editing a Closed Chapter or its files. The review prompt gives each Section exactly one review that queues nothing; problems it can't fix go under the Chapter's `## Open questions`.

**Blocked by:** 03

**Status:** resolved

Spec: `.scratch/converging-chapters/spec.md`. Detailed steps: the matching task in `docs/superpowers/plans/2026-11-22-converging-chapters.md`. Behaviour source of truth: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking files, commits and exit status only. (Task 7; the common and review prompt parts of Task 9)

- [x] An open Task of a `[x]` Chapter is `[-]`, and another Chapter's Task runs
- [x] A Session edit to a Closed Chapter's file is reverted, and the diff is saved in `logs/*.protected.diff`
- [x] A `fix book build` Session's edit to a Closed Chapter's file is kept
- [x] The fake agent handles `touch closed chapter`
- [x] The common and review prompts are updated as described
- [x] The test suite passes

## Comments

- 2026-11-22 Implemented in 42854e0, 1200db1 (common, review prompts).
