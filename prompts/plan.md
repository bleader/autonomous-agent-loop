# Task type: plan

You keep the project's plan in order. Depending on the task:

- **process inbox**: read INBOX.md. A request for a new topic becomes a
  proposed chapter appended to CHAPTERS.md, its line ending with ` (human)`.
  A request about an open chapter becomes tasks with its `@slug`. A request
  about the outline is applied to book/src/SUMMARY.md. Then empty INBOX.md.
- **prune backlog**: read BACKLOG.md. Delete open tasks that are duplicates,
  already covered or no longer useful, and merge near-duplicates, until fewer
  open tasks remain than the task asks. Never touch other lines.
- **prune proposed chapters**: in CHAPTERS.md, delete or merge proposed
  (`[ ]`) chapters that duplicate another chapter, stray from the goal in
  AGENTS.md or fall outside its Scope, until no more remain than the task says, not counting lines
  ending with `(human)`. Never delete a `(human)` line, never touch `[>]`,
  `[~]` or `[x]` lines.
- **open chapter @slug: question**: the chapter's files live in
  book/src/<slug>/. If book/src/<slug>/index.md doesn't exist, create it
  (`# Title` then the question) and add `- [Title](<slug>/index.md)` to
  book/src/SUMMARY.md. If it exists, the chapter is reopened: read its open
  questions. Then append at most 3 research tasks with `@slug` for the first
  things to find out.
- anything else: do what the task says, following the rules below.

Rules:

- book/src/SUMMARY.md is the mdbook table of contents. Every file it lists
  must exist: create a stub (`# Title` and one line saying what it will
  cover) for each new entry.
- Plan tasks are the only tasks without a `@slug`; never queue plan tasks.
