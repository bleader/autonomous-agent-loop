# Readable output: title, commits, Introduction, Conclusions

Status: ready-for-agent

Terms: `GLOSSARY.md`. Current behaviour: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`, to be updated with this work. Constraint: `docs/adr/0001-chapters-converge-projects-stay-open.md`.

## Problem Statement

A human finishes a Run with good Chapters, but the result is hard to share and to follow:

- Every book is titled "Research", because the title lives in a separate file the human must remember to edit.
- `git log` is unreadable: each commit subject is a whole backlog line, refs included, often several hundred characters long. Retries of a crashed Task look identical to each other and to the successful attempt.
- The Introduction says only that an agent loop wrote the book. It doesn't give the Topic, the goal, where the source is, or which Tool version ran.
- Nothing condenses the answers. A reader must open every Chapter to learn what the book concludes. On a real Project the human had to write the Introduction and request a Conclusions page by hand.
- Nothing explains how to write a good Brief, so neither a person nor an agent can reliably draft one from a discussion.

## Solution

The Brief starts with a title, a topic and a goal. The loop copies the title into the book and generates the Introduction from the Brief and the Journal, ending with a history of the Runs and the Tool version each one used. Every commit gets a short subject of at most 72 characters, with the full detail in its body. The book gains a Conclusions page that grows as each Chapter closes, plus cross-cutting findings once no work is left. A guide explains how to write a Brief, for people and agents alike.

## User Stories

### Brief and title

1. As a human, I want title, topic and goal fields at the top of the Brief, so that I describe the Project in one file.
2. As a human, I want the book's title taken from the Brief, so that no book is called "Research" again.
3. As a human, I want a title containing quotes, ampersands, slashes or backslashes to work, so that I can choose any title.
4. As a human, I want the loop to refuse to start while a field is missing or still a placeholder, naming the field, so that I know what to fix.
5. As a human with an older Project, I want a Brief without a title field to give a warning and still run, so that updating the Tool doesn't break my Project.
6. As a human with an older Project, I want its title, Introduction and Conclusions left alone until I add the title field, so that my hand edits survive.
7. As a human, I want a changed title or goal picked up at the next Run, so that I can correct the Brief at any time.

### Brief guide

8. As a human, I want a guide explaining each part of the Brief, so that I can write a good one step by step.
9. As a human, I want good and bad examples of questions with their "Answered when", so that my Chapters have a clear end.
10. As an agent, I want the same guide to be enough to draft a Brief from a discussion, so that a human can start from a draft.
11. As a human, I want the guide to end with a checklist, so that I can check a Brief before a long Run.
12. As a human, I want the guide to limit "What is already known" to 20 lines, so that the Brief, loaded in every Session, stays small.
13. As a human, I want the README and the template to point to the guide, so that I find it when I need it.

### Commits

14. As a human, I want every commit subject the loop writes to be at most 72 characters, so that `git log --oneline` is readable.
15. As a human, I want the subject to start with the Chapter's slug, so that I can see which Chapter a commit belongs to.
16. As a human, I want commits outside any Chapter to start with `plan:` or `loop:`, so that they stand out from Chapter work.
17. As a human, I want the Session to write a short title for what it did, so that the subject describes the result rather than the request.
18. As a human, I want a shortened task description when the Session gives no title, so that every commit still has a useful subject.
19. As a human, I want the full Task and the Session's summary in the commit body, so that shortening the subject loses nothing.
20. As a human, I want failed and blocked Sessions to say so in the subject, so that I can tell a retry from a success.
21. As a human, I want `JOURNAL.md` lines to keep the full Task, so that Chapter budgets are still counted correctly.

### Introduction

22. As a reader, I want the Introduction to state the topic and the goal, so that I know what the book is for.
23. As a reader, I want links to the Tool, the Project's repo and its Brief, so that I can see how the book was made.
24. As a human, I want links left out when a repo has no remote, so that the Introduction never has broken placeholders.
25. As a human, I want credentials in a remote URL never written to the book, so that sharing it is safe.
26. As an author, I want a run history at the end of the Introduction, so that I know where to pick up, while other readers can skip it.
27. As an author, I want each row to show date, Tool version, Sessions run and Chapters closed, so that I can see what each Run did.
28. As an author, I want a version with uncommitted Tool changes marked as such, so that I don't trust a version that isn't exact.
29. As a human, I want a notice when the Tool version differs from the previous Run's, so that I can expect changes in behaviour.
30. As a human, I want Session edits to the Introduction undone, so that it only ever says what the Brief and the Journal say.

### Conclusions

31. As a reader, I want one page condensing every Closed Chapter's answer, so that I can learn the results without reading the whole book.
32. As a reader, I want each entry to link to its Chapter, so that I can check the sources.
33. As a reader, I want cross-cutting findings at the top, so that I see first what matters across Chapters.
34. As a reader, I want Conclusions to keep the Chapters' confidence words, so that a "likely" doesn't become a fact.
35. As a human, I want a Chapter's entry written when it closes, so that the page is useful even if the Project is never Finished.
36. As a human, I want a reopened Chapter's entry replaced when it closes again, so that the page has one current entry per Chapter.
37. As a human, I want the cross-cutting findings written by one Session when no other work is left, so that they draw on every Closed Chapter.
38. As a human, I want that Session run again only if a Chapter has closed since, so that restarting a Finished Project doesn't repeat it.
39. As a human, I want a Conclusions page the loop didn't create left alone, so that a page I wrote or requested is never overwritten.

## Implementation Decisions

### Brief

- The Brief starts with three single-line fields, before its first second-level heading: `Title:`, `Topic:` and `Goal:`. The goal is one or two sentences. The free-form context paragraph stays, below them.
- A `Title:` field opts the Project in. With it, all three fields must be present, non-empty and not a `<placeholder>`; otherwise the loop exits 1 and names the field.
- Without it, the loop prints a warning and leaves the book title, Introduction and Conclusions alone. The existing refusal of an unedited template still applies.
- The template and the example Brief use the new fields. The template gains an optional "What is already known" section.

### Run start

- After the startup checks, the loop commits pending human edits, then journals `run started: agent-loop <version>`, updates the title and the Introduction, and makes one commit. This is one extra commit per Run. It also happens in Projects that haven't opted in, so that their history exists once they do.
- The version comes from `git describe` on the Tool, with tags, falling back to the commit hash, and marked `-dirty` for uncommitted changes. If the Tool isn't a git repo, the version is `unknown`.
- If the version differs from the last `run started` line, the loop prints a notice with both versions. It never blocks or migrates.
- The title replaces the one in the book's configuration, escaped for TOML. Other settings are kept. A Project without a book configuration is left without one.

### Introduction

- Generated by the loop, never by a Session. It holds the topic, the goal, a notes section with the links, then the run history. Hand edits are overwritten.
- It is regenerated at Run start and before each Session's commit, so that it is current whenever a Run stops, with no extra commit at the end.
- The run history is computed from the Journal only. A row covers the lines from one `run started` line to the next. Runs with no Session are omitted, as are Runs from before this feature. `[warn]` lines don't count as Sessions.
- Links come from each repo's `origin` remote. SSH forms are converted to https, a trailing `.git` is removed, and user names, passwords and tokens are stripped. Without a remote, the name appears without a link.
- The Brief link uses GitHub's URL form for github.com and the Gitea/Forgejo form for every other host. Known limit: it is wrong for other forges, such as GitLab.
- The Introduction joins the protected files in opted-in Projects.

### Commits

- Subject: `<prefix>: <title>`, at most 72 characters in total, cut at a word boundary with `...` when needed. It must not cut a multi-byte character.
- Prefix: the Chapter's slug if the Task has one, opening and closing included; otherwise `plan` for plan Tasks and `loop` for everything else (book build fixes, stray Tasks, the cross-cutting findings, human edits, run start, project finished).
- Title: from a `TITLE: <text>` line, the first line of `REPLY.txt`. It is removed from the summary, which otherwise keeps its current rules, including `BLOCKED:`.
- Fallback title: the Task description without its marker, type, slug and refs.
- A failed Session's title starts with `Failed:` and a blocked one's with `Blocked:`.
- Body: the full Task line, then the summary.
- The Journal format doesn't change, except for the new loop events named here. Nothing may read commit messages.

### Conclusions

- The template ships the page with a hidden marker comment and lists it in the table of contents right after the Introduction. In an opted-in Project without the page, the loop creates both at Run start.
- The marker means the loop owns the page. A page without it is protected from Sessions and gets no Conclusions work.
- Layout: a note that the page adds no new research, then the cross-cutting findings, then one entry per Closed Chapter in book order. The link to the Chapter goes on its own line under the entry's heading, not in the heading, where it breaks the book's navigation.
- The `close chapter` Session writes or replaces its own Chapter's entry. No extra Session is used.
- The loop journals `chapter closed: @slug` when a close succeeds and `conclusions updated` when the cross-cutting Session succeeds.
- New synthetic Task, last in the pick order just before Finished: a write Task for the cross-cutting findings. It is picked only if the loop owns the page and a `chapter closed` line comes after the last `conclusions updated` line. This is a loop rule, not model judgment, as ADR 0001 requires.
- That Session reads the Chapters' opening pages, edits only the cross-cutting part and does no research.

### Documents and prompts

- The guide is one plain document in the Tool, not a skill, so that any agent can use it.
- The common prompt explains the `TITLE:` line; the write prompt explains Conclusions entries and the cross-cutting Session. Both stay short.
- The README and the design document are updated, including the one-commit-per-Session rule, which now has the Run start exception.

## Testing Decisions

- **One seam, the existing one:** the test script runs the real loop end to end in throwaway git repos, with the fake agent as `AGENT_CMD`. No new seam and no tests of internal functions.
- **A good test** sets up Project files, runs the loop with small limits, and checks only what a human could see: files, commit messages, loop output, prompts and exit status.
- **Fake agent:** gains keywords for replying with a title, replying with an overlong title, and editing the Introduction or the Conclusions.
- **Tool version tests** need the throwaway Tool directory to be a tagged git repo; the other tests can keep `unknown`.
- **Cover:**
  - the title is copied, including special characters; each missing or placeholder field is refused by name; a Brief without a title warns, runs and changes nothing;
  - subjects never exceed 72 characters; slug, `plan` and `loop` prefixes; title from the reply; fallback without refs; `Failed:` and `Blocked:`; full Task and summary in the body; `TITLE:` doesn't reach the Journal summary;
  - the Introduction has topic, goal and links; no link without a remote; credentials are stripped; Session edits are restored;
  - the run history has one row per Run with correct counts and omits empty Runs; the version notice appears only on a change;
  - the cross-cutting Task runs once before Finished, not again on restart, and again after another Chapter closes;
  - an unmarked Conclusions page is never changed and gets no Task;
  - Chapter budgets still count correctly.
- **Existing tests updated, not removed:** commit counts gain the Run start commit, and exact subjects such as `human edits` gain their prefix.
- **Prior art:** the existing blocks for protected files, Chapter lifecycle, Finished and `init` follow this pattern.
- **Prompts and the guide** can't be tested with the fake agent. Check them on a real Project: titles describe the work, Conclusions entries match their Chapters, and an agent given only the guide and a discussion drafts a Brief the loop accepts.

## Out of Scope

- `QUESTIONS.md`, Improvement Passes, Follow-up Projects and filling the Conclusions of Chapters closed before this feature: a second spec.
- A loop warning when "What is already known" exceeds 20 lines: also the second spec. Here only the guide states the limit.
- Rewriting existing commits.
- Migrating Projects between Tool versions, or blocking a Run on a version change.
- Preserving hand edits to the Introduction.
- Pushing to a remote.

## Further Notes

- The model for the Introduction and Conclusions is what the human made by hand on the SDN Project (commits `321009e`, `f978b13` and `e896f3d` there).
- Keep the Journal events exactly as named: the run history, the version notice and the cross-cutting Task all depend on them, and the second spec will too.
