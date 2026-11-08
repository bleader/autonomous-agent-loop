# Autonomous Agent Loop Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A bash loop that runs one short `maki` session per typed backlog task, keeps all state in files and git, and grows an mdbook about its own design.

**Architecture:** `loop.sh` picks a task (inbox → prune → backlog → empty-backlog plan), builds a small prompt from `prompts/common.md` + `prompts/<type>.md` + task + notes index + journal tail, runs `maki -p`, then does all the bookkeeping itself: marks the task, restores protected files, checks the book build, appends to the journal, and commits. The model only does the work and edits files.

**Tech Stack:** bash, git, coreutils, awk, maki (agent CLI, connected to a local LLM), mdbook.

**Spec:** `docs/superpowers/specs/2026-11-08-agent-loop-design.md`

**Notes for the implementer:**
- Every file's content below has already been run in a scratch repo: the test suite passes against this `loop.sh`, and breaking `mark` or `restore_protected` on purpose makes it fail.
- maki already puts `AGENTS.md` in its system prompt, so `loop.sh` deliberately leaves it out of the prompt it builds. Don't "fix" that.
- Work on a branch (the spec lives on `design/agent-loop`), never on `master`.

## File structure

| File | Responsibility |
|---|---|
| `loop.sh` | the loop: task selection, prompt assembly, agent call, bookkeeping |
| `tests/fake-agent.sh` | stands in for maki in tests; behaviour chosen by keywords in the task |
| `tests/test_loop.sh` | runs `loop.sh` against the fake agent in throwaway git repos |
| `prompts/common.md` | rules shared by every session |
| `prompts/{plan,research,write,review}.md` | instructions per task type |
| `AGENTS.md`, `BACKLOG.md`, `INBOX.md`, `JOURNAL.md`, `notes/INDEX.md`, `book/` | seed workspace for the first topic (the loop's own design) |
| `.gitignore` | `logs/`, `STOP`, `book/book/` |
| `README.md` | usage |

---

### Task 1: Test harness and fake agent

**Files:**
- Create: `tests/fake-agent.sh`
- Create: `tests/test_loop.sh`

- [ ] **Step 1: Write the fake agent**

```bash
cat > tests/fake-agent.sh <<'EOF'
#!/usr/bin/env bash
# Fake agent for tests: behaviour is chosen by keywords in the task line.
echo "$*" >> logs/fake-args.log
task=$(sed -n '/^## Task$/{n;p;q}')
case $task in
  *"process inbox"*) : > INBOX.md; echo "inbox processed" ;;
  *"prune backlog"*) sed -i '/^- \[ \]/d' BACKLOG.md; echo "pruned" ;;
  *"backlog empty"*) echo "nothing left"; echo "DONE" ;;
  *"block me"*) echo "BLOCKED: no sources" ;;
  *crash*) echo "boom" >&2; exit 1 ;;
  *"touch protected"*) echo hacked >> AGENTS.md; echo "edited" ;;
  *"add followup"*) echo "- [ ] [write] followup task" >> BACKLOG.md; echo "added" ;;
  *) printf 'line one\n\nline two\nline three\nline four\n' ;;
esac
EOF
```

- [ ] **Step 2: Write the test suite**

```bash
cat > tests/test_loop.sh <<'EOF'
#!/usr/bin/env bash
# Tests loop.sh against tests/fake-agent.sh in throwaway git repos.
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
failed=0

# setup [TASK...]: cd into a fresh repo whose backlog holds the given lines
setup() {
  cd "$(mktemp -d)" || exit 1
  git init -q && git config user.email t@t && git config user.name t
  cp "$root/loop.sh" .
  mkdir prompts notes logs
  for p in common plan research write review; do echo "$p rules" > "prompts/$p.md"; done
  echo goal > AGENTS.md
  : > INBOX.md; : > JOURNAL.md; : > notes/INDEX.md; : > BACKLOG.md
  for t in "$@"; do echo "$t" >> BACKLOG.md; done
  printf 'logs/\nSTOP\n' > .gitignore
  git add -A && git commit -qm init
}

run() { AGENT_CMD="$root/tests/fake-agent.sh" MODEL=test/model ./loop.sh > logs/loop.out 2>&1; status=$?; }

commits() { git rev-list --count HEAD; }

check() {
  if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; failed=$((failed + 1)); fi
}

echo "# marks tasks done, one journal line and commit per session"
setup "- [ ] [research] first" "- [ ] [write] second"
MAX_SESSIONS=2 run
check "first done" "grep -qxF -- '- [x] [research] first' BACKLOG.md"
check "second done" "grep -qxF -- '- [x] [write] second' BACKLOG.md"
check "2 journal lines" '[[ $(wc -l < JOURNAL.md) == 2 ]]'
check "2 session commits" '[[ $(commits) == 3 ]]'
check "exit 0" '[[ $status == 0 ]]'
check "summary is last 3 non-empty lines" "grep -q 'line two line three line four$' JOURNAL.md && ! grep -q 'line one' JOURNAL.md"
check "agent args" "grep -qF -- '-p --yolo -m test/model --max-turns 30' logs/fake-args.log"
check "prompt has rules and task" "grep -qx 'research rules' logs/*-1.prompt && grep -qxF -- '- [ ] [research] first' logs/*-1.prompt"

echo "# BLOCKED reply marks the task blocked"
setup "- [ ] [write] block me"
MAX_SESSIONS=1 run
check "blocked" "grep -qxF -- '- [!] [write] block me' BACKLOG.md"

echo "# unknown type is blocked without running the agent"
setup "- [ ] [dance] wiggle"
MAX_SESSIONS=1 run
check "blocked" "grep -qxF -- '- [!] [dance] wiggle' BACKLOG.md"
check "journaled" "grep -q 'unknown task type' JOURNAL.md"
check "agent not run" '[[ ! -e logs/fake-args.log ]]'

echo "# MAX_SESSIONS caps the run"
setup "- [ ] [write] a" "- [ ] [write] b"
MAX_SESSIONS=1 run
check "second untouched" "grep -qxF -- '- [ ] [write] b' BACKLOG.md"

echo "# non-empty inbox runs a plan session first"
setup "- [ ] [write] a"
echo "please cover X" > INBOX.md && git commit -qam inbox
MAX_SESSIONS=1 run
check "inbox cleared" '[[ ! -s INBOX.md ]]'
check "backlog task untouched" "grep -qxF -- '- [ ] [write] a' BACKLOG.md"
check "journaled" "grep -q 'process inbox' JOURNAL.md"

echo "# too many open tasks triggers a prune"
setup "- [ ] [write] a" "- [ ] [write] b" "- [ ] [write] c"
MAX_OPEN=2 MAX_SESSIONS=1 run
check "journaled" "grep -q 'prune backlog' JOURNAL.md"
check "pruned" "! grep -q '^- \[ \]' BACKLOG.md"

echo "# empty backlog asks plan, DONE stops the loop"
setup
MAX_SESSIONS=5 run
check "one session" '[[ $(commits) == 2 ]]'
check "exit 0" '[[ $status == 0 ]]'
check "journaled" "grep -q 'backlog empty' JOURNAL.md"

echo "# follow-up tasks appended by the agent survive marking"
setup "- [ ] [write] add followup"
MAX_SESSIONS=1 run
check "done" "grep -qxF -- '- [x] [write] add followup' BACKLOG.md"
check "followup queued" "grep -qxF -- '- [ ] [write] followup task' BACKLOG.md"

echo "# 3 failures on one task mark it blocked"
setup "- [ ] [write] crash" "- [ ] [write] after"
MAX_SESSIONS=4 run
check "crash blocked" "grep -qxF -- '- [!] [write] crash' BACKLOG.md"
check "next task runs" "grep -qxF -- '- [x] [write] after' BACKLOG.md"

echo "# 5 consecutive failures stop the loop"
setup "- [ ] [write] crash a" "- [ ] [write] crash b"
MAX_SESSIONS=10 run
check "stopped after 5 sessions" '[[ $(commits) == 6 ]]'
check "exit message" "grep -q '5 consecutive' logs/loop.out"
check "exit 1" '[[ $status == 1 ]]'

echo "# STOP file stops before any session"
setup "- [ ] [write] a"
touch STOP
run
check "no session" '[[ $(commits) == 1 ]]'

echo "# edits to protected files are reverted, diff kept"
setup "- [ ] [write] touch protected"
MAX_SESSIONS=1 run
check "AGENTS.md restored" '[[ $(cat AGENTS.md) == goal ]]'
check "diff kept" 'grep -q hacked logs/*.protected.diff'
check "journaled" "grep -q 'protected files' JOURNAL.md"

echo "# uncommitted human edits are committed, not reverted"
setup "- [ ] [write] a"
echo "new goal" > AGENTS.md
MAX_SESSIONS=1 run
check "edit kept" '[[ $(cat AGENTS.md) == "new goal" ]]'
check "committed" "git log --format=%s | grep -qx 'human edits'"

echo "# broken book build queues a review task"
setup "- [ ] [write] a"
mkdir book bin && touch book/book.toml
printf '#!/bin/sh\necho "2026 [ERROR] boom"\nexit 1\n' > bin/mdbook && chmod +x bin/mdbook
git add -A && git commit -qm book
PATH="$PWD/bin:$PATH" MAX_SESSIONS=1 run
check "review queued" "grep -qxF -- '- [ ] [review] fix book build: 2026 [ERROR] boom' BACKLOG.md"

echo
(( failed == 0 )) && echo "all passed" || { echo "$failed failed"; exit 1; }
EOF
```

- [ ] **Step 3: Make both executable and run the suite; it must fail**

Run: `chmod +x tests/*.sh && tests/test_loop.sh`
Expected: `cp: cannot stat '.../loop.sh'` errors, many `FAIL` lines, last line `N failed`, exit status 1.

- [ ] **Step 4: Commit**

```bash
git add tests/
git commit -m "test: loop.sh test suite with fake agent"
```

---

### Task 2: loop.sh

**Files:**
- Create: `loop.sh`

- [ ] **Step 1: Write loop.sh**

```bash
cat > loop.sh <<'EOF'
#!/usr/bin/env bash
# Autonomous agent loop: runs one short agent session per backlog task.
# Design: docs/superpowers/specs/2026-11-08-agent-loop-design.md
set -uo pipefail

AGENT_CMD=${AGENT_CMD:-maki}
MODEL=${MODEL:?set MODEL to a provider/model spec, e.g. ollama/qwen3}
MAX_TURNS=${MAX_TURNS:-30}
MAX_SESSIONS=${MAX_SESSIONS:-50}
SESSION_TIMEOUT=${SESSION_TIMEOUT:-20m}
MAX_OPEN=${MAX_OPEN:-40}
PROTECTED=(AGENTS.md prompts loop.sh)
OPEN='^- \[ \] \['

for f in AGENTS.md BACKLOG.md INBOX.md JOURNAL.md prompts/common.md; do
  [[ -e $f ]] || { echo "missing $f" >&2; exit 1; }
done
mkdir -p logs notes
touch notes/INDEX.md

journal() { echo "$(date '+%Y-%m-%d %H:%M') $*" >> JOURNAL.md; }

commit() { git add -A && git commit -qm "$1"; }

# mark TASK STATE: set the marker of the first backlog line equal to TASK
mark() {
  T=$1 S=$2 awk '!done && $0 == ENVIRON["T"] { $0 = "- [" ENVIRON["S"] "]" substr($0, 6); done = 1 } 1' \
    BACKLOG.md > BACKLOG.md.tmp && mv BACKLOG.md.tmp BACKLOG.md
}

pick_task() {
  local open
  open=$(grep -c "$OPEN" BACKLOG.md)
  if grep -q '[^[:space:]]' INBOX.md; then echo "- [ ] [plan] process inbox"
  elif (( open > MAX_OPEN )); then echo "- [ ] [plan] prune backlog to under $MAX_OPEN open tasks"
  elif (( open > 0 )); then grep -m1 "$OPEN" BACKLOG.md
  else echo "- [ ] [plan] backlog empty: extend the plan or reply DONE"
  fi
}

# build_prompt: AGENTS.md is left out because maki loads it on its own
build_prompt() {
  cat prompts/common.md "prompts/$type.md"
  printf '\n## Task\n%s\n' "$task"
  printf '\n## Notes index\n'
  cat notes/INDEX.md
  printf '\n## Recent journal\n'
  tail -n 20 JOURNAL.md
}

# restore_protected LOG: undo session edits to human-owned files, keeping a diff
restore_protected() {
  [[ -z $(git status --porcelain -- "${PROTECTED[@]}") ]] && return
  git diff HEAD -- "${PROTECTED[@]}" > "$1.protected.diff"
  git checkout HEAD -- "${PROTECTED[@]}"
  journal "[warn] session edited protected files, restored (diff in $1.protected.diff)"
}

# check_book: queue a review task when the mdbook build breaks
check_book() {
  [[ -f book/book.toml ]] && command -v mdbook > /dev/null || return 0
  local out
  out=$(mdbook build book 2>&1) && return
  echo "- [ ] [review] fix book build: $(grep -m1 -i error <<< "$out" || head -n1 <<< "$out")" >> BACKLOG.md
}

n=0 fails=0 task_fails=0 last_failed=
while (( n++ < MAX_SESSIONS )); do
  [[ -e STOP ]] && { echo "STOP file found, exiting"; break; }
  git add -A && { git diff --cached --quiet || git commit -qm "human edits"; }

  task=$(pick_task)
  msg=${task#- \[ \] }
  type=$(sed -E 's/^- \[ \] \[([a-z]+)\].*/\1/' <<< "$task")
  if [[ $type == common || ! -f prompts/$type.md ]]; then
    mark "$task" '!'
    journal "$msg — unknown task type"
    commit "$msg"
    continue
  fi

  log=logs/$(date +%Y%m%d-%H%M%S)-$n
  build_prompt > "$log.prompt"
  timeout "$SESSION_TIMEOUT" "$AGENT_CMD" -p --yolo -m "$MODEL" --max-turns "$MAX_TURNS" \
    < "$log.prompt" > "$log.out" 2> "$log.err"
  rc=$?
  summary=$(grep -v '^[[:space:]]*$' "$log.out" | tail -n 3)
  restore_protected "$log"

  finished=
  if (( rc != 0 )); then
    fails=$((fails + 1))
    [[ $task == "$last_failed" ]] && task_fails=$((task_fails + 1)) || task_fails=1
    last_failed=$task
    summary="agent failed (exit $rc, see $log.err)"
    if (( task_fails >= 3 )); then mark "$task" '!'; summary+=", 3rd failure: blocked"; fi
  else
    fails=0 task_fails=0 last_failed=
    if grep -q '^DONE' <<< "$summary"; then finished=1
    elif grep -q '^BLOCKED' <<< "$summary"; then mark "$task" '!'
    else mark "$task" x
    fi
  fi
  [[ $type == write || $type == plan ]] && check_book

  journal "$msg — ${summary//$'\n'/ }"
  commit "$msg"
  [[ $finished ]] && { echo "agent replied DONE, exiting"; break; }
  (( fails >= 5 )) && { echo "5 consecutive agent failures, exiting" >&2; exit 1; }
done
exit 0
EOF
```

- [ ] **Step 2: Run the suite; it must pass**

Run: `chmod +x loop.sh && tests/test_loop.sh`
Expected: every line starts with `ok` or `#`, last line `all passed`, exit status 0.

- [ ] **Step 3: Check the suite catches a broken marker**

Run: `cp loop.sh /tmp/loop.bak && sed -i 's/ENVIRON\["S"\]/"x"/' loop.sh && tests/test_loop.sh | tail -1; cp /tmp/loop.bak loop.sh`
Expected: `3 failed` (the three blocked-task checks). Then `tests/test_loop.sh | tail -1` prints `all passed` again.

- [ ] **Step 4: Commit**

```bash
git add loop.sh
git commit -m "feat: agent loop script"
```

---

### Task 3: Prompts

**Files:**
- Create: `prompts/common.md`, `prompts/plan.md`, `prompts/research.md`, `prompts/write.md`, `prompts/review.md`

- [ ] **Step 1: Write prompts/common.md**

```bash
cat > prompts/common.md <<'EOF'
You are one short session in an autonomous research-and-writing loop. The
project's goal is in AGENTS.md, which is already loaded. Many sessions run
one after another and none remembers the others: files are the only memory.

## Rules

- Do exactly the task below, nothing else.
- Read only what you need: the files in the task's `refs:` and notes picked
  from the notes index below. Don't explore the whole repository.
- Never edit AGENTS.md, JOURNAL.md, prompts/ or loop.sh. Only plan sessions
  edit INBOX.md.
- Never run git. Never change the `[ ]`/`[x]`/`[!]` marker of a task.
- Don't ask questions, nobody will answer. If you can't finish, say BLOCKED.
- Don't use the memory tool: write what must be remembered in notes/.
- Keep every note under 150 lines. If one would grow past that, split it in
  two and update notes/INDEX.md.

## Follow-up tasks

If more work is needed, append lines to the end of BACKLOG.md:

    - [ ] [type] description (refs: path/one.md, path/two.md)

Types: plan, research, write, review. One small step per task: one question
to research, one section to write or review.

## Final reply

End with a summary of at most 3 lines: what you did and which files changed.
If you couldn't finish, start the reply with `BLOCKED: <reason>` instead.
EOF
```

- [ ] **Step 2: Write prompts/plan.md**

```bash
cat > prompts/plan.md <<'EOF'
# Task type: plan

You keep the project's plan in order. Depending on the task:

- **process inbox**: read INBOX.md. Turn each request into backlog tasks, or
  apply it to book/src/SUMMARY.md when it's about the outline. Then empty
  INBOX.md.
- **prune backlog**: read BACKLOG.md. Delete open tasks that are duplicates,
  already covered or no longer useful, and merge near-duplicates, until fewer
  open tasks remain than the task asks. Never touch `[x]` or `[!]` lines.
- **backlog empty**: compare book/src/SUMMARY.md and the notes index with the
  goals in AGENTS.md. Add tasks for missing chapters, empty sections and
  gaps. If the book fully covers the goal, add nothing and reply exactly
  `DONE`.
- anything else: do what the task says, following the rules below.

Rules:

- book/src/SUMMARY.md is the mdbook table of contents. Every file it lists
  must exist: create a stub (`# Title` and one line saying what it will
  cover) for each new entry.
- Order open tasks so research comes before the write tasks that need it.
EOF
```

- [ ] **Step 3: Write prompts/research.md**

```bash
cat > prompts/research.md <<'EOF'
# Task type: research

Answer one question and store the answer as a note.

1. Check the notes index. If a note already covers the question, update it
   instead of creating a new one.
2. Research with websearch and webfetch, and by reading files. Prefer
   primary sources: docs, papers, source code, authors' own posts.
3. Write the note in notes/<short-kebab-name>.md:

       # Title
       - Key finding, with its source link.
       ## Sources
       - [title](url): what it backs up
       ## Open questions
       - optional

4. Add or update its line in notes/INDEX.md: `notes/x.md — one-line summary`.
5. If a book section now has enough material, append a write task with this
   note in its refs. If the research raised a new question worth answering,
   append a research task.

Never invent sources. If you found nothing reliable, reply BLOCKED.
EOF
```

- [ ] **Step 4: Write prompts/write.md**

```bash
cat > prompts/write.md <<'EOF'
# Task type: write

Write or update ONE section of the book, named in the task.

1. Read the target file in book/src/ and the notes in the task's refs.
2. Write only what the notes support, for the audience and in the style
   described in AGENTS.md. Cite sources as markdown links taken from the
   notes.
3. If the section needs material the notes don't have, write what you can
   and append a research task for the gap.
4. If the file is new, add it to book/src/SUMMARY.md in the right place.
5. Append one review task: `- [ ] [review] <file> (refs: <same notes>)`.
EOF
```

- [ ] **Step 5: Write prompts/review.md**

```bash
cat > prompts/review.md <<'EOF'
# Task type: review

Review ONE section of the book, named in the task.

1. Read the section and the notes in the task's refs.
2. Check that claims are backed by the notes and linked, the style matches
   AGENTS.md, the text reads clearly and the markdown is valid for mdbook.
3. Fix small problems directly in the file: wording, structure, missing
   links.
4. Append a task only for problems you can't fix here: a research task for
   a missing or doubtful fact, a write task when the section needs
   restructuring. If the section is acceptable, append nothing. Never queue
   another review.

If the task is to fix the book build, fix the error it names. It is usually
a SUMMARY.md entry pointing to a file that doesn't exist.
EOF
```

- [ ] **Step 6: Check the sizes stay small**

Run: `wc -l prompts/*.md`
Expected: 103 lines in total. Together with a task line, an empty notes index and an empty journal, a session prompt is about 420 words.

- [ ] **Step 7: Commit**

```bash
git add prompts/
git commit -m "feat: session prompts per task type"
```

---

### Task 4: Seed workspace

**Files:**
- Create: `AGENTS.md`, `BACKLOG.md`, `INBOX.md`, `JOURNAL.md`, `notes/INDEX.md`, `book/book.toml`, `book/src/SUMMARY.md`, `book/src/introduction.md`, `.gitignore`

- [ ] **Step 1: Write AGENTS.md**

```bash
cat > AGENTS.md <<'EOF'
# Project goal

Research and write a book: **how to run an autonomous, continuous agent loop
with small models and short sessions.**

The starting point is this repository. A shell loop (loop.sh) runs one short
agent session per task and keeps state in files (backlog, notes, journal)
instead of in the model's context. The book explains how and why such a loop
works, and how to make it work well with small local models.

## Questions to cover

- Why short sessions: context limits of small models, drift in long sessions.
- Keeping state in files: backlogs, notes, journals, indexes. What works.
- Task design: sizing tasks so a small model can finish one per session.
- Prompt design for small models: narrow, typed prompts.
- Keeping a human in the loop without blocking it.
- Failure modes (loops, drift, runaway backlogs, broken output) and guards.
- Prior art: Ralph loops, agent harnesses, similar projects, and how they
  compare.
- Choosing and running local models for this.

## Audience and style

- Developers comfortable with the shell and git, new to agent loops.
- Plain, direct English. Short paragraphs, concrete examples, no hype.
- Every factual claim links to its source.

## Output

An mdbook in book/. book/src/SUMMARY.md is the table of contents.
EOF
```

- [ ] **Step 2: Write the state files and the book skeleton**

```bash
echo "- [ ] [plan] draft the book outline in book/src/SUMMARY.md from the goals in AGENTS.md, with stub files, and queue research tasks for the first chapters" > BACKLOG.md
mkdir -p notes book/src
: > INBOX.md; : > JOURNAL.md; : > notes/INDEX.md
cat > book/book.toml <<'EOF'
[book]
title = "Autonomous agent loops with small models"
language = "en"
src = "src"
EOF
printf '# Summary\n\n[Introduction](introduction.md)\n' > book/src/SUMMARY.md
printf '# Introduction\n\nThis book is researched and written by the agent loop it describes.\n' > book/src/introduction.md
printf 'logs/\nSTOP\nbook/book/\n' > .gitignore
```

- [ ] **Step 3: Install mdbook and check the book builds**

Run: `command -v mdbook || sudo pacman -S mdbook` (or `cargo install mdbook`), then `mdbook build book`
Expected: `[INFO] (mdbook::book): Book building has started` and no `ERROR`. `book/book/` is created and ignored by git (`git status --short` doesn't list it).

- [ ] **Step 4: Check loop.sh accepts the workspace without running a session**

Run: `MODEL=none MAX_SESSIONS=0 ./loop.sh; echo "exit $?"`
Expected: `exit 0`, no `missing ...` message, `JOURNAL.md` still empty.

- [ ] **Step 5: Commit**

```bash
git add AGENTS.md BACKLOG.md INBOX.md JOURNAL.md notes/ book/ .gitignore
git commit -m "feat: seed workspace for the first topic"
```

---

### Task 5: README

**Files:**
- Modify: `README.md` (replace the whole file)

- [ ] **Step 1: Replace README.md with this content**

````markdown
# Autonomous agent loop

Lets an agent running on a small local model research and write about a topic
on its own, one short session at a time. State lives in files, progress is
visible in git, and the result is an mdbook.

Design: `docs/superpowers/specs/2026-11-08-agent-loop-design.md`

## Requirements

- bash, git, coreutils
- maki connected to a model (`maki models` lists them)
- mdbook, optional: checks that the book still builds after each session

## Usage

1. Describe the topic, questions, audience and style in `AGENTS.md`.
2. Start the loop:

   ```
   MODEL=<provider/model> ./loop.sh
   ```

3. Follow it with `tail -f JOURNAL.md` and `git log --stat`.
4. Steer it by writing requests in `INBOX.md`. The next session turns them
   into tasks.
5. Stop it with `touch STOP`; the current session finishes first.
6. Read the book with `mdbook serve book`.

| Variable | Default | Meaning |
|---|---|---|
| `MODEL` | required | maki `provider/model` spec |
| `AGENT_CMD` | `maki` | agent executable |
| `MAX_TURNS` | 30 | agent turns per session |
| `MAX_SESSIONS` | 50 | sessions per run |
| `SESSION_TIMEOUT` | 20m | time limit per session |
| `MAX_OPEN` | 40 | open tasks above which the backlog gets pruned |

## Files

| Path | Owner | Role |
|---|---|---|
| `AGENTS.md` | you | goal, questions, audience, style |
| `INBOX.md` | you | requests for the loop |
| `prompts/` | you | instructions per task type |
| `BACKLOG.md` | loop | task queue: `- [ ] [type] description (refs: ...)` |
| `JOURNAL.md` | loop | one line per session |
| `notes/` | loop | research notes, listed in `notes/INDEX.md` |
| `book/src/` | loop | the book |
| `logs/` | loop | prompt and output of every session (not committed) |

## Tests

```
tests/test_loop.sh
```
````

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: usage in README"
```

---

### Task 6: Live smoke run (needs the human's local model)

This task needs the local LLM and judgment, so a human runs it or watches it. No new code; prompt edits are the only expected change.

- [ ] **Step 1: Pick the model**

Run: `maki models`, then choose the local model to use (spec format `provider/model-id`).

- [ ] **Step 2: Short run**

Run: `MODEL=<provider/model-id> MAX_SESSIONS=5 ./loop.sh; echo "exit $?"`
Expected: exit 0. `git log --oneline -6` shows one commit per session. The first session (the seeded plan task) has filled `book/src/SUMMARY.md` with chapters, created stub files and appended research tasks to `BACKLOG.md`.

- [ ] **Step 3: Inspect format compliance**

Run: `cat JOURNAL.md; grep -n '^- \[!\]' BACKLOG.md; ls logs/`
Check: every journal line has a readable summary. Any `[!]` task was blocked for a real reason, not because the model ignored the format. If the model strays (edits markers, skips the summary, explores too much), tighten the wording in `prompts/` and rerun Step 2. `loop.sh` commits your prompt edits as `human edits` before the next session.

- [ ] **Step 4: Longer run and success criteria**

Run: `MODEL=<provider/model-id> MAX_SESSIONS=20 ./loop.sh`, then:
- `mdbook build book` → no `ERROR`
- `grep -L 'http' $(ls notes/*.md | grep -v INDEX.md)` → prints nothing (every note cites sources)
- `JOURNAL.md` reads as a coherent log of progress
- no `[!]` caused by format problems

- [ ] **Step 5: Record findings**

Write what needed tuning (prompt changes, settings, model choice) to `INBOX.md` if the loop should act on it, or into the spec if it changes the design. Commit any prompt changes:

```bash
git add prompts/
git commit -m "tune: prompts after smoke run"
```
