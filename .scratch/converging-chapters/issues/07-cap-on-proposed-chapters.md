# 07: Cap on Proposed Chapters

**What to build:** When there are more than `MAX_PROPOSED` (default 10) Proposed Chapters not ending in `(human)`, the loop picks `[plan] prune proposed chapters to at most N` before stray Tasks and Chapter work. `(human)` lines are neither counted nor pruned. Prompt: the plan prompt gains a prune-proposed step (merge duplicates, drop off-Brief entries, never touch `(human)` or non-Proposed lines). Its process-inbox step turns a new-topic request into a Proposed Chapter ending with ` (human)`, and a request about an Open Chapter into tagged Tasks.

**Blocked by:** 02

**Status:** resolved

Spec: `.scratch/converging-chapters/spec.md`. Detailed steps: the matching task in `docs/superpowers/plans/2026-11-22-converging-chapters.md`. Behaviour source of truth: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking files, commits and exit status only. (Task 8; the plan prompt part of Task 9)

- [x] 2 agent Proposed Chapters and `MAX_PROPOSED=1` → the prune plan is journaled
- [x] 1 agent and 2 `(human)` Proposed Chapters with `MAX_PROPOSED=1` → no prune, and the first Chapter opens
- [x] The plan prompt is updated as described
- [x] The test suite passes

## Comments

- 2026-11-22 Implemented in 7ef3591, 1200db1 (plan prompt).
