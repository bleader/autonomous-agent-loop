# Autonomous agent loop — design

Date: 2026-11-08

## Goal

Starting from a main idea in `AGENTS.md`, let an agent running on a small local
model iterate autonomously on a research/writing topic through many short,
independent sessions. State lives in files, the human follows progress through
git and a journal, and the output is an mdbook ready for publication.

First topic (dogfooding): how to build such a continuous agent loop with small
sessions for small-context models.

## Decisions

- **Runtime:** existing agent CLI, `maki` in print mode, connected to a local
  LLM. One loop iteration = one `maki -p` call that exits.
- **Human loop:** files + git. No blocking checkpoints, no digest sessions.
- **Architecture:** single loop over a backlog of typed tasks. The task type
  selects a short, dedicated prompt.

## File layout

```
AGENTS.md          # human-owned: topic, goals, audience, style, constraints
INBOX.md           # human → loop steering; emptied by plan sessions
BACKLOG.md         # typed task queue
JOURNAL.md         # append-only, one entry per session, written by loop.sh
notes/
  INDEX.md         # one line per note: "notes/x.md — one-line summary"
  *.md             # agent memory: one topic/source per file, ≤ ~150 lines
book/              # mdbook project
  book.toml
  src/SUMMARY.md
  src/*.md
prompts/
  common.md        # rules shared by all sessions
  plan.md research.md write.md review.md
logs/              # full agent output per session, git-ignored
loop.sh
tests/
  test_loop.sh
  fake-agent.sh
```

Ownership:

- Human: `AGENTS.md`, `INBOX.md` (plan sessions clear it), `prompts/`.
- Loop: `BACKLOG.md`, `JOURNAL.md`, `notes/`, `book/src/`.
- `loop.sh` restores `AGENTS.md`, `prompts/` and `loop.sh` if a session
  modifies them.

### Backlog format

One task per line:

```
- [ ] [type] description (refs: notes/a.md, book/src/ch1.md)
```

States: `[ ]` open, `[x]` done, `[!]` blocked or failed. Valid types are the
file names in `prompts/` other than `common.md`: `plan`, `research`, `write`,
`review`. The `refs:` part is optional.

## Context budget

`loop.sh` assembles each prompt, so small models need not explore:

1. `prompts/common.md`
2. `prompts/<type>.md`
3. `## Task` + the task line
4. `## Notes index` + `notes/INDEX.md`
5. `## Recent journal` + last 20 lines of `JOURNAL.md`

`AGENTS.md` is not included: maki puts it in its system prompt by itself
(checked with `maki prompt`), so adding it again would waste context.

The session opens only the files in `refs:` and whatever it picks from the
notes index. Rules that keep every session small:

- One task per session.
- Notes past ~150 lines are split, and the index is updated.
- `write` tasks target one section, never a whole chapter.

## Session contract (`prompts/common.md`)

- Do exactly the given task, nothing else.
- Follow-up tasks may be appended to the end of `BACKLOG.md` in the backlog
  format.
- The final reply is a summary of 3 lines or fewer.
- If the task cannot be finished, the reply starts with `BLOCKED: <reason>`.
- A plan session that has nothing left to add replies `DONE`.
- Never mark tasks, edit `JOURNAL.md`, run git, or touch human-owned files.

## Task types

| Type | Reads | Writes | Typical follow-ups |
|---|---|---|---|
| `plan` | `INBOX.md`, `BACKLOG.md`, `book/src/SUMMARY.md` | Turns inbox entries into tasks and clears the inbox; reorders and prunes the backlog; keeps the book outline in `SUMMARY.md` current, with stub files | research/write tasks for empty sections |
| `research` | the question, refs notes, web/files if maki's tools allow it | Creates or updates a note with its sources; updates `notes/INDEX.md` | more research, or `write` once a section has enough material |
| `write` | one target section, its refs notes | Writes or updates that one section in `book/src/` | one `review` of that section |
| `review` | one section, its notes, style rules in `AGENTS.md` | Fixes small problems in place | `research` for factual gaps, `write` for structural rewrites, nothing if the section is fine |

Plan sessions are never queued by the human. `loop.sh` inserts them
(see task selection).

## `loop.sh`

Bash; depends only on the agent CLI, git and coreutils (and optionally
`mdbook`).

Settings (environment variables):

| Variable | Default | Meaning |
|---|---|---|
| `AGENT_CMD` | `maki` | agent executable (tests swap in a fake) |
| `MODEL` | none (required) | maki `provider/model` spec |
| `MAX_TURNS` | 30 | `--max-turns` per session |
| `MAX_SESSIONS` | 50 | sessions per run |
| `SESSION_TIMEOUT` | 20m | `timeout` per session |
| `MAX_OPEN` | 40 | open-task count that triggers pruning |

### One iteration

1. Stop if a `STOP` file exists or `MAX_SESSIONS` is reached.
   Then commit any uncommitted changes as `human edits`, so edits you made
   between sessions are recorded and become the baseline that step 6
   restores to.
2. Pick the task, first match wins:
   1. `INBOX.md` has non-whitespace content → synthetic `[plan] process inbox`.
   2. More than `MAX_OPEN` open tasks → synthetic
      `[plan] prune backlog to under MAX_OPEN tasks`.
   3. The first `- [ ] [type]` line of `BACKLOG.md`.
   4. No open task → synthetic
      `[plan] backlog empty: extend the plan or reply DONE`.
3. Read the type from the second `[...]` of the task line. If
   `prompts/<type>.md` doesn't exist, mark the task `[!]`, add a journal line,
   commit, continue.
4. Build the prompt (see Context budget) into `logs/<timestamp>-<n>.prompt`.
5. Run
   `timeout $SESSION_TIMEOUT $AGENT_CMD -p --yolo -m $MODEL --max-turns $MAX_TURNS < prompt`,
   with stdout to `logs/<timestamp>-<n>.out` and stderr to `.err`. The
   summary is the last 3 non-empty lines of stdout.
6. Restore protected files if they changed, saving the session's diff to
   `logs/<timestamp>-<n>.protected.diff` first (Failure handling).
7. Handle the result:
   - non-zero exit → leave the task open, count a failure;
   - summary starts with `DONE` → add a journal line, commit, exit;
   - summary starts with `BLOCKED` → mark `[!]`;
   - otherwise → mark `[x]`.
8. After `write` and `plan` sessions, if `mdbook` is installed, run
   `mdbook build book`. On failure, append
   `- [ ] [review] fix book build: <first error line>` to the backlog.
9. Append `YYYY-MM-DD HH:MM [type] <task> — <summary>` to `JOURNAL.md`.
10. `git add -A && git commit -m "<task line>"`. Every session makes exactly
    one commit.

Marking a task finds the first line that matches the task line exactly (fixed
string, awk) and swaps its state marker. Synthetic tasks aren't in the
backlog, so marking them does nothing.

Exit status: 0 when the loop stops on `DONE`, `STOP` or `MAX_SESSIONS`; 1
after 5 consecutive agent failures or when a required file is missing.

### Usage

```
MODEL=ollama/qwen3 ./loop.sh     # run
tail -f JOURNAL.md               # follow
git log --oneline                # review per-session changes
$EDITOR INBOX.md                 # steer; picked up next iteration
touch STOP                       # stop after current session
```

## Failure handling

| Failure | Handling |
|---|---|
| Agent crash or timeout | Task stays open. 3 consecutive failures on the same task → mark `[!]`. 5 consecutive failures overall → exit (model server likely down). |
| Session edits `AGENTS.md`, `prompts/` or `loop.sh` | `git checkout` those paths, add a warning to the journal, then commit. |
| Other damage | Limited to one commit; the human runs `git revert`. |
| Book doesn't build | `review` task appended (iteration step 8). |
| Backlog grows out of control | Synthetic prune plan when open tasks > `MAX_OPEN`. |
| Model ignores the summary format | Nothing breaks: only the `DONE`/`BLOCKED` prefixes are checked, anything else counts as success. |
| Session runs too long | `--max-turns` and `SESSION_TIMEOUT` cap it. |

Deliberately left out: retry with backoff (the next iteration is the retry)
and per-section review counters (to be added only if real runs show
write→review ping-pong that pruning doesn't absorb).

## Testing

**`loop.sh` logic:** `tests/test_loop.sh` runs `loop.sh` in a temporary git
repo with `AGENT_CMD=tests/fake-agent.sh`. The fake agent reads the prompt
from stdin and plays back canned output and file edits chosen by the task
text. Plain bash with `set -e` and asserts. It covers:

- tasks marked `[x]`, and `[!]` on `BLOCKED`;
- unknown type → `[!]`;
- non-empty inbox → plan session first;
- more than `MAX_OPEN` open tasks → prune plan;
- empty backlog → plan; `DONE` stops the loop;
- edits to protected files are reverted, with a journal warning and a
  saved diff;
- uncommitted human edits are committed as `human edits`, not reverted;
- 3 consecutive failures on a task → `[!]`; 5 overall → exit 1;
- `STOP` file and `MAX_SESSIONS` stop the loop with exit 0;
- a broken mdbook build queues a review task (fake `mdbook` on `PATH`);
- exactly one commit and one journal line per session.

**Prompts:** live smoke run with a local model on the dogfooding topic. It
counts as working after ~20 sessions if:

- `mdbook build book` succeeds;
- notes cite sources;
- `JOURNAL.md` is readable;
- no task was marked `[!]` because of a format problem.
