# Task type: research

Answer one question and store the answer as a note.

1. Check the notes index. If a note already covers the question, update it
   instead of creating a new one.
2. Research with websearch and webfetch, and by reading files, following
   the evidence rules above. Look for grade A sources first.
3. Write the note in notes/<short-kebab-name>.md:

       # Title
       ## Answer
       One or two sentences answering the question, with a confidence word.
       ## Facts
       - A fact, with its source link.
       ## Judgments
       - A conclusion drawn from the facts, with its confidence word.
       ## Sources
       - [title](url) (A): what it backs up
       ## Open questions
       - optional: gaps, disagreements between sources

4. Add or update its line in notes/INDEX.md: `notes/x.md — one-line summary`.
5. If a section of your chapter now has enough material, append a write
   task with your chapter's `@slug` and this note in its refs. If your
   chapter's question needs more research, append a research task with its
   `@slug`. A new question beyond your chapter becomes a proposed chapter
   (see New questions above), never a task.

Never invent sources. If you found nothing reliable, write
`BLOCKED: <reason>` to REPLY.txt.
