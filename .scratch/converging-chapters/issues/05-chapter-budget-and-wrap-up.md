# 05: Chapter budget and wrap-up

**What to build:** Each Open Chapter gets a session budget, `CHAPTER_BUDGET` (default 15). Sessions are counted from `JOURNAL.md`: lines containing `] @slug ` after the last line containing `open chapter @slug:`. Failed Sessions count. Before each pick, an Open Chapter at or over budget becomes Wrapping up (`[~]`) with a journal line. Open research Tasks of Wrapping-up Chapters are marked Dropped (`[-]`), now and later, while write and review Tasks keep running. A reopened Chapter starts a fresh count. Prompt: the research prompt's follow-up step tags follow-ups with the Chapter's `@slug` and sends new questions to `CHAPTERS.md`.

**Blocked by:** 03

**Status:** resolved

Spec: `.scratch/converging-chapters/spec.md`. Detailed steps: the matching task in `docs/superpowers/plans/2026-11-22-converging-chapters.md`. Behaviour source of truth: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking files, commits and exit status only. (Task 6; the research prompt part of Task 9)

- [x] Over budget: the Chapter becomes `[~]`, the change is journaled, its open research is `[-]`, and its write Task still runs
- [x] A Chapter whose journal shows a later `open chapter` line is counted from there and stays Open
- [x] Research Tasks appended later to a Wrapping-up Chapter are Dropped before the next pick
- [x] The research prompt is updated as described
- [x] The test suite passes

## Comments

- 2026-11-22 Implemented in 095cef5, 1200db1 (research prompt).
