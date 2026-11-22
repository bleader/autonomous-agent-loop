# Converging Chapters

Status: ready-for-agent

Source of truth for behaviour: the "Chapters", "One iteration", "Context budget" and "Testing" sections of `docs/superpowers/specs/2026-11-08-agent-loop-design.md`. Why: `docs/adr/0001-chapters-converge-projects-stay-open.md`. Terms: `GLOSSARY.md`. A step-by-step plan exists in `docs/superpowers/plans/2026-11-22-converging-chapters.md`.

## Problem Statement

A human starts a Run on a Project and comes back later expecting something to review. Instead the backlog only grows: every research, write and review Session queues more Tasks, a small model asked to find gaps always finds some, and the plan session that was supposed to say `DONE` never once did. Nothing ever reaches a state the human can read as finished work, and the Run never stops on its own except on `MAX_SESSIONS`.

## Solution

Make each Chapter converge while the Project stays open-ended. A Chapter answers exactly one question. The Brief's questions become the first Proposed Chapters; only a few Chapters are Open at a time; each Open Chapter has a session budget, after which it is Wrapping up (no new research, only writing and review) and then Closed. A Closed Chapter is frozen for the agent and ready for the human. New directions found by Sessions become Proposed Chapters in a capped queue, not new Tasks. Every transition is a deterministic `loop.sh` rule, never model judgment. When nothing is left to pick, the Project is Finished and the loop stops by itself.

## User Stories

1. As a human, I want the Brief's questions to become Proposed Chapters automatically on the first Session, so that I don't have to write the Chapter list myself.
2. As a human, I want each Chapter to answer exactly one question, so that I can judge a Chapter on whether it answers it.
3. As a human, I want at most `MAX_CHAPTERS` Chapters Open at a time, so that work concentrates and Chapters actually finish.
4. As a human, I want Proposed Chapters opened in the order they appear in `CHAPTERS.md`, so that file order is my priority control.
5. As a human, I want the opening Session to create the Chapter's `index.md` with its question and add it to `SUMMARY.md`, so that the book shows the Chapter from the start.
6. As a human, I want the opening Session to queue at most 3 research Tasks, so that a Chapter doesn't fan out on day one.
7. As a human, I want a Chapter to become Open whenever its opening Session exits 0, whatever it replied, so that a Chapter whose opening found nothing still converges to a Closed Chapter with an empty answer.
8. As a human, I want each Open Chapter to get a session budget (`CHAPTER_BUDGET`), so that no Chapter stays Open forever.
9. As a human, I want a Chapter's sessions counted from `JOURNAL.md` since its last opening, failed Sessions included, so that the count is visible and reproducible.
10. As a human, I want an Open Chapter over budget to become Wrapping up, with a journal line saying so, so that I can see when and why it stopped researching.
11. As a human, I want the open research Tasks of a Wrapping-up Chapter marked Dropped, now and later, so that it only writes and reviews what it already has.
12. As a human, I want write and review Tasks of a Wrapping-up Chapter to keep running, so that existing material still becomes prose.
13. As a human, I want an Open or Wrapping-up Chapter with no open Task to get a close chapter Session, so that it closes as soon as its work is done.
14. As a human, I want the close chapter Session to rewrite `index.md` with the question, a one-paragraph answer, links to its Sections and open questions, so that the Chapter's opening page is a summary I can review first.
15. As a human, I want the close chapter prompt to list the Chapter's Blocked, Failed and Dropped Tasks, so that unanswered work ends up as open questions instead of vanishing.
16. As a human, I want a Chapter marked Closed when its close Session exits 0, and a `chapter closed: @slug` progress line, so that I know there is something new to review.
17. As a human, I want Closed Chapters frozen: open Tasks tagged with them Dropped and session edits to their files restored with a saved diff and a journal warning, so that what I reviewed doesn't change under me.
18. As a human, I want a book build fix allowed to edit a Closed Chapter's files, so that a broken build can still be repaired.
19. As a human, I want to reopen a Closed Chapter by setting its marker back to `[ ]`, so that I can ask for more work on it.
20. As a human, I want a reopened Chapter to get a fresh budget and its opening Session to read its open questions, so that reopening picks up where it left off.
21. As a human, I want to reorder, delete or add Proposed Chapters by editing `CHAPTERS.md`, so that I steer the Run without stopping it.
22. As a human, I want an INBOX request for a new topic to become a Proposed Chapter ending with ` (human)`, so that my additions are marked as mine.
23. As a human, I want a prune plan when Proposed Chapters without `(human)` exceed `MAX_PROPOSED`, merging duplicates and dropping the weakest, so that the queue stays small.
24. As a human, I want `(human)` Proposed Chapters neither counted toward `MAX_PROPOSED` nor pruned, so that the agent never discards my requests.
25. As a human, I want the loop to stop with exit 0 and a `project finished` journal line and commit when there is no stray Task, no Open Chapter and nothing Proposed, so that a finished Run ends cleanly.
26. As a human, I want to restart a Finished Project by adding to INBOX or `CHAPTERS.md`, so that a Project is never truly over.
27. As a human, I want the progress line to show Chapter counts (closed, open, proposed) next to Task counts, still within 120 characters, so that I can follow convergence at a glance.
28. As a human, I want Tasks the loop could not run (unknown type, 3 crashes) marked Failed `[F]`, distinct from Blocked `[!]`, so that I can tell agent-reported problems from loop problems.
29. As a human, I want `loop.sh` to refuse to start when `CHAPTERS.md` is missing, so that an old or broken Project is caught early.
30. As a human, I want `loop.sh init` to create `CHAPTERS.md` from the template with its format explained, so that a new Project is ready to run.
31. As a human, I want the template seed Task to turn the Brief's questions into Proposed Chapters, so that the first Session bootstraps the Chapter list.
32. As a Session, I want every Task line to name its Chapter with `@slug` after the type, so that the loop knows which Chapter a Task belongs to.
33. As a Session, I want `CHAPTERS.md` in my prompt, so that I can tag Tasks correctly and avoid proposing a question that already exists.
34. As a Session, I want to append follow-up Tasks only for my own Chapter, so that work stays inside the Chapter that is converging.
35. As a Session, I want to propose a question beyond my Chapter by appending a Proposed Chapter line, so that new directions are kept without growing the backlog.
36. As a Session, I want to be told never to change a marker in `BACKLOG.md` or `CHAPTERS.md` nor edit a Closed Chapter, so that I don't break the loop's state.
37. As a review Session, I want each Section to get exactly one review that queues nothing, listing unfixable problems under the Chapter's open questions, so that write→review ping-pong can't happen.
38. As the loop, I want stray Tasks (no `@slug` of a known Chapter: the seed Task, book build fixes, untagged Tasks) picked before Chapter Tasks, so that they never get stuck behind Chapters.
39. As the loop, I want Tasks of the first Open or Wrapping-up Chapter picked before the second's, so that Chapters close one after another instead of all dragging on.
40. As the loop, I want Chapter transitions applied before each pick, so that the picked Task always reflects the current Chapter states.
41. As the loop, I want Chapter files under `book/src/<slug>/`, so that protecting a Closed Chapter is protecting one directory.
42. As a maintainer, I want the `DONE` reply and the empty-backlog plan session removed, so that there is one stop rule (Finished) rather than a model-judged one.

## Implementation Decisions

- **One module changes behaviour: `loop.sh`.** Everything else is prompts, template and docs. No new scripts, no dependencies beyond bash, coreutils, git.
- **New Project file `CHAPTERS.md`**, owned by the loop but editable by the human. One line per Chapter, in priority order: `- [M] slug: question`. Markers: `[ ]` Proposed, `[>]` Open, `[~]` Wrapping up, `[x]` Closed. Slugs are `[a-z0-9-]+`. Any other line (heading, format explanation) is ignored. A Proposed line added by the human ends with ` (human)`.
- **Task line format** gains an optional Chapter tag: `- [M] [type] @slug description (refs: ...)`. Task markers: `[ ]` open, `[x]` Done, `[!]` Blocked, `[F]` Failed, `[-]` Dropped. Plan Tasks and book build fixes carry no `@slug`.
- **Synthetic Tasks** (never in the backlog, so marking them is a no-op): `[plan] open chapter @slug: <question>`, `[write] @slug close chapter: <question>`, `[plan] prune proposed chapters to at most N`. The close Task's `@slug` placement makes it count toward the Chapter's sessions; the open Task's `open chapter @slug:` text resets the count.
- **Pick order, first match wins:** inbox → prune backlog (`MAX_OPEN`) → prune proposed (`MAX_PROPOSED`) → first stray Task → close the first Open/Wrapping-up Chapter with no open Task → open the first Proposed Chapter if fewer than `MAX_CHAPTERS` Open/Wrapping-up → first open Task of the first Open/Wrapping-up Chapter → nothing: Finished.
- **Before each pick, `update_chapters`:** Open Chapters whose session count ≥ `CHAPTER_BUDGET` become Wrapping up (journal line); open research Tasks of Wrapping-up Chapters become Dropped; all open Tasks of Closed Chapters become Dropped.
- **Session count:** journal lines containing `] @slug ` after the last line containing `open chapter @slug:`. Failed Sessions count.
- **Transitions on Session result:** on exit 0 an open chapter Task sets the Chapter to `[>]` regardless of reply; a close chapter Task sets it to `[x]`. Non-zero exit changes nothing.
- **Protected files** extend from `AGENTS.md` and `prompts/` to `book/src/<slug>/` of every Closed Chapter, except during a `fix book build` Task. Same restore mechanism as today (restore from HEAD, remove new files, save diff, journal warning).
- **Prompt assembly:** after `## Task`, close chapter Tasks get `## Chapter tasks not done` (the Chapter's `[!]`, `[F]`, `[-]` Tasks); every prompt gets `## Chapters` with the whole `CHAPTERS.md`, before the notes index.
- **Settings (env vars):** `MAX_CHAPTERS` default 2, `CHAPTER_BUDGET` default 15, `MAX_PROPOSED` default 10.
- **Stop rule:** Finished (nothing to pick) → print, journal `project finished`, one commit, exit 0. The `DONE` reply is no longer read; `BLOCKED` still is.
- **Failed state:** unknown type and 3rd consecutive crash on a Task now mark `[F]` instead of `[!]`.
- **Startup check** requires `CHAPTERS.md` alongside the other Project files.
- **Progress line** before a Session: `tasks: X done, Y open, Z blocked | chapters: A closed, B open, C proposed | next: <task>`, open counting Open and Wrapping-up; extra line `chapter closed: @slug` after a successful close. All lines cut to 120 characters as today.
- **Template:** new `CHAPTERS.md` with a heading and the format explained; seed Task becomes a plan Task that appends one Proposed Chapter per Brief question, in order.
- **Prompts:** `common` (tag follow-ups with `@slug`, only for the own Chapter; new questions go to `CHAPTERS.md`; never change markers or edit Closed Chapters), `plan` (process inbox → `(human)` Proposed Chapters; prune proposed; open chapter creates/reopens `index.md`, `SUMMARY.md` entry, ≤3 research Tasks), `research` (follow-ups tagged, new questions proposed), `write` (files under `book/src/<slug>/`, close chapter rewrites `index.md`), `review` (one review per Section, queues nothing, unfixable problems to open questions). Keep each prompt short.
- **README:** document `CHAPTERS.md`, the new settings, review/steer/stop behaviour and the new Task line format.
- **Known limit, accepted:** a Session that forgets `@slug` produces a stray Task that runs first and counts toward no budget; enforced only by prompt.

## Testing Decisions

- **One seam:** `tests/test_loop.sh` runs the real `loop.sh` end to end in throwaway git repos, with `tests/fake-agent.sh` as `AGENT_CMD`. The fake agent picks its behaviour from keywords in the task line (e.g. `open chapter` appends one tagged research Task; `touch closed chapter` edits a Closed Chapter's file). No unit tests of internal helpers; the user confirmed this seam.
- **A good test** sets up `BACKLOG.md`, `CHAPTERS.md` and, where needed, `JOURNAL.md` history, runs the loop with small `MAX_SESSIONS` / `MAX_CHAPTERS` / `CHAPTER_BUDGET` / `MAX_PROPOSED`, and checks only observable results: file contents, `logs/*.prompt`, `logs/loop.out`, commit count, exit status. Never internal function names or intermediate variables.
- **Cover:** Failed `[F]` for unknown type and 3 crashes; Finished stop (no Session, one commit, journaled, exit 0); opening in order with the `MAX_CHAPTERS` limit; `## Chapters` in the prompt; Chapter counts in progress lines (≤120 chars); stray Tasks first, then the first Open Chapter's Tasks; full lifecycle open → work → close → Finished with `chapter closed` line; close prompt lists not-done Tasks and not Done ones; budget → Wrapping up, research Dropped, writing goes on; reopened Chapter's fresh budget; Closed Chapter Tasks Dropped and file edits restored with a diff; `MAX_PROPOSED` prune with `(human)` lines ignored; `init` creates `CHAPTERS.md`.
- **Existing tests updated, not removed:** `setup()` creates an empty `CHAPTERS.md`; progress line expectations gain the chapters segment; the empty-backlog/`DONE` test is replaced by the Finished test; the fake agent's `backlog empty` case is deleted.
- **Prior art:** the existing blocks in `tests/test_loop.sh` (protected file restore, `MAX_OPEN` prune, progress lines, init) use exactly this pattern.
- **Prompts** are verified by the live smoke run on the research machine (~40 Sessions, `CHAPTER_BUDGET=10`): at least one Chapter closed with an `index.md` that answers its question, `mdbook build book` succeeds, notes cite sources, appended research/write Tasks carry `@slug`, new questions appear in `CHAPTERS.md`, no `[F]` from format problems.

## Out of Scope

- Model-judged completion of a Chapter or a Project (rejected in ADR 0001).
- Defining a Finished Project by coverage of the Brief's questions.
- Enforcing `@slug` in code (rejecting or repairing untagged Tasks).
- Per-Section review counters beyond the "one review, queues nothing" prompt rule.
- Retry with backoff.
- Migrating existing Projects created before this change (they fail the startup check until `CHAPTERS.md` is added by hand).
- Guarding the Tool repo against absolute-path edits.

## Further Notes

- Runs happen on a separate research machine with only maki and a local LLM; all automated testing uses the fake agent locally.
- A Project may never be Finished, and that is expected (ADR 0001): the human reviews Closed Chapters as they appear.
- `MAX_OPEN` pruning stays as a safety net; Chapter budgets should normally keep the backlog small.
