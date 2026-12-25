# Agent loop

A tool that lets an agent on a small local model research a topic and write a
book about it on its own, one short session at a time.

## Language

### Repos

**Tool**:
This repo: the loop, its default prompts and the project template.
_Avoid_: agent-loop repo, framework

**Project**:
A git repo created from the Tool's template, where the loop runs. One Project researches exactly one Topic.
_Avoid_: topic (for the repo), workspace

**Topic**:
The subject a Project researches and writes about, stated in its Brief.
_Avoid_: project, subject

**Brief**:
The human-owned statement of a Project's Topic, book title, goal, questions to cover, audience and style. Its file is the Project's `AGENTS.md`.
_Avoid_: AGENTS.md (when the content is meant), goal file, prompt

### Work

**Session**:
One agent invocation, working on one Task with a fresh context.
_Avoid_: turn, iteration

**Run**:
One invocation of the loop in a Project: Sessions one after another until it stops.
_Avoid_: session (for the whole loop)

**Task**:
One small unit of work for one Session, with a type (plan, research, write, review). Every Task but a plan, a book build fix or the cross-cutting findings belongs to exactly one Chapter.
_Avoid_: job, ticket

**Done**:
The state of a Task the loop considers complete.
_Avoid_: finished (for a Task)

**Blocked**:
The state of a Task the agent ran but could not complete, giving a reason; a human may unblock it.
_Avoid_: failed (for this case)

**Failed**:
The state of a Task the loop could not run: repeated crashes or a type with no prompt. In a commit subject, `Failed:` describes that one Session; its Task may still be open for a retry.
_Avoid_: blocked (for this case), error

**Dropped**:
The state of a Task the loop stopped pursuing: a research Task because its Chapter is wrapping up, or any Task of a Closed Chapter; it becomes an open question of that Chapter.
_Avoid_: cancelled, deleted

**Finished**:
The state of a Project with every Chapter closed and none proposed, so the loop stops on its own. Projects are open-ended and may never reach it.
_Avoid_: done (for a Project), complete

### Book

**Section**:
One file in the book, the unit a write or review Task works on.
_Avoid_: page, chapter (for a single file)

**Chapter**:
A top-level entry of the book's table of contents that answers exactly one question, and may group Sections. The unit of work that converges: it is opened, worked on, then closed.
_Avoid_: part, axis, section (for a group)

**Proposed Chapter**:
A question queued to become a Chapter once a slot is free. The Brief's questions are a Project's first Proposed Chapters; the agent may propose more.
_Avoid_: axis, direction, question (alone)

**Open Chapter**:
A Chapter the loop is currently working on. Only a few may be open at a time.

**Wrapping-up Chapter**:
An Open Chapter past its session budget: no new research, only writing and review of what it has.

**Closed Chapter**:
A Chapter the loop has completed, ready for the human to review. Only the human can reopen it.
_Avoid_: done chapter, finished chapter

**Introduction**:
The book's opening page: the Topic, its goal, where the book comes from and the history of its Runs. Drawn from the Brief and the Journal, never researched.
_Avoid_: preface, about page

**Conclusions**:
The book's page condensing the answer of each Closed Chapter, plus the findings that cut across Chapters. It adds no new research.
_Avoid_: summary, abstract

### Follow-up

**Open Question**:
Something a Chapter leaves unanswered when it closes: either researchable by a Session, or needing a human (a lab test, a decision).
_Avoid_: gap, todo

**Improvement Pass**:
Further work, in the same Project, on Open Questions the human selected. Only the human starts one.
_Avoid_: second pass, refinement

**Follow-up Project**:
A new Project whose Brief grows out of another Project's Open Questions, for what lies beyond the original Brief.
_Avoid_: subsequent research, child project
