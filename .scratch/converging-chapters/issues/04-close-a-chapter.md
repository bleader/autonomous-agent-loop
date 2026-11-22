# 04: Close a Chapter

**What to build:** When an Open or Wrapping-up Chapter has no open Task, the loop picks `[write] @slug close chapter: <question>` for it. This comes before opening new Chapters. That Session's prompt gets `## Chapter tasks not done`, listing the Chapter's Blocked, Failed and Dropped Tasks. On exit 0 the Chapter becomes `[x]` and the loop prints `chapter closed: @slug`. Prompt: the write prompt gains a "Closing a chapter" section. It rewrites `index.md` with the question, a one-paragraph answer, links to the Chapter's Sections and `## Open questions`, writes no new Section and appends no Task.

**Blocked by:** 03

**Status:** resolved

Spec: `.scratch/converging-chapters/spec.md`. Detailed steps: the matching task in `docs/superpowers/plans/2026-11-22-converging-chapters.md`. Behaviour source of truth: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking files, commits and exit status only. (Task 5; the write prompt part of Task 9)

- [x] Full lifecycle: one Proposed Chapter is opened, its Task runs, the close Session runs third, the Chapter is `[x]`, `chapter closed: @slug` is printed, then Finished with exit 0
- [x] The close prompt lists `[!]`, `[F]` and `[-]` Tasks of the Chapter, not `[x]` ones
- [x] A close Session with a non-zero exit leaves the Chapter's marker unchanged
- [x] The write prompt is updated as described
- [x] The test suite passes

## Comments

- 2026-11-22 Implemented in d5de45f, 1200db1 (write prompt).
