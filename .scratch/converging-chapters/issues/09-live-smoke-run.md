# 09: Live smoke run

**What to build:** Check on the research machine, with its local model, that the prompts make Chapters converge in practice. Create a Project from `examples/agent-loop.md` and run about 40 Sessions with `CHAPTER_BUDGET=10`.

**Blocked by:** 08

**Status:** ready-for-human

Commands: `docs/superpowers/plans/2026-11-22-converging-chapters.md`, Task 10 step 3.

- [ ] At least one `chapter closed` line, and that Chapter's `index.md` answers its question
- [ ] `mdbook build book` succeeds
- [ ] Notes cite sources
- [ ] No untagged research or write Task in `BACKLOG.md`
- [ ] New questions appear in `CHAPTERS.md`, not in the backlog
- [ ] No `[F]` Task caused by a format problem
