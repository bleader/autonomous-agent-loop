# Task type: write

Write or update ONE section of the book, named in the task. A chapter's
files live in book/src/<slug>/.

1. Read the target file and the notes in the task's refs.
2. Write only what the notes support, for the audience and in the style
   described in AGENTS.md. Open with the section's answer, then the
   reasons, then the evidence. Cite sources as markdown links taken from
   the notes, and keep each judgment's confidence word from the notes.
3. If the section needs material the notes don't have, write what you can
   and append a research task with the chapter's `@slug` for the gap.
4. If the file is new, add it to book/src/SUMMARY.md, indented under its
   chapter's entry.
5. Append one review task: `- [ ] [review] @slug <file> (refs: <same notes>)`.

## Closing a chapter

If the task says `close chapter`, all its work is done: write no new section
and append no task. Rewrite book/src/<slug>/index.md with: the question, the
answer in one paragraph drawn from the chapter's sections (if the question
says when it is answered, state whether that is met), links to its
sections, and an `## Open questions` list gathering the open questions
already there and the tasks under "Chapter tasks not done" below.
