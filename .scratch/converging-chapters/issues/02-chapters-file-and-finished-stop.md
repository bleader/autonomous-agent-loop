# 02: CHAPTERS.md and the Finished stop

**What to build:** Projects get a `CHAPTERS.md` file. `init` creates it from the template, where a heading and short explanation describe the line format `- [M] slug: question` and its markers. `loop.sh` refuses to start without it. When nothing is left to pick, the Project is Finished: the loop prints and journals `project finished`, makes one commit and exits 0. The model-judged stop goes away: no more `DONE` reply and no more empty-backlog plan session, in the loop, the fake agent and the prompts.

**Blocked by:** None (can start immediately)

**Status:** resolved

Spec: `.scratch/converging-chapters/spec.md`. Detailed steps: the matching task in `docs/superpowers/plans/2026-11-22-converging-chapters.md`. Behaviour source of truth: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking files, commits and exit status only. (Task 2)

- [x] `init` creates `CHAPTERS.md`, with its format explained
- [x] The startup check fails when `CHAPTERS.md` is missing
- [x] With an empty backlog and no Open or Proposed Chapter: no Session runs, `project finished` is journaled and printed, one commit is made, exit 0
- [x] `DONE` is no longer read; grepping `loop.sh`, `prompts`, `template` and `tests` for `DONE`, `backlog empty` and `extend the plan` finds nothing
- [x] Test `setup()` creates an empty `CHAPTERS.md`; the suite passes

## Comments

- 2026-11-22 Implemented in a0e63a1, 7e3c2d9 (startup check and template tests).
