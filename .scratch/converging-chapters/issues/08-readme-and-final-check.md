# 08: README and final check

**What to build:** A human reading the README can start, follow, review, steer and stop a converging-chapters Project. It covers `CHAPTERS.md` and its markers, the `@chapter` Task line format, one folder per Chapter under `book/src/`, the `chapter closed` progress line, reviewing Closed Chapters, steering through INBOX or `CHAPTERS.md` (reorder, add `(human)`, reopen), the Finished stop, and the `MAX_CHAPTERS`, `CHAPTER_BUDGET` and `MAX_PROPOSED` settings. Then a final verification pass.

**Blocked by:** 01, 04, 05, 06, 07

**Status:** resolved

Spec: `.scratch/converging-chapters/spec.md`. Detailed steps: the matching task in `docs/superpowers/plans/2026-11-22-converging-chapters.md`. Behaviour source of truth: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking files, commits and exit status only. (Task 9 README step, Task 10 steps 1–2)

- [x] The README is updated as described
- [x] Grepping `loop.sh`, `prompts`, `template`, `README.md` and `tests` for `DONE`, `backlog empty` and `extend the plan` finds nothing
- [x] The full test suite passes
- [ ] If shellcheck is installed, it shows no new warnings compared to before the feature

## Comments

- 2026-11-22 Implemented in 1200db1 (README), final test run green. Shellcheck item left open: shellcheck is not installed on the dev machine.
