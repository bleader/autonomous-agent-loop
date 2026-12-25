# Autonomous agent loop

Lets an agent running on a small local model research and write about a topic
on its own, one short session at a time. State lives in files, progress is
visible in git, and the result is an mdbook.

This repo is the tool. Each research topic is its own git repo, created with
`loop.sh init`, so projects hold only research content and every project
picks up fixes to the loop and its prompts.

Design: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`

## Requirements

On the machine that runs the loop:

- bash, coreutils, git with `user.name` and `user.email` set
- maki connected to a model (`maki models` lists them)
- mdbook, optional: checks that the book still builds after each session

## Install

Clone this repo once, for example to `~/agent-loop`. Running `git pull`
there updates the loop and the default prompts for every project.

## Start a project

```
~/agent-loop/loop.sh init ~/research/my-topic
cd ~/research/my-topic
$EDITOR AGENTS.md
```

In `AGENTS.md`, fill in `Title:`, `Topic:` and `Goal:`, each on one line. The
loop copies the title into `book/book.toml` at the start of every run, and
writes the book's Introduction from the topic, the goal and links to this
tool, your project and its `AGENTS.md`. Links come from each repo's `origin`
remote, without credentials. The page ends with a history of the runs: date,
tool version, sessions and chapters closed. Don't edit it, it is overwritten.
Then describe the scope, the questions to cover (each with what makes it
answered), the audience and the style; maki loads it into every session. Each
question to cover becomes a chapter. With a `Title:` line, the loop refuses to
start while one of the three fields is missing or still a placeholder.

`docs/writing-a-brief.md` explains each part, with examples and a checklist.
You can also give it to an agent, with a discussion of your topic, to get a
first draft. `examples/agent-loop.md` is a filled-in `AGENTS.md`.

The book also has a Conclusions page: each chapter adds a short version of its
answer when it closes, and once no work is left a last session adds what cuts
across chapters. To write that page yourself, stop the loop, then delete
the page's `<!-- agent-loop: conclusions -->` line: the loop will leave it
alone. During a session the loop can't tell your edit from the session's, and
puts the line back.

A project from before these fields existed still runs, with a warning, and
its book title, Introduction and Conclusions are left alone until you add them.

## Run

From the project directory, inside `tmux` for long runs:

```
MODEL=<provider/model> ~/agent-loop/loop.sh
```

- Follow: before each session the loop prints task and chapter counts and
  the next task, then how long it took and its summary, and
  `chapter closed: @slug` when a chapter is ready for you. More detail in
  `JOURNAL.md` and `git log --stat`.
- Commits: `git log --oneline` shows one short line per session, starting
  with the chapter's slug, or `plan:` or `loop:` outside chapters. `Failed:`
  and `Blocked:` mark sessions that didn't succeed. The commit body has the
  full task and the summary.
- Versions: each run starts by committing a `run started: agent-loop <version>` line
  to `JOURNAL.md`, and prints a notice if the tool changed since the last run.
- Review: closed chapters (`[x]` in `CHAPTERS.md`) are finished; the loop
  won't touch them again. Read them with `mdbook serve book`.
- Steer: write requests in `INBOX.md`, or edit `CHAPTERS.md`: reorder or
  delete proposed chapters, add one ending with `(human)`, or set a closed
  chapter back to `[ ]` to reopen it.
- Stop: `touch STOP`. The current session finishes first. The loop also
  stops on its own once every chapter is closed and none is proposed.

Projects share the model, so run several one after another rather than in
parallel:

```
for p in ~/research/*/; do (cd "$p" && MODEL=<provider/model> ~/agent-loop/loop.sh); done
```

| Variable | Default | Meaning |
|---|---|---|
| `MODEL` | required | maki `provider/model` spec |
| `AGENT_CMD` | `maki` | agent executable |
| `MAX_TURNS` | 30 | agent turns per session |
| `MAX_SESSIONS` | 50 | sessions per run |
| `SESSION_TIMEOUT` | 20m | time limit per session |
| `MAX_OPEN` | 40 | open tasks above which the backlog gets pruned |
| `MAX_CHAPTERS` | 2 | chapters worked on at a time |
| `CHAPTER_BUDGET` | 15 | sessions per chapter before it wraps up |
| `MAX_PROPOSED` | 10 | proposed chapters (not yours) above which the queue gets pruned |

## Project files

| Path | Owner | Role |
|---|---|---|
| `AGENTS.md` | you | title, topic, goal, questions, audience, style |
| `INBOX.md` | you | requests for the loop |
| `CHAPTERS.md` | loop, you can edit | chapters: `- [ ] slug: question`, proposed `[ ]`, open `[>]`, wrapping up `[~]`, closed `[x]` |
| `prompts/<type>.md` | you, optional | replaces the tool's prompt of that type, or adds a new task type |
| `BACKLOG.md` | loop | task queue: `- [ ] [type] @chapter description (refs: ...)` |
| `JOURNAL.md` | loop | one line per session, plus run starts, closed chapters and other loop events |
| `notes/` | loop | research notes, listed in `notes/INDEX.md` |
| `book/src/` | loop | the book, one folder per chapter; `introduction.md` is generated |
| `logs/` | loop | prompt and output of every session (not committed) |

## Tests

```
tests/test_loop.sh
```
