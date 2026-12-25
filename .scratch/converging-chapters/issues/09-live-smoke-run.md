# 09: Live smoke run

**What to build:** Check on the research machine, with its local model, that the prompts make Chapters converge in practice. Create a Project from `examples/agent-loop.md` and run about 40 Sessions with `CHAPTER_BUDGET=10`.

**Blocked by:** 08

**Status:** resolved

Commands: `docs/superpowers/plans/2026-11-22-converging-chapters.md`, Task 10 step 3.

- [x] At least one `chapter closed` line, and that Chapter's `index.md` answers its question
- [x] `mdbook build book` succeeds
- [x] Notes cite sources
- [x] No untagged research or write Task in `BACKLOG.md`
- [x] New questions appear in `CHAPTERS.md`, not in the backlog
- [x] No `[F]` Task caused by a format problem

## Comments

- 2026-12-25 Covered by real runs on real topics instead of the smoke run, criteria confirmed by the maintainer. Prompt lessons from those runs are in d6f4506.
