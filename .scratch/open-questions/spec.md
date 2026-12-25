# Open Questions: Improvement Passes and Follow-up Projects

Status: ready-for-agent

Blocked by: `.scratch/readable-output/spec.md` (tickets 01-08). This spec uses its Brief fields, Journal events, Conclusions page and Brief guide. Before splitting it into tickets, check it against the code as built.

Terms: `GLOSSARY.md`. Why: `docs/adr/0002-human-selects-follow-up-work.md` and `docs/adr/0001-chapters-converge-projects-stay-open.md`.

## Problem Statement

A Project ends with many Open Questions, spread over the opening pages of its Chapters. On one real Project, ten Chapters each left a list, mixing three kinds: work that was never done because a Session failed, small facts to look up, and checks that need a lab host.

The human wants to go further on some of them, but has poor tools for it. Reopening a Chapter pursues everything it left open, interesting or not, including questions no Session can answer. Starting a new Project means writing a Brief from scratch and carrying over by hand what is already known.

## Solution

The loop gathers every Open Question in one file, `QUESTIONS.md`, one line each, with its Chapter, its kind and what its answer would change. The human skims it and marks the questions worth pursuing:

- for an **Improvement Pass**: the Chapter reopens with only those questions as work, within a budget that depends on how many there are, then closes again;
- for a **Follow-up Project**: one command creates a new Project and drafts its Brief from those questions and from what the first Project concluded. The human reviews the draft before anything runs.

Nothing is pursued unless the human selects it.

## User Stories

### Gathering and selecting

1. As a human, I want all Open Questions in one file, so that I don't have to read every Chapter to find them.
2. As a human, I want each question on one line with its Chapter, so that I can skim a long list.
3. As a human, I want each question to say what its answer would change, so that I can judge whether it is worth pursuing.
4. As a human, I want no ranking from the model, so that I'm not misled by an unreliable score.
5. As a human, I want questions a Session can research told apart from those needing a lab test or a decision, so that I know what the loop can do.
6. As a human, I want to select questions by changing a marker, so that it works like the Chapter list.
7. As a human, I want questions kept grouped by Chapter, so that the file stays readable after several passes.
8. As a human, I want near-duplicates merged and questions that would change nothing left out, so that the list stays short.
9. As a reader, I want each Chapter to keep its own complete list of open questions, so that the book is honest about its limits.
10. As a human, I want Sessions unable to select, change or delete existing questions, so that only I decide what gets pursued.
11. As a human, I want to delete or reword a question, so that I can clean up the list.
12. As a human, I want the loop to say how many Open Questions remain when the Project is Finished, so that I know there is something to select.

### Improvement Pass

13. As a human, I want a Closed Chapter reopened when I select some of its questions, so that I don't also have to edit the Chapter list.
14. As a human, I want only the selected questions pursued, so that a pass doesn't fan out.
15. As a human, I want a budget of 3 Sessions per question plus one to close, never above `CHAPTER_BUDGET`, so that a pass always ends.
16. As a human, I want to be told when I selected more than fits, with a Follow-up Project suggested, so that I can choose the right tool.
17. As a human, I want the questions that don't fit set back to unselected, so that they don't start another pass on their own.
18. As a human, I want answered questions marked as such, so that I see what a pass achieved.
19. As a human, I want questions a Session couldn't answer marked differently, so that I know they were tried.
20. As a human, I want an unanswered question retried only if I select it again, so that no Session is wasted on it.
21. As a human, I want questions found during a pass added unselected, so that I can consider them next time.
22. As a human, I want a warning when I select a question that needs a human, so that I'm not left waiting for an answer.
23. As a human, I want a question selected for an Open Chapter to wait until that Chapter closes, so that I can select at any time.
24. As a human, I want my selected questions worked on before new Proposed Chapters, so that what I asked for comes first.
25. As a human, I want the Chapter's answer and its Conclusions entry updated after a pass, so that the book reflects what was learned.
26. As a human, I want to be able to stop and restart the loop during a pass, so that long passes survive interruptions.
27. As a human, I want fully reopening a Chapter to keep working, so that I can still ask for a broader second look.

### Follow-up Project

28. As a human, I want to mark questions for a Follow-up Project in the same file, so that I sort everything in one read.
29. As a human, I want one command to create the Project and draft its Brief, so that I don't start from an empty template.
30. As a human, I want the draft to follow the Brief guide, so that its questions have a clear end.
31. As a human, I want the loop to refuse a draft I haven't approved, so that no Run starts from a Brief I haven't read.
32. As a human, I want the new Brief to state what is already known in at most 20 lines, so that it doesn't fill the context of every Session.
33. As a human, I want a warning when that part is too long, so that I can shorten it.
34. As a reader, I want the new Brief to link to the first Project, so that the details stay reachable.
35. As a human, I want no notes copied, so that the new Project's index holds only its own material.
36. As a human, I want questions moved to a Follow-up Project marked with its name, so that they aren't moved twice.
37. As a human, I want a failed draft to leave the first Project unchanged, so that I can try again.

### Older Projects

38. As a human with an older Project, I want its Open Questions gathered once I add the title field to its Brief, so that I can use passes there too.
39. As a human with an older Project, I want missing Conclusions entries written at the same time, so that the page is complete.
40. As a human, I want a Conclusions page I wrote left alone during this, so that my work is safe.
41. As a human who hasn't added the title field, I want nothing to change, so that updating the Tool is safe.

## Implementation Decisions

### The questions file

- `QUESTIONS.md` is a Project file, in the template with its format explained. An opted-in Project (one with a `Title:` field) without it gets it at Run start. Other Projects are unaffected by this whole feature.
- One line per question: `- [M] @slug (kind) Question? Matters: what the answer would change.` Other lines are ignored.
- Kinds: `(research)`, a Session can answer it from sources it can reach; `(manual)`, it needs a human, such as a lab test or a decision. `(human)` is not used, because it already means "added by a human" in the Chapter list.
- Markers:

| Marker | Meaning | Set by |
|---|---|---|
| `[?]` | not selected, the loop never acts on it | loop |
| `[>]` | selected for an Improvement Pass | human |
| `[~]` | being worked on in the current pass | loop |
| `[+]` | selected for a Follow-up Project | human |
| `[x]` | answered | loop |
| `[!]` | tried, not answered | loop |

- `[ ]` is not used here: in the backlog and the Chapter list it means the loop will act on the line, and an unselected question must never start work. A `[ ]` line written by hand is treated as `[?]`.

- Sessions may only add lines. After each Session the loop restores existing lines and sets every added line to `[?]`. An added line with a wrong format or another Chapter's slug is kept but ignored, with a Journal warning.
- After adding lines, the loop groups them by Chapter, in the order of the Chapter list.
- The `close chapter` Session adds its Chapter's Open Questions. Its prompt gets that Chapter's existing lines, so that it adds only new ones. The file is not part of any other prompt, to save context.
- That Session merges near-duplicates and leaves out questions whose answer would change nothing. The Chapter's opening page keeps the complete list.
- On success the loop journals `questions gathered: @slug`.

### Improvement Pass

- Starts when a Closed Chapter has at least one `[>]` `(research)` question and fewer than `MAX_CHAPTERS` Chapters are Open. In the pick order it comes just before opening a Proposed Chapter.
- The loop starts it without a Session: it reopens the Chapter, adds one research Task per question, and journals `improvement pass @slug: N questions, budget B`. That line restarts the Chapter's Session count and sets its budget, so a restarted loop continues the same pass.
- Budget: `min(3 × N + 1, CHAPTER_BUDGET)`: research, write and review for each question, then the close.
- Only as many questions as fit are taken, in file order, and always at least one. The loop changes them from `[>]` to `[~]`. The others go back to `[?]`, with a notice suggesting a Follow-up Project. With the default budget of 15, that is 4 questions.
- During a pass, any other research Task added for that Chapter is Dropped. Write and review Tasks follow the usual rules.
- A question's marker follows its research Task: Done gives `[x]`, Blocked or Failed gives `[!]`, Dropped gives `[?]`. The loop decides from the Task's state, and the research prompt says to reply `BLOCKED:` when the sources don't answer the question.
- When the Chapter closes, any of its questions still `[~]` goes back to `[?]`, even if its Task was deleted, for example by a backlog prune. So each selection by the human leads to at most one attempt, and passes can't chain.
- Questions selected during a pass stay `[>]` and wait for the next one.
- The pass ends with the usual close, which updates the opening page and the Conclusions entry and adds new questions. The cross-cutting findings then run again by their existing rule.
- A selected `(manual)` question is left as it is and never counts as work. The loop prints a warning at Run start.
- Setting a Chapter back to `[ ]` in the Chapter list still reopens it fully, with a normal budget. Known limit: questions answered that way keep their marker until the human changes it.
- When the Project is Finished, the loop prints how many questions are unselected.

### Follow-up Project

- `loop.sh followup DIR`, run from the first Project, needs `MODEL`. It refuses a non-empty directory, a Project without the title field, and a Project with no `[+]` `(research)` question. `(manual)` ones are skipped with a warning.
- It creates the Project like `init`, then runs one Session in it with the usual time and turn limits. The prompt contains the Brief guide, the first Project's Brief, its Conclusions (or its Chapters' opening pages if it has none) and the selected questions. The Session writes only the new Brief.
- The loop, not the Session, puts a `DRAFT:` line at the top of the Brief, saying to review it and delete that line. While the line is there, the startup check refuses to run.
- "What is already known" holds only facts the new questions depend on, in at most 20 lines, with a link to the first Project, or its name if it has no remote. The link has no credentials, as in the Introduction.
- The loop warns when that section exceeds 20 lines, both after drafting and at the start of any Run. It never blocks for that.
- On success, ` (moved to NAME)` is added to each question used, NAME being the new directory's name, and the first Project gets one `loop:` commit. Lines with that ending are not used again.
- If the Session fails, the first Project is unchanged. The new directory is kept for its logs, and the message says to delete it before trying again.

### Older Projects

- A Closed Chapter in an opted-in Project with no `questions gathered` Journal line gets one synthetic Task that adds its questions, and its Conclusions entry if the loop owns that page and the entry is missing. The Chapter's own files stay frozen.
- These Tasks come after all Chapter work and before the cross-cutting findings, which then run if entries were added.

### Documents and prompts

- The write prompt covers adding questions, the research prompt covers questions from a pass, and one new prompt covers drafting a Brief. It is not a Task type, so no backlog Task can select it.
- The README explains the file, both ways to go further and when to choose each: a pass for a few gaps in what a Chapter already asks, a Follow-up Project for new ground or for more questions than a pass can hold.
- The design document is updated.

## Testing Decisions

- **One seam, the existing one:** the test script runs the real loop end to end in throwaway git repos, with the fake agent. `followup` is tested through the same script, like `init`.
- **A good test** sets up Project files and Journal history, runs the loop with small limits, and checks only what a human could see: files, commits, output, prompts and exit status.
- **Fake agent:** gains keywords for adding questions, changing existing ones, adding extra research during a pass, and drafting a Brief.
- **Cover:**
  - questions added on close are always unselected; existing lines are restored after a Session changes them; badly formed lines are ignored with a warning; lines stay grouped by Chapter;
  - only the close prompt contains the Chapter's questions;
  - a pass runs only the selected questions, and extra research is Dropped;
  - each Task result gives the right marker;
  - a question whose Task was deleted goes back to `[?]` at the close and starts no new pass, while one selected during the pass does;
  - the budget, the number of questions taken, and the notice when some don't fit;
  - a pass survives a stop and restart with the same budget;
  - a pass comes before a Proposed Chapter and respects `MAX_CHAPTERS`;
  - a selected `(manual)` question gives a warning and no work, and the Project can still be Finished;
  - unselected questions never start work;
  - `followup` creates a draft that is refused until its line is deleted, marks the questions moved, and refuses each invalid case; a failed Session leaves the first Project unchanged;
  - the 20-line warning;
  - older Projects: gathered once per Closed Chapter, not repeated, files of Closed Chapters unchanged, an unmarked Conclusions page unchanged;
  - a Project without the title field behaves as before.
- **Prior art:** the existing blocks for Chapter lifecycle, budgets, protected files, `MAX_PROPOSED` and `init`.
- **On a real Project:** check that the reasons after `Matters:` help to choose, that the kinds are right, and that a drafted Brief needs only small edits.

## Out of Scope

- Starting a pass or a Follow-up Project automatically, or suggesting which questions to select (ADR 0002).
- Ranking or scoring questions.
- Giving the loop a human's own answer, such as a lab result, to work into a Chapter. A candidate for later.
- Following a Follow-up Project's results back into the first Project.
- Copying notes between Projects.
- Migrating Projects between Tool versions.

## Further Notes

- The SDN Project is a good first real test: ten Closed Chapters, a hand-requested Conclusions page to leave alone, and Open Questions of both kinds.
- The figure of 3 Sessions per question is a starting point. If real passes run out of budget, first check whether the questions belonged in a Follow-up Project.
