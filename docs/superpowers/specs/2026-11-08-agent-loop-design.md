# Autonomous agent loop — design

Date: 2026-11-08, revised 2026-11-22 (Chapters converge, see
`docs/adr/0001-chapters-converge-projects-stay-open.md`).

Terms (Tool, Project, Brief, Task, Session, Run, Chapter states, Task states)
are defined in `GLOSSARY.md`.

## Goal

Starting from a Brief, let an agent running on a small local model research
a Topic autonomously through many short, independent Sessions. State lives
in files, the human follows progress through git and a journal, and the
output is an mdbook that gains reviewable Chapters as the Run goes on.

The Project stays open-ended: the agent may keep opening new research
directions. What converges is each Chapter: it answers one question, gets a
session budget, wraps up and closes. A Closed Chapter is what the human
reviews.

The Tool is reused for many Topics. The first one (dogfooding) is how to
build such a continuous agent loop with small sessions for small-context
models.

## Decisions

- **Runtime:** existing agent CLI, `maki` in print mode, connected to a local
  LLM. One loop iteration = one `maki -p` call that exits.
- **Human loop:** files + git. No blocking checkpoints, no digest sessions.
- **Architecture:** single loop over a backlog of typed Tasks. The task type
  selects a short, dedicated prompt.
- **Chapters converge, the Project doesn't.** One Chapter answers one
  question. At most `MAX_CHAPTERS` are open. Each has a session budget, then
  wraps up (no new research) and closes. New directions become Proposed
  Chapters in a capped queue. All transitions are loop rules, never model
  judgment.
- **Tool and Projects are separate repos.** This repo is the Tool, cloned
  once on the research machine. Each Project is its own git repo created
  with `loop.sh init`. Fixes to the loop or the default prompts reach every
  Project with a `git pull` of the Tool.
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
  AGENTS.md        # Brief skeleton the human fills in
  BACKLOG.md       # one seed plan task: Brief questions → Proposed Chapters
  CHAPTERS.md      # empty chapter list, with its format explained
  INBOX.md JOURNAL.md notes/INDEX.md
  book/book.toml book/src/SUMMARY.md book/src/introduction.md
  book/src/conclusions.md
  .gitignore       # logs/, STOP, book/book/
docs/
  writing-a-brief.md  # guide to the Brief, for people and agents
examples/
  agent-loop.md    # filled-in Brief for the first Topic
tests/
  test_loop.sh
  fake-agent.sh
```

Project repo (one per Topic):

```
AGENTS.md          # the Brief: title, Topic, goal, questions, audience, style
INBOX.md           # human → loop steering; emptied by plan sessions
CHAPTERS.md        # chapter list and states
BACKLOG.md         # typed task queue
JOURNAL.md         # append-only: sessions and loop events, written by loop.sh
notes/
  INDEX.md         # one line per note: "notes/x.md — one-line summary"
  *.md             # agent memory: one topic/source per file, ≤ ~150 lines
book/              # mdbook project; chapter files in book/src/<slug>/
prompts/           # optional: project overrides of the tool's prompts
logs/              # prompt and output of every session, git-ignored
```

Ownership in a project:

- Human: `AGENTS.md`, `INBOX.md` (plan sessions clear it), `prompts/`.
- Loop: `BACKLOG.md`, `CHAPTERS.md` (the human may edit it too, see
  Chapters), `JOURNAL.md`, `notes/`, `book/src/`.
- `loop.sh` restores `AGENTS.md`, `prompts/`, the files of Closed Chapters
  and, in opted-in Projects, the Introduction if a session modifies them.

### Brief fields

The Brief has three single-line fields before its first `## ` heading:
`Title:`, `Topic:` and `Goal:`. A `Title:` field opts the Project in to the
parts of the book the loop generates. Without it (a Project older than the
fields) the loop warns, runs, and leaves the book title, the Introduction and
the Conclusions alone.

### Introduction

In an opted-in Project with a `book/src/`, the loop writes
`book/src/introduction.md`: the topic, the goal, notes that link to the Tool,
the Project's repo and its Brief, then the run history. No session writes it,
and hand edits are overwritten. It is written at Run start and again before
each session's commit, so it is current however the Run stops, with no extra
commit.

The run history has one row per Run: date, Tool version, sessions run and
Chapters closed. It is computed from `JOURNAL.md` only: a row covers the lines
from one `run started` line to the next. Failed sessions count; `[warn]` lines
and tasks of an unknown type, which run no agent, don't. Runs with no session
are left out, as are sessions from before the first `run started` line.

Links come from each repo's `origin` remote, turned into a web address: SSH
forms become https, a trailing `.git`, user names, passwords, tokens and
query strings are removed. A remote that doesn't end up as a plain web
address, such as a local path, counts as none, and the name appears without a
link. The Brief link uses the current branch, in GitHub's form for github.com
and the Gitea/Forgejo form for every other host (wrong for GitLab). It is left
out on a detached HEAD or a branch name with unusual characters. An SSH host
alias (`git@work:me/book`) can't be told from a real host and gives a dead
link.

### Conclusions

`book/src/conclusions.md` condenses the answer of each Closed Chapter, in book
order, and adds no new research. The `close chapter` session writes or
replaces its own Chapter's entry, so no extra session is used. Its prompt has
a `## Conclusions page` part only when the loop owns the page.

The loop owns the page if it has the hidden line
`<!-- agent-loop: conclusions -->`. If a session drops that line the loop puts
it back with a journal warning, and if a session deletes the page it is
restored. The human must therefore remove the line while the loop is stopped. In an opted-in
Project, a page without the line is the human's: session edits to it are
restored and closing sessions aren't asked for an entry.

The cross-cutting findings, the page's `## Across chapters` part, come from one
session of their own, `[write] write the cross-cutting findings`. The loop runs
it when nothing else is left to pick, it owns the page, and a `chapter closed`
line comes after the last `conclusions updated` line in `JOURNAL.md`. So a
restarted Finished Project doesn't repeat it, and another Closed Chapter
brings it back. The session reads the Chapters' opening pages and does no
research. On success the loop journals `conclusions updated`. A failed session
is retried until the 5-failure exit; a blocked one is not tried again until
another Chapter closes or the next Run.

The template ships the page, right after the Introduction in `SUMMARY.md`. In
an opted-in Project without it, the loop creates both at Run start, unless
`SUMMARY.md` already has a top-level entry called Conclusions at another path.
The loop then prints a notice and leaves that page alone, but doesn't protect
it from sessions: only `book/src/conclusions.md` is.

### Prompt lookup

For each prompt (`common` and the task type), `loop.sh` uses the project's
`prompts/<name>.md` if it exists, otherwise the tool's. A project can adapt
one prompt, or add a new task type by adding `prompts/<newtype>.md`, without
forking the tool.

### Backlog format

One task per line:

```
- [ ] [type] @slug description (refs: notes/a.md, book/src/slug/x.md)
```

`@slug` names the Chapter the task belongs to. Plan tasks and loop-made
fixes (book build) carry none. `refs:` is optional.

States: `[ ]` open, `[x]` Done, `[!]` Blocked (the agent gave a reason),
`[F]` Failed (repeated crashes or a type with no prompt), `[-]` Dropped (its
Chapter is wrapping up or closed). Valid types are the prompt names
available (tool or project) other than `common`: by default `plan`,
`research`, `write`, `review`.

## Chapters

`CHAPTERS.md` holds one line per Chapter, in priority order:

```
- [ ] slug: the question, in one sentence
```

The slug uses lowercase letters, digits and dashes. Markers: `[ ]` Proposed,
`[>]` Open, `[~]` Wrapping up, `[x]` Closed. Other lines (a heading, the
format explanation) are ignored. A Chapter's files live in
`book/src/<slug>/`, its opening page is `book/src/<slug>/index.md`.

Lifecycle, every transition made by `loop.sh`:

1. **Proposed.** The seed plan task turns the Brief's questions into the
   first Proposed Chapters. Sessions propose more by appending lines. The
   human adds some through INBOX (the plan session appends ` (human)`) or by
   hand.
2. **Open.** When fewer than `MAX_CHAPTERS` are open, the loop runs
   `[plan] open chapter @slug: <question>` for the first Proposed Chapter.
   That session creates `index.md` (question at the top), adds the Chapter
   to `SUMMARY.md` and queues at most 3 research tasks. Unless it fails, the
   Chapter is `[>]`, whatever its reply: a Chapter whose opening found
   nothing still closes, with an empty answer.
3. **Wrapping up.** Before each pick, an Open Chapter that used
   `CHAPTER_BUDGET` sessions since its last opening becomes `[~]`. Its open
   research tasks, now and later, are marked Dropped. Write and review tasks
   still run.
4. **Closed.** An Open or Wrapping-up Chapter with no open task gets
   `[write] @slug close chapter: <question>`. The prompt lists the
   Chapter's Blocked, Failed and Dropped tasks; the session rewrites
   `index.md` with the question, a one-paragraph answer, its sections, and
   open questions. Unless it fails, the Chapter is `[x]`. Open tasks later
   tagged with it are Dropped, and its files are restored if a session
   edits them, except in a `fix book build` review.

Sessions spent on a Chapter are counted from `JOURNAL.md`: lines containing
`] @slug ` after the last line containing `open chapter @slug:`. Failed
sessions count.

The human steers by editing `CHAPTERS.md`: reorder or delete Proposed
Chapters, add one, or reopen a Closed Chapter by setting it back to `[ ]`
(it is opened again with a fresh budget, and the opening session reads its
open questions).

The Proposed queue is capped: more than `MAX_PROPOSED` Proposed Chapters
without `(human)` triggers a prune plan that merges duplicates and drops the
weakest. Human entries are neither counted nor dropped.

The Project is **Finished** when nothing is left to pick (see task
selection): no task outside a Chapter, no Open Chapter, nothing Proposed, no
cross-cutting findings due.
The loop stops; the human restarts it by adding to INBOX or `CHAPTERS.md`.

## Context budget

`loop.sh` assembles each prompt, so small models need not explore:

1. common prompt
2. prompt for the task type
3. `## Task` + the task line
4. `## Chapter tasks not done` + the Chapter's `[!]`, `[F]`, `[-]` tasks
   (close chapter tasks only), then `## Conclusions page` + its path if the
   loop owns that page
5. `## Chapters` + `CHAPTERS.md`
6. `## Notes index` + `notes/INDEX.md`
7. `## Recent journal` + last 20 lines of `JOURNAL.md`

`AGENTS.md` is not included: maki puts it in its system prompt by itself
(checked with `maki prompt`), so adding it again would waste context.

The session opens only the files in `refs:` and whatever it picks from the
notes index. Rules that keep every session small:

- One task per session.
- Notes past ~150 lines are split, and the index is updated.
- `write` tasks target one section, never a whole chapter.

## Session contract (`prompts/common.md`)

- Do exactly the given task, nothing else.
- Follow-up tasks are appended to the end of `BACKLOG.md` in the backlog
  format, only for the task's own Chapter, tagged with its `@slug`.
- A question beyond the task's Chapter is proposed as a Chapter at the end
  of `CHAPTERS.md`, never queued as a task.
- The last step writes `REPLY.txt` in the project root: a `TITLE: <text>`
  line for the commit subject, then a summary of 3 lines or fewer. Chat
  output is not used, because maki's text output runs all of a session's
  messages together on one line (seen in the first live run).
- If the task cannot be finished, the summary starts with `BLOCKED: <reason>`.
- Never change a marker in `BACKLOG.md` or `CHAPTERS.md`, edit a Closed
  Chapter, edit `JOURNAL.md`, run git, use maki's memory tool, ask
  questions, or touch human-owned files.

## Task types

| Type | Reads | Writes | Typical follow-ups |
|---|---|---|---|
| `plan` | `INBOX.md`, `BACKLOG.md`, `CHAPTERS.md`, `book/src/SUMMARY.md` | Turns inbox entries into Proposed Chapters or tasks and clears the inbox; prunes the backlog or the Proposed queue; opens a Chapter (index page, `SUMMARY.md` entry) | at most 3 research tasks when opening a Chapter |
| `research` | the question, refs notes, the web (maki's `websearch`/`webfetch`) and files | Creates or updates a note with its sources; updates `notes/INDEX.md` | research or write for the same Chapter; a Proposed Chapter for a new question |
| `write` | one target section, its refs notes | Writes or updates that section in `book/src/<slug>/`; or, for close chapter, rewrites the Chapter's `index.md` | one `review` of that section; nothing when closing |
| `review` | one section, its notes, style rules in the Brief | Fixes small problems in place; lists the rest under the Chapter's open questions; also fixes book build errors | none: each section gets one review |

Plan sessions are never queued by the human. `loop.sh` inserts them
(see task selection), except the template's seed task.

## `loop.sh`

Bash; depends only on the agent CLI, git and coreutils (and optionally
`mdbook`). It finds the tool directory from its own path (symlinks resolved)
and works on the current directory as the project.

### `loop.sh init DIR`

Refuses a non-empty `DIR`. Otherwise copies `template/` into `DIR`, runs
`git init` and commits it as `loop: init from agent-loop`.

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
| `MAX_CHAPTERS` | 2 | Open (and Wrapping-up) Chapters at a time |
| `CHAPTER_BUDGET` | 15 | sessions per Chapter before it wraps up |
| `MAX_PROPOSED` | 10 | Proposed Chapters (not counting `(human)`) that trigger pruning |

### Startup checks

Exit 1 with a message if `AGENTS.md`, `BACKLOG.md`, `CHAPTERS.md`,
`INBOX.md` or `JOURNAL.md` is missing (not a project directory), or if
`AGENTS.md` still contains the template's `<topic in one sentence>`
placeholder. With a `Title:` field, also exit 1, naming the fields, if any of
the three is missing, empty or a `<placeholder>`.

### Run start

After the startup checks, the loop commits pending changes as
`loop: human edits`, then journals `run started: agent-loop <version>`, copies
the Brief's title into `book/book.toml` (escaped for TOML, other settings
kept; no file is created if there is none), writes the Introduction,
creates the Conclusions page if it is missing, and commits that: one extra
commit per Run, belonging to no session.

The version is `git describe --tags --always --dirty` on the Tool: the tag,
or the commit hash without one, ending in `-dirty` when tracked files have
uncommitted changes. It is `unknown` when the Tool isn't a git repo. If it
differs from the last `run started` line, the loop prints a notice with both
versions and goes on.

### One iteration

1. Stop if a `STOP` file exists or `MAX_SESSIONS` is reached.
   Then commit any uncommitted changes as `loop: human edits`, so edits made
   between sessions are recorded and become the baseline that step 7
   restores to.
2. Update Chapters: Open Chapters over budget become Wrapping up (journal
   line); open research tasks of Wrapping-up Chapters and all open tasks of
   Closed Chapters are marked `[-]`.
3. Pick the task, first match wins:
   1. `INBOX.md` has non-whitespace content → `[plan] process inbox`.
   2. More than `MAX_OPEN` open tasks →
      `[plan] prune backlog to under MAX_OPEN open tasks`.
   3. More than `MAX_PROPOSED` Proposed Chapters without `(human)` →
      `[plan] prune proposed chapters to at most MAX_PROPOSED`.
   4. The first open task with no `@slug` of a Chapter in `CHAPTERS.md`
      (seed task, book build fixes, stray tasks).
   5. The first Open or Wrapping-up Chapter with no open task →
      `[write] @slug close chapter: <question>`.
   6. Fewer than `MAX_CHAPTERS` Open or Wrapping-up Chapters and a Proposed
      one → `[plan] open chapter @slug: <question>` for the first.
   7. The first open task of the first Open or Wrapping-up Chapter (file
      order is priority order).
   8. The cross-cutting findings are due (see Conclusions) →
      `[write] write the cross-cutting findings`.
   9. Nothing → the Project is Finished: journal `project finished`,
      commit, exit 0.
4. Read the type from the second `[...]` of the task line. If no prompt
   exists for it (project or tool), mark the task `[F]`, add a journal line,
   commit, continue.
5. Build the prompt (see Context budget) into `logs/<timestamp>-<n>.prompt`.
6. Remove any stale `REPLY.txt`, then run
   `timeout $SESSION_TIMEOUT $AGENT_CMD -p --yolo -m $MODEL --max-turns $MAX_TURNS < prompt`,
   with stdout to `logs/<timestamp>-<n>.out` and stderr to `.err`. The
   title is the text of the `TITLE:` line if `REPLY.txt` starts with one; the
   summary is the first 3 other non-empty lines. The file is then moved
   to `logs/<timestamp>-<n>.reply` (so it is never committed). Without
   `REPLY.txt`, the summary is `(no REPLY.txt)` followed by the last 200
   characters of stdout.
7. Restore protected files (`AGENTS.md`, `prompts/`, the Introduction
   and a human's Conclusions page in opted-in Projects, `book/src/<slug>/` of
   Closed Chapters unless the task is a book build fix) if the session
   changed, deleted or created any, saving the session's diff to
   `logs/<timestamp>-<n>.protected.diff` first.
8. Handle the result:
   - non-zero exit, or no `REPLY.txt` and no file changed → the session
     failed: leave the task open, count a failure;
   - summary has a line starting with `BLOCKED` → mark `[!]`;
   - otherwise → mark `[x]`;
   - if it didn't fail, an open chapter task makes its Chapter `[>]`, a close
     chapter task makes it `[x]`.
9. After `write` and `plan` sessions, if `book/book.toml` exists and `mdbook`
   is installed, run `mdbook build book`. On failure, append
   `- [ ] [review] fix book build: <first error line>` to the backlog.
10. Append `YYYY-MM-DD HH:MM <task> — <summary>` to `JOURNAL.md`, then
    `YYYY-MM-DD HH:MM chapter closed: @slug` if the session closed a Chapter, or
    `YYYY-MM-DD HH:MM conclusions updated` if it wrote the cross-cutting
    findings.
11. Write the Introduction again, then commit everything (see Commits). Every
    session makes exactly one commit.

Marking a task finds the first line that matches the task line exactly (fixed
string, awk) and swaps its state marker. Synthetic tasks aren't in the
backlog, so marking them does nothing.

### Commits

The subject is `<prefix>: <title>`, at most 72 characters, cut at a word
with `...` when longer (inside the word if the title has no space).

- Prefix: the slug if the task has one of a Chapter in `CHAPTERS.md`,
  opening and closing included; otherwise `plan` for plan tasks and `loop`
  for everything else (book build fixes, stray tasks, `human edits`,
  `run started`, `project finished`).
- Title: the session's `TITLE:` line, or without one the task description
  without marker, type, slug and refs. `Failed:` or `Blocked:` goes before
  it when the session failed or was blocked.
- Body: the full task line, then the summary.

Nothing reads commit messages: the loop's own records are in `JOURNAL.md`.

### Output and exit status

Progress on stdout, two lines per session (three when a Chapter closes), cut
to 120 characters (the full text is in `JOURNAL.md`):

```
[3/10] tasks: 12 done, 7 open, 1 blocked | chapters: 1 closed, 2 open, 5 proposed | next: [write] @x ...
[3/10] finished in 4m12s: <summary from REPLY.txt, or the failure>
[3/10] chapter closed: @x
```

Exit status: 0 when the loop stops on Finished, `STOP` or `MAX_SESSIONS`; 1
after 5 consecutive agent failures, when a startup check fails, or when
nothing is left to pick but the last session failed: that isn't Finished.

## Usage

```
git clone <tool repo> ~/agent-loop                # once per machine
~/agent-loop/loop.sh init ~/research/topic-a      # new project
cd ~/research/topic-a && $EDITOR AGENTS.md
MODEL=ollama/qwen3 ~/agent-loop/loop.sh           # run, inside tmux
tail -f JOURNAL.md                                # follow
git log --oneline                                 # review per-session changes
$EDITOR INBOX.md CHAPTERS.md                      # steer; picked up next iteration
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
| Agent crash or timeout, or an agent that exits 0 with no `REPLY.txt` and no file changed (maki on an API error) | Task stays open. 3 consecutive failures on the same task → mark `[F]`. 5 consecutive failures overall → exit 1 (model server likely down). |
| Session edits, deletes or creates files under `AGENTS.md`, `prompts/`, the generated Introduction or a Closed Chapter | Each changed file is restored from HEAD (or removed if new), the diff is saved in `logs/`, a warning goes to the journal, then the commit. |
| Session edits the tool repo through an absolute path | Not guarded: the tool lives outside the project. `git status` in the tool repo shows it. |
| Other damage | Limited to one commit; the human runs `git revert`. |
| Book doesn't build | `review` task appended (iteration step 9). |
| Research fans out without end | Chapter budget, then wrap-up drops research; new directions go to the capped Proposed queue. |
| Backlog grows out of control | Synthetic prune plan when open tasks > `MAX_OPEN` (safety net; budgets should keep it small). |
| write→review ping-pong | Each section gets one review, which queues nothing (prompt rule); the Chapter budget bounds the rest. |
| Session forgets the `@slug` | The task runs as a stray task before Chapter tasks and counts toward no budget (prompt rule only). |
| Model doesn't write `REPLY.txt` | If the session changed files, the task counts as done; the journal line starts with `(no REPLY.txt)` and shows the end of the chat output, so the human notices. `BLOCKED` is only read from `REPLY.txt`, never from chat output, which mentions it in passing. |
| Session runs too long | `--max-turns` and `SESSION_TIMEOUT` cap it. |

Deliberately left out: retry with backoff (the next iteration is the retry).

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
- a session without `REPLY.txt` is done, journaled with `(no REPLY.txt)`, if
  it changed files, else it failed; a last task that fails isn't Finished;
- unknown type → `[F]` without running the agent;
- non-empty inbox → plan session first;
- more than `MAX_OPEN` open tasks → prune plan;
- more than `MAX_PROPOSED` Proposed Chapters → prune plan; `(human)` entries
  don't count;
- a Chapter's full lifecycle: opened, its tasks run, closed, then Finished
  stops the loop with exit 0;
- at most `MAX_CHAPTERS` Open Chapters;
- tasks of the first Open Chapter run first; tasks outside any Chapter run
  before Chapter tasks;
- over budget: the Chapter wraps up, its research is Dropped, writing goes on;
- Closed Chapter: its tasks are Dropped, edits to its files are reverted;
- the close chapter prompt lists the Chapter's tasks not done;
- follow-up tasks appended by the agent survive marking;
- edits to `AGENTS.md` are reverted, with a journal warning and a saved diff;
- prompt files created by a session are removed, with a saved diff;
- uncommitted human edits are committed as `loop: human edits`, not reverted;
- project prompts override the tool's and can add task types;
- 3 consecutive failures on a task → `[F]`; 5 overall → exit 1;
- `STOP` file and `MAX_SESSIONS` stop the loop with exit 0;
- a broken mdbook build queues a review task (fake `mdbook` on `PATH`);
- `init` creates a project from the real template, refuses a non-empty
  directory, and the loop refuses the unedited template `AGENTS.md` but
  accepts it once filled in;
- progress lines show session number, task and Chapter counts, next task,
  duration and summary, and never exceed 120 characters;
- commit subjects: prefix, title from the reply or the task, `Failed:` and
  `Blocked:`, never over 72 characters; full task and summary in the body;
- the Brief's title reaches `book/book.toml`, special characters included;
  bad fields are refused by name; no `Title:` field gives a warning only;
- the Introduction follows the Brief, its links work for SSH and https
  remotes and never carry credentials, and session edits to it are restored,
  all only with a `Title:` field;
- the Conclusions page is created once, at the right place; only closing
  sessions are asked for an entry; its marker survives sessions; a page
  without the marker is restored; no title, no page;
- the cross-cutting findings run once before Finished, not again on restart,
  again after another close, and never without the loop's page; failed or
  blocked, they are tried again;
- the run history has the right counts, leaves out Runs with no session and
  is current in the last commit on Finished, `STOP`, `MAX_SESSIONS` and
  repeated failures;
- each Run is recorded with its Tool version, after pending human edits, and
  a notice is printed only when the version changed;
- closing a Chapter is journaled, a failed close isn't, and loop events don't
  count toward a budget;
- exactly one commit and one journal line per session, besides Run start and
  the `chapter closed` line.

**Prompts:** live smoke run on the research machine with its local model, on
a project created from `examples/agent-loop.md`. It counts as working after
~40 sessions if:

- at least one Chapter closed, with an `index.md` that answers its question;
- `mdbook build book` succeeds;
- notes cite sources;
- every appended task carries a `@slug`, and new questions went to
  `CHAPTERS.md`, not the backlog;
- `JOURNAL.md` is readable;
- no task was marked `[F]` because of a format problem.
