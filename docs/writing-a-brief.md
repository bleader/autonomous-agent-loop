# Writing a Brief

The Brief is the `AGENTS.md` of a project: what to research, for whom, and
when each question is answered. The loop runs for hours on it with nobody to
ask, so what the Brief leaves vague, a small model decides by itself.

This guide is for a person writing a Brief, and for an agent drafting one from
a discussion. Agents: read "If you are an agent drafting a Brief"
first.

The Brief is loaded into **every** session. Each line costs context each time,
so leave out what no session needs. As a rule of thumb, 60 to 100 lines is
enough.

## The parts, in order

| Part | Needed? |
|---|---|
| `Title:`, `Topic:`, `Goal:` | Required |
| Context paragraph, no heading | Recommended |
| `## Scope` | Required for a good result, not checked by the loop |
| `## What is already known` | Optional, at most 20 lines |
| `## Questions to cover` | Required for a good result, not checked by the loop |
| `## Audience and style` | Recommended, the template's text is a good default |
| `## Output` | Keep the template's text |

The file looks like this:

```
# Project goal

Title: Backups for a Home Server
Topic: how to back up a small home server so that it can be restored
Goal: Let the reader choose a backup method for a home server and restore from it.

Research and write a book on this topic.

<context paragraph>

## Scope
## What is already known
## Questions to cover
## Audience and style
## Output

An mdbook in book/. book/src/SUMMARY.md is the table of contents.
```

## `Title:`, `Topic:` and `Goal:`

Each is on **one line**, however long, starting exactly with `Title:`,
`Topic:` or `Goal:`, above the first `## ` heading. No bold, no indentation.

The loop refuses to start if one of the three is missing, empty or only a
`<placeholder>`. But if it finds no `Title:` line at all, `**Title:**`
included, it only prints a warning and runs without setting the book's title,
Introduction and Conclusions. Check for that warning at the first run.

They appear in the book: the title on every page, the topic and the goal in
the Introduction.

- **Title**: the name of the book, in a few words.
- **Topic**: what is studied, in one sentence.
- **Goal**: what the reader can do or decide after reading, in one or two
  sentences. It is not a description of the book.

| | Goal |
|---|---|
| Bad | Explore backups in depth. |
| Why | No reader, no end: any page about backups would fit. |
| Good | Let the reader choose a backup method for a home server and restore from it. |

## The context paragraph

One short paragraph below the fields, without a heading: how things are done today, what is
missing or unclear, who needs the answer. Name local files the sessions should
read, with their path, and say if they must not be edited.

## Scope

The scope stops the research from spreading. Four bullets:

- **Subject**: exactly what is studied.
- **Context**: where and when it applies: platform, versions, period, scale.
- **Out of scope**: neighbouring topics not to research. Name the tempting
  ones; this is the line that saves the most sessions.
- **Sources**: which kinds are accepted, date range, languages. Sessions can
  only use what they can reach: the web and local files, no paid access.

| | Scope |
|---|---|
| Bad | Subject: backups. Out of scope: anything not relevant. |
| Why | Every session must guess what is relevant, and each guesses differently. |
| Good | Subject: file-level backup of one Linux server. Context: under 4 TB, one administrator, tools maintained in 2024 or later. Out of scope: Windows, enterprise products, RAID, high availability. Sources: official docs, source code, the authors' own posts; English. |

## What is already known

Optional: delete the section if you have nothing to put there. Use it for
facts with their source and decisions already made, as a starting point for
the research:

    - The server runs Debian 12 with ZFS (checked on the machine).
    - Decided: backups go to a second machine at a friend's home, no cloud.

**At most 20 lines**, because every session loads them. Give the results, not
how you got them, and link to anything longer. Leave out opinions and
unchecked claims: nothing tells the sessions to doubt this section. The book
is written from the research notes, so a fact that must appear in it also
needs a question that leads to it.

## Questions to cover

This part decides the book. **Each question becomes one chapter**, in the order
you give, so put the most important first. End each question with
`Answered when` and what the chapter must show or decide. It guides the
research, and the closed chapter says whether it was met.

    - Which backup tools fit one administrator? Answered when the chapter
      compares at least three tools on restore, encryption and upkeep, and
      recommends one.

| | Question |
|---|---|
| Bad | What about security? |
| Why | Not a question that can be answered, and nothing says when to stop. |
| Bad | How do backup tools work? Answered when they are fully explained. |
| Why | "Fully" is never reached. |
| Good | How should backups be encrypted? Answered when the chapter says what is encrypted, where the key is kept, and what happens if it is lost. |

### Too broad for a chapter

A chapter has a budget of 15 sessions by default (`CHAPTER_BUDGET`). Each point
it must show takes about three: research, write, review. So a chapter can cover
**four or five points**. Past the budget it wraps up: no new research, only the
writing and review already queued, then it closes with what it has.

A question is too broad if:

- it joins two questions with "and" that could be answered separately;
- its `Answered when` lists more than four or five things to show;
- its answer would need a table of contents of its own.

Split it, or drop the less useful half. A question is too narrow if one
session could answer it: make it a point of another question instead.

As a rule of thumb, 4 to 10 questions make a good book. The sessions propose
more on their own, within the scope.

## Audience and style

Start with these two lines, then keep the template's writing rules (listed
below) unless you have a reason to change one:

```
- Readers: <who they are and what they already know>.
- Kind of book: <one of: explanation, reference, how-to, tutorial>.
```

What the readers already know decides what gets explained.

## Output

Keep the template's line, shown at the top of this guide.

## If you are an agent drafting a Brief

You are given this guide and a discussion. Write the complete `AGENTS.md`, in
the order above.

- Use only what the discussion says. **Never invent** a scope limit, a
  decision, a known fact, a version or an audience to fill a gap.
- If you can ask, ask first, a few questions at a time, about what changes the
  book most: the goal, what is out of scope, and what would make each question
  answered.
- If you can't ask, or the answer is still open, write your best proposal
  marked `<to confirm: ...>` where it belongs. If the title, the topic or the
  goal itself is unknown, make the whole value a placeholder, such as
  `Goal: <to confirm: choose a tool, or understand how they work?>`. The loop
  then refuses to start until the human settles it. It doesn't notice a mark
  inside a longer value, or anywhere else in the file.
- `Answered when` is often missing from a discussion. Propose one for each
  question and mark it to confirm if the discussion doesn't support it.
- Put something under "What is already known" only if the discussion states it
  as a fact or a decision. Things people believe or hope go into a question.
- Keep the template's text for `## Output`, and for the style rules the
  discussion doesn't mention:

```
- Each section opens with its answer in one or two sentences, then the
  reasons, then the evidence.
- Sentences under 25 words, one idea each, active voice.
- One term per concept: define it on first use, then don't vary it.
- Concrete examples over abstractions. No hype, no filler.
- Every factual claim links to its source. Judgments carry a confidence
  word (see the prompts' evidence rules).
```

- End by telling the human what is marked to confirm, and what you left out.

## Checklist

- [ ] `Title:`, `Topic:` and `Goal:` each start a line, on one line, above the
      first `## ` heading.
- [ ] The goal says what the reader can do or decide.
- [ ] The scope names at least two tempting topics that are out.
- [ ] The accepted sources can be reached by a session.
- [ ] "What is already known" is 20 lines or fewer, and all of it is true.
- [ ] Each question ends with `Answered when` and something you could check.
- [ ] No question needs more than four or five points.
- [ ] The most important questions come first.
- [ ] The readers and one kind of book are named.
- [ ] No `<placeholder>` or `<to confirm: ...>` is left: search for `<`.
- [ ] The first run prints no warning about `Title:`.
