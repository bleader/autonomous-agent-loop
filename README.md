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
$EDITOR AGENTS.md book/book.toml
```

In `AGENTS.md`, describe the topic, the questions to cover, the audience
and the style; maki loads it into every session. The loop refuses to start
while the template text is still there. Set the book title in
`book/book.toml`. `examples/agent-loop.md` is a filled-in `AGENTS.md`.

## Run

From the project directory, inside `tmux` for long runs:

```
MODEL=<provider/model> ~/agent-loop/loop.sh
```

- Follow: the loop prints the task counts and the next task before each
  session, then how long it took and its summary. More detail in
  `JOURNAL.md` and `git log --stat`.
- Steer: write requests in `INBOX.md`. The next session turns them into
  tasks.
- Stop: `touch STOP`. The current session finishes first.
- Read: `mdbook serve book`.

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

## Project files

| Path | Owner | Role |
|---|---|---|
| `AGENTS.md` | you | goal, questions, audience, style |
| `INBOX.md` | you | requests for the loop |
| `prompts/<type>.md` | you, optional | replaces the tool's prompt of that type, or adds a new task type |
| `BACKLOG.md` | loop | task queue: `- [ ] [type] description (refs: ...)` |
| `JOURNAL.md` | loop | one line per session |
| `notes/` | loop | research notes, listed in `notes/INDEX.md` |
| `book/src/` | loop | the book |
| `logs/` | loop | prompt and output of every session (not committed) |

## Tests

```
tests/test_loop.sh
```
