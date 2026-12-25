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

Only if a `## Conclusions page` part appears below, also write the chapter's
entry in the file it names. If a `(<slug>/index.md)` link is already there,
replace that entry; else add yours, in the order of book/src/SUMMARY.md:

    ## <Chapter title>

    [Read the chapter](<slug>/index.md)

    <The chapter's answer in 2 to 5 sentences.>

Take the answer from index.md: no new research, and keep each judgment's
confidence word. Don't put the link in the heading. Leave the rest of the
page as it is, the `<!-- agent-loop: conclusions -->` line included.

## Cross-cutting findings

If the task says `write the cross-cutting findings`, every chapter is closed.
Read the book/src/<slug>/index.md of each closed chapter (`[x]` in
CHAPTERS.md), then write or replace one part of book/src/conclusions.md,
`## Across chapters`, placed before the first chapter's entry:

- at most 7 findings, one bullet of 1 to 3 sentences each;
- each needs at least two chapters: a pattern, a tension, or a consequence
  none of them states alone. Link those chapters;
- keep the weakest confidence word among the answers a finding rests on.

If nothing cuts across the chapters, say so there in one sentence. No
research, no new task or chapter, and change no other part and no other file.
