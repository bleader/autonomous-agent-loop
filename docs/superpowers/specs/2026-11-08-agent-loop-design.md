# Autonomous agent loop — design

Date: 2026-11-08

## Goal

Starting from a main idea in `AGENTS.md`, let an agent running on a small local
model iterate autonomously on a research/writing topic through many short,
independent sessions. State lives in files, the human follows progress through
git and a journal, and the output is an mdbook ready for publication.

The tool is reused for many research topics. The first one (dogfooding) is how
to build such a continuous agent loop with small sessions for small-context
models.

## Decisions

- **Runtime:** existing agent CLI, `maki` in print mode, connected to a local
  LLM. One loop iteration = one `maki -p` call that exits.
- **Human loop:** files + git. No blocking checkpoints, no digest sessions.
- **Architecture:** single loop over a backlog of typed tasks. The task type
  selects a short, dedicated prompt.
- **Tool and projects are separate repos.** This repo is the tool, cloned once
  on the research machine. Each research topic is its own git repo created
  with `loop.sh init`. Projects hold only research content; fixes to the loop
  or the default prompts reach every project with a `git pull` of the tool.
- **Where it runs:** a separate research machine with only maki, git, bash and
  optionally mdbook. Development and tests (with a fake agent) happen
  elsewhere; only the live smoke run needs that machine.

## Layout

Tool repo (this one):

```
loop.sh            # the loop, plus `loop.sh init DIR`
prompts/
  common.md        # rules shared by all sessions
  plan.md research.md write.md review.md
template/          # copied into each new project by `init`
  AGENTS.md        # skeleton the human fills in
  BACKLOG.md       # one seed plan task
  INBOX.md JOURNAL.md notes/INDEX.md
  book/book.toml book/src/SUMMARY.md book/src/introduction.md
  .gitignore       # logs/, STOP, book/book/
examples/
  agent-loop.md    # filled-in AGENTS.md for the first topic
tests/
  test_loop.sh
  fake-agent.sh
```

Project repo (one per topic):

```
AGENTS.md          # human-owned: topic, goals, audience, style, constraints
INBOX.md           # human → loop steering; emptied by plan sessions
BACKLOG.md         # typed task queue
JOURNAL.md         # append-only, one entry per session, written by loop.sh
notes/
  INDEX.md         # one line per note: "notes/x.md — one-line summary"
  *.md             # agent memory: one topic/source per file, ≤ ~150 lines
book/              # mdbook project
prompts/           # optional: project overrides of the tool's prompts
logs/              # prompt and output of every session, git-ignored
```

Ownership in a project:

- Human: `AGENTS.md`, `INBOX.md` (plan sessions clear it), `prompts/`.
- Loop: `BACKLOG.md`, `JOURNAL.md`, `notes/`, `book/src/`.
- `loop.sh` restores `AGENTS.md` and `prompts/` if a session modifies them.

### Prompt lookup

For each prompt (`common` and the task type), `loop.sh` uses the project's
`prompts/<name>.md` if it exists, otherwise the tool's. A project can adapt
one prompt, or add a new task type by adding `prompts/<newtype>.md`, without
forking the tool.

### Backlog format

One task per line:

```
- [ ] [type] description (refs: notes/a.md, book/src/ch1.md)
```

States: `[ ]` open, `[x]` done, `[!]` blocked or failed. Valid types are the
prompt names available (tool or project) other than `common`: by default
`plan`, `research`, `write`, `review`. The `refs:` part is optional.

## Context budget

`loop.sh` assembles each prompt, so small models need not explore:

1. common prompt
2. prompt for the task type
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
- The last step writes `REPLY.txt` in the project root: a summary of 3 lines
  or fewer. Chat output is not used, because maki's text output runs all of
  a session's messages together on one line (seen in the first live run).
- If the task cannot be finished, `REPLY.txt` starts with `BLOCKED: <reason>`.
- A plan session that has nothing left to add writes `DONE` to `REPLY.txt`.
- Never mark tasks, edit `JOURNAL.md`, run git, use maki's memory tool, ask
  questions, or touch human-owned files.

## Task types

| Type | Reads | Writes | Typical follow-ups |
|---|---|---|---|
| `plan` | `INBOX.md`, `BACKLOG.md`, `book/src/SUMMARY.md` | Turns inbox entries into tasks and clears the inbox; reorders and prunes the backlog; keeps the book outline in `SUMMARY.md` current, with stub files | research/write tasks for empty sections |
| `research` | the question, refs notes, the web (maki's `websearch`/`webfetch`) and files | Creates or updates a note with its sources; updates `notes/INDEX.md` | more research, or `write` once a section has enough material |
| `write` | one target section, its refs notes | Writes or updates that one section in `book/src/` | one `review` of that section |
| `review` | one section, its notes, style rules in `AGENTS.md` | Fixes small problems in place; also fixes book build errors | `research` for factual gaps, `write` for structural rewrites, nothing if the section is fine |

Plan sessions are never queued by the human. `loop.sh` inserts them
(see task selection).

## `loop.sh`

Bash; depends only on the agent CLI, git and coreutils (and optionally
`mdbook`). It finds the tool directory from its own path (symlinks resolved)
and works on the current directory as the project.

### `loop.sh init DIR`

Refuses a non-empty `DIR`. Otherwise copies `template/` into `DIR`, runs
`git init` and commits it as `init from agent-loop`.

### Run settings

Environment variables:

| Variable | Default | Meaning |
|---|---|---|
| `AGENT_CMD` | `maki` | agent executable (tests swap in a fake) |
| `MODEL` | none (required) | maki `provider/model` spec |
| `MAX_TURNS` | 30 | `--max-turns` per session |
| `MAX_SESSIONS` | 50 | sessions per run |
| `SESSION_TIMEOUT` | 20m | `timeout` per session |
| `MAX_OPEN` | 40 | open-task count that triggers pruning |

### Startup checks

Exit 1 with a message if `AGENTS.md`, `BACKLOG.md`, `INBOX.md` or
`JOURNAL.md` is missing (not a project directory), or if `AGENTS.md` still
contains the template's `<topic in one sentence>` placeholder.

### One iteration

1. Stop if a `STOP` file exists or `MAX_SESSIONS` is reached.
   Then commit any uncommitted changes as `human edits`, so edits made
   between sessions are recorded and become the baseline that step 6
   restores to.
2. Pick the task, first match wins:
   1. `INBOX.md` has non-whitespace content → synthetic `[plan] process inbox`.
   2. More than `MAX_OPEN` open tasks → synthetic
      `[plan] prune backlog to under MAX_OPEN open tasks`.
   3. The first `- [ ] [type]` line of `BACKLOG.md`.
   4. No open task → synthetic
      `[plan] backlog empty: extend the plan or write DONE to REPLY.txt`.
3. Read the type from the second `[...]` of the task line. If no prompt
   exists for it (project or tool), mark the task `[!]`, add a journal line,
   commit, continue.
4. Build the prompt (see Context budget) into `logs/<timestamp>-<n>.prompt`.
5. Remove any stale `REPLY.txt`, then run
   `timeout $SESSION_TIMEOUT $AGENT_CMD -p --yolo -m $MODEL --max-turns $MAX_TURNS < prompt`,
   with stdout to `logs/<timestamp>-<n>.out` and stderr to `.err`. The
   summary is the first 3 non-empty lines of `REPLY.txt`, which is then moved
   to `logs/<timestamp>-<n>.reply` (so it is never committed). Without
   `REPLY.txt`, the summary is `(no REPLY.txt)` followed by the last 200
   characters of stdout.
6. Restore protected files (`AGENTS.md`, `prompts/`) if the session changed,
   deleted or created any, saving the session's diff to
   `logs/<timestamp>-<n>.protected.diff` first.
7. Handle the result:
   - non-zero exit → leave the task open, count a failure;
   - summary has a line starting with `DONE` → add a journal line, commit,
     exit;
   - summary has a line starting with `BLOCKED` → mark `[!]`;
   - otherwise → mark `[x]`.
8. After `write` and `plan` sessions, if `book/book.toml` exists and `mdbook`
   is installed, run `mdbook build book`. On failure, append
   `- [ ] [review] fix book build: <first error line>` to the backlog.
9. Append `YYYY-MM-DD HH:MM [type] <task> — <summary>` to `JOURNAL.md`.
10. `git add -A && git commit -m "<task>"`. Every session makes exactly one
    commit.

Marking a task finds the first line that matches the task line exactly (fixed
string, awk) and swaps its state marker. Synthetic tasks aren't in the
backlog, so marking them does nothing.

Progress on stdout, two lines per session, cut to 120 characters (the full
text is in `JOURNAL.md`):

```
[3/10] tasks: 12 done, 7 open, 1 blocked | next: [write] write book/src/...
[3/10] finished in 4m12s: <summary from REPLY.txt, or the failure>
```

Exit status: 0 when the loop stops on `DONE`, `STOP` or `MAX_SESSIONS`; 1
after 5 consecutive agent failures or when a startup check fails.

## Usage

```
git clone <tool repo> ~/agent-loop                # once per machine
~/agent-loop/loop.sh init ~/research/topic-a      # new project
cd ~/research/topic-a && $EDITOR AGENTS.md book/book.toml
MODEL=ollama/qwen3 ~/agent-loop/loop.sh           # run, inside tmux
tail -f JOURNAL.md                                # follow
git log --oneline                                 # review per-session changes
$EDITOR INBOX.md                                  # steer; picked up next iteration
touch STOP                                        # stop after current session
```

Projects share the local model, so several projects run one after another
(a shell `for` loop over project directories), not in parallel.

Deliberately left out: pushing to a remote after each commit. Following over
SSH is enough for now, and inbox steering through git would bring merge
conflicts.

## Failure handling

| Failure | Handling |
|---|---|
| Agent crash or timeout | Task stays open. 3 consecutive failures on the same task → mark `[!]`. 5 consecutive failures overall → exit 1 (model server likely down). |
| Session edits, deletes or creates files under `AGENTS.md` or `prompts/` | Each changed file is restored from HEAD (or removed if new), the diff is saved in `logs/`, a warning goes to the journal, then the commit. |
| Session edits the tool repo through an absolute path | Not guarded: the tool lives outside the project. `git status` in the tool repo shows it. |
| Other damage | Limited to one commit; the human runs `git revert`. |
| Book doesn't build | `review` task appended (iteration step 8). |
| Backlog grows out of control | Synthetic prune plan when open tasks > `MAX_OPEN`. |
| Model doesn't write `REPLY.txt` | The task counts as done; the journal line starts with `(no REPLY.txt)` and shows the end of the chat output, so the human notices. `DONE`/`BLOCKED` are only read from `REPLY.txt`, never from chat output, which mentions them in passing. |
| Session runs too long | `--max-turns` and `SESSION_TIMEOUT` cap it. |

Deliberately left out: retry with backoff (the next iteration is the retry)
and per-section review counters (to be added only if real runs show
write→review ping-pong that pruning doesn't absorb).

## Testing

**`loop.sh` logic:** `tests/test_loop.sh` builds a throwaway tool directory
(a copy of `loop.sh` with one-line prompts) and runs it in throwaway project
repos with `AGENT_CMD=tests/fake-agent.sh`. The fake agent reads the prompt
from stdin and plays back canned output and file edits chosen by the task
text. Plain bash, one `check` helper, no framework. It covers:

- tasks marked `[x]`, and `[!]` on `BLOCKED`;
- the summary comes from `REPLY.txt`, never from chat output (the fake agent
  mimics maki: messages run together and mention `BLOCKED` in passing);
  `REPLY.txt` is moved to `logs/` and never committed;
- a session without `REPLY.txt` is done, journaled with `(no REPLY.txt)`;
- unknown type → `[!]` without running the agent;
- non-empty inbox → plan session first;
- more than `MAX_OPEN` open tasks → prune plan;
- empty backlog → plan; `DONE` stops the loop;
- follow-up tasks appended by the agent survive marking;
- edits to `AGENTS.md` are reverted, with a journal warning and a saved diff;
- prompt files created by a session are removed, with a saved diff;
- uncommitted human edits are committed as `human edits`, not reverted;
- project prompts override the tool's and can add task types;
- 3 consecutive failures on a task → `[!]`; 5 overall → exit 1;
- `STOP` file and `MAX_SESSIONS` stop the loop with exit 0;
- a broken mdbook build queues a review task (fake `mdbook` on `PATH`);
- `init` creates a project from the real template, refuses a non-empty
  directory, and the loop refuses the unedited template `AGENTS.md` but
  accepts it once filled in;
- progress lines show session number, task counts, next task, duration and
  summary, and never exceed 120 characters;
- exactly one commit and one journal line per session.

**Prompts:** live smoke run on the research machine with its local model, on
a project created from `examples/agent-loop.md`. It counts as working after
~20 sessions if:

- `mdbook build book` succeeds;
- notes cite sources;
- `JOURNAL.md` is readable;
- no task was marked `[!]` because of a format problem.
