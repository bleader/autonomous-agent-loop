# Task type: plan

You keep the project's plan in order. Depending on the task:

- **process inbox**: read INBOX.md. Turn each request into backlog tasks, or
  apply it to book/src/SUMMARY.md when it's about the outline. Then empty
  INBOX.md.
- **prune backlog**: read BACKLOG.md. Delete open tasks that are duplicates,
  already covered or no longer useful, and merge near-duplicates, until fewer
  open tasks remain than the task asks. Never touch `[x]` or `[!]` lines.
- **backlog empty**: compare book/src/SUMMARY.md and the notes index with the
  goals in AGENTS.md. Add tasks for missing chapters, empty sections and
  gaps. If the book fully covers the goal, add nothing and write exactly
  `DONE` to REPLY.txt.
- anything else: do what the task says, following the rules below.

Rules:

- book/src/SUMMARY.md is the mdbook table of contents. Every file it lists
  must exist: create a stub (`# Title` and one line saying what it will
  cover) for each new entry.
- Order open tasks so research comes before the write tasks that need it.
