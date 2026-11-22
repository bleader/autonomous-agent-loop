# 03: Open Chapters and run their Tasks

**What to build:** Proposed Chapters open in `CHAPTERS.md` order, at most `MAX_CHAPTERS` (default 2) Open or Wrapping up at a time. Opening runs a synthetic `[plan] open chapter @slug: <question>` Session. When it exits 0 the Chapter becomes `[>]`, whatever the reply. The loop picks stray Tasks first: Tasks with no `@slug` of a known Chapter, such as the seed Task, book build fixes and untagged Tasks. Then it picks Tasks of the first Open Chapter, then the second. Every prompt gets a `## Chapters` section (the whole file) before the notes index. The progress line gains `| chapters: A closed, B open, C proposed`. Prompts: the template seed Task turns the Brief's questions into Proposed Chapters. The plan prompt's open-chapter step creates `book/src/<slug>/index.md` and its `SUMMARY.md` entry, or reads the open questions on a reopen, and queues at most 3 tagged research Tasks. The common prompt's rules: tag follow-up Tasks with `@slug`, only for your own Chapter. A question beyond your Chapter goes to `CHAPTERS.md` as a Proposed Chapter. Never change a marker in `BACKLOG.md` or `CHAPTERS.md`.

**Blocked by:** 02

**Status:** resolved

Spec: `.scratch/converging-chapters/spec.md`. Detailed steps: the matching task in `docs/superpowers/plans/2026-11-22-converging-chapters.md`. Behaviour source of truth: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking files, commits and exit status only. (Tasks 3 and 4, merged; the relevant parts of Task 9 for prompts and template seed)

- [x] With 3 Proposed Chapters and `MAX_CHAPTERS=2`, the first two become `[>]` in order and the third stays Proposed
- [x] The opening Session's tagged research Task runs next, and the opening is journaled
- [x] The prompt contains `## Chapters` and the Chapter lines
- [x] Progress lines show Chapter counts and stay within 120 characters; the existing progress checks are updated
- [x] A stray book build fix runs before Chapter Tasks; the first Open Chapter's Task runs before the second's
- [x] The fake agent handles `open chapter` by appending one tagged research Task
- [x] The seed Task, plan prompt and common prompt are updated as described; prompts stay short
- [x] The test suite passes

## Comments

- 2026-11-22 Implemented in 7251d78, 1200db1 (prompts, seed).
