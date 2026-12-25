# Task type: review

Review ONE section of the book, named in the task.

1. Read the section and the notes in the task's refs.
2. Check that:
   - the section opens with its answer;
   - every fact is backed by the notes and linked, and no claim rests on a
     grade C source alone;
   - judgments keep the confidence word the notes give, never a stronger
     one, and are not stated as facts;
   - nothing falls outside the Scope in AGENTS.md;
   - the style matches AGENTS.md, the text reads clearly and the markdown
     is valid for mdbook.
3. Fix small problems directly in the file: wording, structure, missing
   links.
4. Each section gets exactly one review: never append a task for it. List
   problems you can't fix here (a missing or doubtful fact, a section that
   needs restructuring) under `## Open questions` in the chapter's
   book/src/<slug>/index.md.

If the task is to fix the book build, fix the error it names. It is usually
a SUMMARY.md entry pointing to a file that doesn't exist.
