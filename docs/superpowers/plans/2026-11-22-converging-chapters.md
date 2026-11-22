# Converging Chapters Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make each Chapter of a Project converge (open → wrap up → close) while the Project stays open-ended, so a Run produces reviewable Chapters instead of an ever-growing backlog.

**Architecture:** A new `CHAPTERS.md` file holds one line per Chapter with a state marker. `loop.sh` makes every Chapter transition deterministically: it picks synthetic plan/write tasks to open and close Chapters, counts each Chapter's sessions from `JOURNAL.md`, drops tasks Chapters no longer take, and protects Closed Chapters' files. Tasks name their Chapter with an `@slug` token after the type. Prompts tell sessions to tag tasks and to propose new questions as Chapters instead of tasks.

**Tech Stack:** bash, coreutils (sed, awk, grep), git. Tests: `tests/test_loop.sh` with `tests/fake-agent.sh` (plain bash, no framework).

**Read first:** `GLOSSARY.md` (terms), `docs/adr/0001-chapters-converge-projects-stay-open.md` (why), `docs/superpowers/specs/2026-11-08-agent-loop-design.md` (sections "Chapters" and "One iteration" are the source of truth for behaviour).

**Formats used everywhere:**

- Chapter line in `CHAPTERS.md`: `- [M] slug: question`. M is ` ` Proposed, `>` Open, `~` Wrapping up, `x` Closed. Slugs match `[a-z0-9-]+`.
- Task line in `BACKLOG.md`: `- [M] [type] @slug description (refs: ...)`. M is ` ` open, `x` Done, `!` Blocked, `F` Failed, `-` Dropped. `@slug` is absent on plan tasks and book build fixes.
- Synthetic tasks: `- [ ] [plan] open chapter @slug: <question>`, `- [ ] [write] @slug close chapter: <question>`, `- [ ] [plan] prune proposed chapters to at most N`.

**Run the tests:** `tests/test_loop.sh` from the repo root. It prints `ok`/`FAIL` per check and ends with `all passed` or `N failed`.

---

### Task 0: Commit the design docs

**Files:** `GLOSSARY.md`, `docs/adr/0001-chapters-converge-projects-stay-open.md`, `docs/superpowers/specs/2026-11-08-agent-loop-design.md`, this plan.

- [ ] **Step 1: Commit**

```bash
git add GLOSSARY.md docs/adr docs/superpowers
git commit -m "docs: converging chapters design, glossary and ADR"
```

---

### Task 1: Failed task state `[F]`

**Files:**
- Modify: `loop.sh` (unknown-type branch, 3rd-failure branch)
- Test: `tests/test_loop.sh`

- [ ] **Step 1: Update the tests to expect `[F]`**

In `tests/test_loop.sh`, replace the "unknown type" block header and first check:

```bash
echo "# unknown type is failed without running the agent"
setup "- [ ] [dance] wiggle"
MAX_SESSIONS=1 run
check "failed" "grep -qxF -- '- [F] [dance] wiggle' BACKLOG.md"
```

(keep its `journaled` and `agent not run` checks), and in the "3 failures" block:

```bash
echo "# 3 failures on one task mark it failed"
setup "- [ ] [write] crash" "- [ ] [write] after"
MAX_SESSIONS=4 run
check "crash failed" "grep -qxF -- '- [F] [write] crash' BACKLOG.md"
```

(keep its `next task runs` check).

- [ ] **Step 2: Run tests, expect 2 failures**

Run: `tests/test_loop.sh`
Expected: `FAIL failed` and `FAIL crash failed`, ending `2 failed`.

- [ ] **Step 3: Implement**

In `loop.sh`, in the unknown-type branch replace `mark "$task" '!'` with:

```bash
    mark "$task" F
```

and replace the 3rd-failure line with:

```bash
    if (( task_fails >= 3 )); then mark "$task" F; summary+=", 3rd failure: failed"; fi
```

- [ ] **Step 4: Run tests, expect all passed**

Run: `tests/test_loop.sh`
Expected: `all passed`.

- [ ] **Step 5: Commit**

```bash
git add loop.sh tests/test_loop.sh
git commit -m "feat: Failed task state [F], separate from Blocked"
```

---

### Task 2: `CHAPTERS.md` and the Finished stop

Replaces the empty-backlog plan session and the `DONE` reply: the loop stops when nothing is left to pick.

**Files:**
- Create: `template/CHAPTERS.md`
- Modify: `loop.sh` (required files, `pick_task`, main loop, result handling)
- Modify: `tests/test_loop.sh`, `tests/fake-agent.sh`

- [ ] **Step 1: Update the tests**

In `tests/test_loop.sh` `setup()`, change the line creating empty files to:

```bash
  : > INBOX.md; : > JOURNAL.md; : > notes/INDEX.md; : > BACKLOG.md; : > CHAPTERS.md
```

Replace the whole "empty backlog asks plan, DONE stops the loop" block with:

```bash
echo "# nothing left to pick: the project is Finished"
setup
echo "- [x] a: done already" > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=5 run
check "no session run" '[[ ! -e logs/fake-args.log ]]'
check "one finish commit" '[[ $(commits) == 3 ]]'
check "journaled" "grep -q 'project finished' JOURNAL.md"
check "announced" "grep -q 'project finished' logs/loop.out"
check "exit 0" '[[ $status == 0 ]]'
```

In the init block, change the `project created` check to:

```bash
check "project created" '[[ -f p/AGENTS.md && -f p/BACKLOG.md && -f p/CHAPTERS.md && -f p/book/book.toml && $(git -C p rev-list --count HEAD) == 1 ]]'
```

In `tests/fake-agent.sh`, delete the line:

```bash
  *"backlog empty"*) echo "nothing left"; echo "DONE" ;;
```

- [ ] **Step 2: Run tests, expect failures**

Run: `tests/test_loop.sh`
Expected: the Finished checks and `project created` fail.

- [ ] **Step 3: Create `template/CHAPTERS.md`**

```markdown
# Chapters

One line per chapter: `- [marker] slug: question`, in priority order.
Markers: `[ ]` proposed (opened in this order), `[>]` open, `[~]` wrapping
up, `[x]` closed. Edit freely: reorder or delete proposed chapters, add your
own ending with `(human)`, or set a closed chapter back to `[ ]` to reopen it.
```

- [ ] **Step 4: Implement in `loop.sh`**

Required files loop:

```bash
for f in AGENTS.md BACKLOG.md CHAPTERS.md INBOX.md JOURNAL.md; do
```

Add after `prompt_file()`:

```bash
# chapters MARKER: slugs of the chapters whose marker matches MARKER, a regex
# character (' ' proposed, '>' open, '~' wrapping up, 'x' closed), in file order
chapters() { sed -nE "s/^- \[$1\] ([a-z0-9-]+):.*/\1/p" CHAPTERS.md; }
```

Replace `pick_task()` with:

```bash
# pick_task: print the next task line, or nothing when the project is Finished
pick_task() {
  local open slugs t
  open=$(grep -c "$OPEN" BACKLOG.md)
  if grep -q '[^[:space:]]' INBOX.md; then echo "- [ ] [plan] process inbox"; return; fi
  if (( open > MAX_OPEN )); then echo "- [ ] [plan] prune backlog to under $MAX_OPEN open tasks"; return; fi
  # tasks of no known chapter first: the seed task, book build fixes, strays
  slugs=$(chapters . | paste -sd '|')
  # %none% never matches: slugs are [a-z0-9-]
  t=$(grep "$OPEN" BACKLOG.md | grep -vE "^- \[ \] \[[a-z]+\] @(${slugs:-%none%})( |\$)" | head -n 1)
  [[ $t ]] && { echo "$t"; return; }
}
```

In the main loop, right after `task=$(pick_task)`:

```bash
  if [[ -z $task ]]; then
    echo "project finished: every chapter closed, none proposed"
    journal "project finished"
    commit "project finished"
    break
  fi
```

Remove the `finished=` line, replace the DONE/BLOCKED branch with:

```bash
    if grep -q '^BLOCKED' <<< "$summary"; then mark "$task" '!'; else mark "$task" x; fi
```

and delete the line `[[ $finished ]] && { echo "agent replied DONE, exiting"; break; }`.

- [ ] **Step 5: Run tests, expect all passed**

Run: `tests/test_loop.sh`
Expected: `all passed`.

- [ ] **Step 6: Commit**

```bash
git add loop.sh template/CHAPTERS.md tests
git commit -m "feat: CHAPTERS.md; the loop stops when the project is Finished"
```

---

### Task 3: Opening Chapters, with a limit

**Files:**
- Modify: `loop.sh` (settings, helpers, `pick_task`, `build_prompt`, main loop, progress line)
- Modify: `tests/test_loop.sh`, `tests/fake-agent.sh`

- [ ] **Step 1: Write the failing test**

In `tests/fake-agent.sh`, add before the `*) printf 'line one...` default case:

```bash
  *"open chapter"*)
    slug=$(sed -nE 's/.*@([a-z0-9-]+).*/\1/p' <<< "$task")
    echo "- [ ] [research] @$slug look into it" >> BACKLOG.md; echo "opened" ;;
```

In `tests/test_loop.sh`, update the `progress before session` check of the first block to:

```bash
check "progress before session" "grep -qxF '[1/2] tasks: 0 done, 2 open, 0 blocked | chapters: 0 closed, 0 open, 0 proposed | next: [research] first' logs/loop.out && grep -qF '[2/2] tasks: 1 done, 1 open, 0 blocked | chapters: 0 closed, 0 open, 0 proposed | next: [write] second' logs/loop.out"
```

Add before the init block:

```bash
echo "# proposed chapters open in order, at most MAX_CHAPTERS at a time"
setup
printf -- '- [ ] a: why a?\n- [ ] b: why b?\n- [ ] c: why c?\n' > CHAPTERS.md && git commit -qam chapters
MAX_CHAPTERS=2 MAX_SESSIONS=3 run
check "a open" "grep -qxF -- '- [>] a: why a?' CHAPTERS.md"
check "b open" "grep -qxF -- '- [>] b: why b?' CHAPTERS.md"
check "c still proposed" "grep -qxF -- '- [ ] c: why c?' CHAPTERS.md"
check "opening seeded a task" "grep -qxF -- '- [x] [research] @a look into it' BACKLOG.md"
check "opening journaled" "grep -qF '[plan] open chapter @a: why a?' JOURNAL.md"
check "prompt lists chapters" "grep -qx '## Chapters' logs/*-1.prompt && grep -qxF -- '- [ ] c: why c?' logs/*-1.prompt"
check "progress counts chapters" "grep -qF '[2/3] tasks: 0 done, 1 open, 0 blocked | chapters: 0 closed, 1 open, 2 proposed | next: [plan] open chapter @b: why b?' logs/loop.out"
```

Session 3 runs `@a look into it` only after Task 4; until then it fails with "Finished" after 2 sessions. So in this task, expect `opening seeded a task` to fail — it passes in Task 4.

- [ ] **Step 2: Run tests, expect failures**

Run: `tests/test_loop.sh`
Expected: the new block's checks and `progress before session` fail.

- [ ] **Step 3: Implement in `loop.sh`**

Settings, after `MAX_OPEN=...`:

```bash
MAX_CHAPTERS=${MAX_CHAPTERS:-2}
```

Helpers, after `chapters()`:

```bash
question() { sed -nE "s/^- \[.\] $1: (.*)/\1/p" CHAPTERS.md; }

# set_chapter SLUG MARKER
set_chapter() { sed -i -E "s/^- \[.\] ($1:)/- [$2] \1/" CHAPTERS.md; }
```

In `pick_task`, add a local `s` (`local open slugs t s`) and append after the stray-task line:

```bash
  s=$(chapters ' ' | head -n 1)
  if [[ $s ]] && (( $(chapters '[>~]' | wc -l) < MAX_CHAPTERS )); then
    echo "- [ ] [plan] open chapter @$s: $(question "$s")"; return
  fi
```

In `build_prompt`, before `printf '\n## Notes index\n'`:

```bash
  printf '\n## Chapters\n'
  cat CHAPTERS.md
```

Main loop, after the `type=$(sed ...)` line:

```bash
  opening=
  [[ $msg =~ ^\[plan\]\ open\ chapter\ @([a-z0-9-]+): ]] && opening=${BASH_REMATCH[1]}
```

Replace the first `status` call with:

```bash
  status "tasks: $(grep -c '^- \[x\]' BACKLOG.md) done, $(grep -c "$OPEN" BACKLOG.md) open, $(grep -c '^- \[!\]' BACKLOG.md) blocked | chapters: $(chapters x | wc -l) closed, $(chapters '[>~]' | wc -l) open, $(chapters ' ' | wc -l) proposed | next: $msg"
```

In the success branch (`else` of `if (( rc != 0 ))`), after the BLOCKED/mark line:

```bash
    # the chapter opens whatever the reply: one that found nothing still closes
    [[ $opening ]] && set_chapter "$opening" '>'
```

- [ ] **Step 4: Run tests**

Run: `tests/test_loop.sh`
Expected: only `opening seeded a task` fails (fixed in Task 4).

- [ ] **Step 5: Commit**

```bash
git add loop.sh tests
git commit -m "feat: open proposed chapters, at most MAX_CHAPTERS at a time"
```

---

### Task 4: Run the first Open Chapter's tasks

**Files:**
- Modify: `loop.sh` (helper, `pick_task`)
- Test: `tests/test_loop.sh`

- [ ] **Step 1: Write the failing test**

Add before the init block:

```bash
echo "# stray tasks first, then the first open chapter's tasks"
setup "- [ ] [research] @b bee" "- [ ] [research] @a ay" "- [ ] [review] fix book build: boom"
printf -- '- [>] a: qa\n- [>] b: qb\n' > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=2 run
check "stray first" "head -n 1 JOURNAL.md | grep -q 'fix book build'"
check "first chapter's task next" "grep -qxF -- '- [x] [research] @a ay' BACKLOG.md"
check "second chapter waits" "grep -qxF -- '- [ ] [research] @b bee' BACKLOG.md"
```

- [ ] **Step 2: Run tests, expect failures**

Run: `tests/test_loop.sh`
Expected: `first chapter's task next` and `opening seeded a task` fail.

- [ ] **Step 3: Implement**

Helper, after `set_chapter()`:

```bash
# chapter_tasks SLUG [MARKER]: the chapter's backlog tasks, open ones by default
chapter_tasks() { grep -E "^- \[${2:- }\] \[[a-z]+\] @$1( |\$)" BACKLOG.md; }
```

At the end of `pick_task`:

```bash
  s=$(chapters '[>~]' | head -n 1)
  [[ $s ]] && chapter_tasks "$s" | head -n 1
```

- [ ] **Step 4: Run tests, expect all passed**

Run: `tests/test_loop.sh`
Expected: `all passed`.

- [ ] **Step 5: Commit**

```bash
git add loop.sh tests/test_loop.sh
git commit -m "feat: run the first open chapter's tasks, stray tasks first"
```

---

### Task 5: Closing a Chapter

**Files:**
- Modify: `loop.sh` (`pick_task`, `build_prompt`, main loop)
- Test: `tests/test_loop.sh`

- [ ] **Step 1: Write the failing tests**

Add before the init block:

```bash
echo "# a chapter's lifecycle: opened, worked on, closed, then Finished"
setup
echo "- [ ] alpha: why alpha?" > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=10 run
check "closed" "grep -qxF -- '- [x] alpha: why alpha?' CHAPTERS.md"
check "its task ran" "grep -qxF -- '- [x] [research] @alpha look into it' BACKLOG.md"
check "close task ran third" "sed -n 3p JOURNAL.md | grep -qF '[write] @alpha close chapter: why alpha?'"
check "closing announced" "grep -qE '^\[3/10\] chapter closed: @alpha$' logs/loop.out"
check "then Finished" "tail -n 1 JOURNAL.md | grep -q 'project finished' && [[ \$(commits) == 6 ]]"
check "exit 0" '[[ $status == 0 ]]'

echo "# the close chapter prompt lists the chapter's tasks not done"
setup "- [!] [research] @a stuck" "- [-] [research] @a dropped" "- [x] [research] @a fine"
echo "- [>] a: qa" > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=1 run
check "blocked listed" "grep -qxF -- '- [!] [research] @a stuck' logs/*-1.prompt"
check "dropped listed" "grep -qxF -- '- [-] [research] @a dropped' logs/*-1.prompt"
check "done not listed" "! grep -qxF -- '- [x] [research] @a fine' logs/*-1.prompt"
check "chapter closed" "grep -qxF -- '- [x] a: qa' CHAPTERS.md"
```

- [ ] **Step 2: Run tests, expect failures**

Run: `tests/test_loop.sh`
Expected: the new checks fail (the loop reports Finished instead of closing).

- [ ] **Step 3: Implement**

In `pick_task`, between the stray-task line and the open-chapter block:

```bash
  for s in $(chapters '[>~]'); do
    chapter_tasks "$s" > /dev/null || { echo "- [ ] [write] @$s close chapter: $(question "$s")"; return; }
  done
```

In `build_prompt`, after the `## Task` printf:

```bash
  if [[ $closing ]]; then
    printf '\n## Chapter tasks not done\n'
    chapter_tasks "$closing" '[!F-]'
  fi
```

Main loop, extend the detection after `type=`:

```bash
  opening= closing=
  [[ $msg =~ ^\[plan\]\ open\ chapter\ @([a-z0-9-]+): ]] && opening=${BASH_REMATCH[1]}
  [[ $msg =~ ^\[write\]\ @([a-z0-9-]+)\ close\ chapter: ]] && closing=${BASH_REMATCH[1]}
```

In the success branch, after the `opening` line:

```bash
    [[ $closing ]] && set_chapter "$closing" x
```

After the `status "finished in ..."` line:

```bash
  [[ $closing ]] && (( rc == 0 )) && status "chapter closed: @$closing"
```

- [ ] **Step 4: Run tests, expect all passed**

Run: `tests/test_loop.sh`
Expected: `all passed`.

- [ ] **Step 5: Commit**

```bash
git add loop.sh tests/test_loop.sh
git commit -m "feat: close a chapter once it has no open task"
```

---

### Task 6: Chapter budget and wrap-up

**Files:**
- Modify: `loop.sh` (settings, helpers, new `update_chapters`, main loop)
- Test: `tests/test_loop.sh`

- [ ] **Step 1: Write the failing tests**

Add before the init block:

```bash
echo "# over budget, a chapter wraps up: research dropped, writing goes on"
setup "- [ ] [research] @a three" "- [ ] [write] @a section"
echo "- [>] a: qa" > CHAPTERS.md
printf '%s\n' "2026-01-01 00:00 [plan] open chapter @a: qa — opened" \
  "2026-01-01 00:01 [research] @a one — ok" "2026-01-01 00:02 [research] @a two — ok" > JOURNAL.md
git add -A && git commit -qm history
CHAPTER_BUDGET=2 MAX_SESSIONS=1 run
check "wrapping up" "grep -qxF -- '- [~] a: qa' CHAPTERS.md"
check "research dropped" "grep -qxF -- '- [-] [research] @a three' BACKLOG.md"
check "writing goes on" "grep -qxF -- '- [x] [write] @a section' BACKLOG.md"
check "journaled" "grep -q 'chapter wrapping up: @a' JOURNAL.md"

echo "# a reopened chapter gets a fresh budget"
setup "- [ ] [research] @a again"
echo "- [>] a: qa" > CHAPTERS.md
printf '%s\n' "2026-01-01 00:00 [plan] open chapter @a: qa — opened" \
  "2026-01-01 00:01 [research] @a one — ok" "2026-01-01 00:02 [research] @a two — ok" \
  "2026-01-02 00:00 [plan] open chapter @a: qa — reopened" > JOURNAL.md
git add -A && git commit -qm history
CHAPTER_BUDGET=2 MAX_SESSIONS=1 run
check "still open" "grep -qxF -- '- [>] a: qa' CHAPTERS.md"
check "research ran" "grep -qxF -- '- [x] [research] @a again' BACKLOG.md"
```

- [ ] **Step 2: Run tests, expect failures**

Run: `tests/test_loop.sh`
Expected: `wrapping up`, `research dropped`, `journaled` fail.

- [ ] **Step 3: Implement**

Settings:

```bash
CHAPTER_BUDGET=${CHAPTER_BUDGET:-15}
```

Helpers, after `chapter_tasks()`:

```bash
# drop SLUG TYPE: mark the chapter's open tasks of TYPE (a regex) dropped
drop() { sed -i -E "s/^- \[ \] (\[$2\] @$1( |\$))/- [-] \1/" BACKLOG.md; }

# chapter_sessions SLUG: journaled sessions of the chapter since it last opened
chapter_sessions() {
  awk -v s="$1" 'index($0, "open chapter @" s ":") { n = 0; next }
    index($0, "] @" s " ") { n++ } END { print n + 0 }' JOURNAL.md
}

# update_chapters: wrap up chapters over budget, drop tasks they no longer take
update_chapters() {
  local s
  for s in $(chapters '>'); do
    (( $(chapter_sessions "$s") >= CHAPTER_BUDGET )) || continue
    set_chapter "$s" '~'
    journal "chapter wrapping up: @$s, budget of $CHAPTER_BUDGET sessions used"
  done
  for s in $(chapters '~'); do drop "$s" research; done
}
```

Main loop, right before `task=$(pick_task)`:

```bash
  update_chapters
```

- [ ] **Step 4: Run tests, expect all passed**

Run: `tests/test_loop.sh`
Expected: `all passed`.

- [ ] **Step 5: Commit**

```bash
git add loop.sh tests/test_loop.sh
git commit -m "feat: chapter session budget, then wrap-up drops research"
```

---

### Task 7: Closed Chapters are frozen

**Files:**
- Modify: `loop.sh` (`update_chapters`, `restore_protected`)
- Modify: `tests/test_loop.sh`, `tests/fake-agent.sh`

- [ ] **Step 1: Write the failing test**

In `tests/fake-agent.sh`, add before the default case:

```bash
  *"touch closed chapter"*) echo hacked >> book/src/a/index.md; echo "edited" ;;
```

In `tests/test_loop.sh`, before the init block:

```bash
echo "# a closed chapter: its tasks are dropped and its files restored"
setup "- [ ] [write] @a late" "- [ ] [write] @b touch closed chapter"
printf -- '- [x] a: qa\n- [>] b: qb\n' > CHAPTERS.md
mkdir -p book/src/a && echo final > book/src/a/index.md
git add -A && git commit -qm chapters
MAX_SESSIONS=1 run
check "task dropped" "grep -qxF -- '- [-] [write] @a late' BACKLOG.md"
check "other chapter's task ran" "grep -qxF -- '- [x] [write] @b touch closed chapter' BACKLOG.md"
check "file restored" '[[ $(cat book/src/a/index.md) == final ]]'
check "diff kept" 'grep -q hacked logs/*.protected.diff'
```

- [ ] **Step 2: Run tests, expect failures**

Run: `tests/test_loop.sh`
Expected: `task dropped`, `file restored`, `diff kept` fail.

- [ ] **Step 3: Implement**

At the end of `update_chapters`:

```bash
  for s in $(chapters x); do drop "$s" '[a-z]+'; done
```

In `restore_protected`, replace its first two lines (`local changed f` and the `changed=` line) with:

```bash
  local changed f s paths=("${PROTECTED[@]}")
  # closed chapters are frozen, except to fix the book build
  if [[ $msg != *"fix book build"* ]]; then
    for s in $(chapters x); do paths+=("book/src/$s"); done
  fi
  changed=$(git status --porcelain -uall -- "${paths[@]}" | cut -c4-)
```

- [ ] **Step 4: Run tests, expect all passed**

Run: `tests/test_loop.sh`
Expected: `all passed`.

- [ ] **Step 5: Commit**

```bash
git add loop.sh tests
git commit -m "feat: closed chapters are frozen: tasks dropped, files restored"
```

---

### Task 8: Cap on Proposed Chapters

**Files:**
- Modify: `loop.sh` (settings, `pick_task`)
- Test: `tests/test_loop.sh`

- [ ] **Step 1: Write the failing tests**

Before the init block:

```bash
echo "# too many proposed chapters triggers a prune; human ones don't count"
setup
printf -- '- [ ] a: qa\n- [ ] b: qb\n- [ ] h: qh (human)\n' > CHAPTERS.md && git commit -qam chapters
MAX_PROPOSED=1 MAX_SESSIONS=1 run
check "prune queued" "grep -q 'prune proposed chapters to at most 1' JOURNAL.md"
setup
printf -- '- [ ] a: qa\n- [ ] h: qh (human)\n- [ ] i: qi (human)\n' > CHAPTERS.md && git commit -qam chapters
MAX_PROPOSED=1 MAX_SESSIONS=1 run
check "human entries not counted" "! grep -q 'prune proposed' JOURNAL.md && grep -qF 'open chapter @a' JOURNAL.md"
```

- [ ] **Step 2: Run tests, expect failure**

Run: `tests/test_loop.sh`
Expected: `prune queued` fails.

- [ ] **Step 3: Implement**

Settings:

```bash
MAX_PROPOSED=${MAX_PROPOSED:-10}
```

In `pick_task`, after the prune-backlog line:

```bash
  if (( $(grep '^- \[ \] ' CHAPTERS.md | grep -vc '(human)$') > MAX_PROPOSED )); then
    echo "- [ ] [plan] prune proposed chapters to at most $MAX_PROPOSED"; return
  fi
```

- [ ] **Step 4: Run tests, expect all passed**

Run: `tests/test_loop.sh`
Expected: `all passed`.

- [ ] **Step 5: Commit**

```bash
git add loop.sh tests/test_loop.sh
git commit -m "feat: prune the proposed chapter queue past MAX_PROPOSED"
```

---

### Task 9: Prompts, template seed and README

No automated test: prompts are checked by the live smoke run (Task 10). Keep each prompt short; small models follow short prompts better.

**Files:**
- Modify: `prompts/common.md`, `prompts/plan.md`, `prompts/research.md`, `prompts/write.md`, `prompts/review.md`
- Modify: `template/BACKLOG.md`, `README.md`

- [ ] **Step 1: `prompts/common.md`**

Replace the rule `- Never run git. Never change the \`[ ]\`/\`[x]\`/\`[!]\` marker of a task.` with:

```markdown
- Never run git. Never change the marker (`[ ]`, `[x]`, `[>]`...) of a task
  in BACKLOG.md or of a chapter in CHAPTERS.md.
- Never edit a closed chapter (`[x]` in CHAPTERS.md) or its files.
```

Replace the whole `## Follow-up tasks` section with:

```markdown
## Follow-up tasks

If your task's chapter needs more work, append lines to the end of
BACKLOG.md, with the chapter's `@slug` right after the type:

    - [ ] [type] @slug description (refs: path/one.md, path/two.md)

Types: research, write, review. One small step per task: one question to
research, one section to write or review. Only add tasks for your task's
chapter.

## New questions

A question beyond your chapter's question is not a task: propose it as a
chapter by appending to the end of CHAPTERS.md

    - [ ] short-slug: the question, in one sentence

Slugs use lowercase letters, digits and dashes. Don't propose a question
already in CHAPTERS.md.
```

- [ ] **Step 2: `prompts/plan.md`**

Replace the whole file with:

```markdown
# Task type: plan

You keep the project's plan in order. Depending on the task:

- **process inbox**: read INBOX.md. A request for a new topic becomes a
  proposed chapter appended to CHAPTERS.md, its line ending with ` (human)`.
  A request about an open chapter becomes tasks with its `@slug`. A request
  about the outline is applied to book/src/SUMMARY.md. Then empty INBOX.md.
- **prune backlog**: read BACKLOG.md. Delete open tasks that are duplicates,
  already covered or no longer useful, and merge near-duplicates, until fewer
  open tasks remain than the task asks. Never touch other lines.
- **prune proposed chapters**: in CHAPTERS.md, delete or merge proposed
  (`[ ]`) chapters that duplicate another chapter or stray from the goal in
  AGENTS.md, until no more remain than the task says, not counting lines
  ending with `(human)`. Never delete a `(human)` line, never touch `[>]`,
  `[~]` or `[x]` lines.
- **open chapter @slug: question**: the chapter's files live in
  book/src/<slug>/. If book/src/<slug>/index.md doesn't exist, create it
  (`# Title` then the question) and add `- [Title](<slug>/index.md)` to
  book/src/SUMMARY.md. If it exists, the chapter is reopened: read its open
  questions. Then append at most 3 research tasks with `@slug` for the first
  things to find out.
- anything else: do what the task says, following the rules below.

Rules:

- book/src/SUMMARY.md is the mdbook table of contents. Every file it lists
  must exist.
- Plan tasks are the only tasks without a `@slug`; never queue plan tasks.
```

- [ ] **Step 3: `prompts/research.md`**

Replace step 5 with:

```markdown
5. If a section of your chapter now has enough material, append a write
   task with your chapter's `@slug` and this note in its refs. If your
   chapter's question needs more research, append a research task with its
   `@slug`. A new question beyond your chapter becomes a proposed chapter
   (see New questions above), never a task.
```

- [ ] **Step 4: `prompts/write.md`**

Replace the whole file with:

```markdown
# Task type: write

Write or update ONE section of the book, named in the task. A chapter's
files live in book/src/<slug>/.

1. Read the target file and the notes in the task's refs.
2. Write only what the notes support, for the audience and in the style
   described in AGENTS.md. Cite sources as markdown links taken from the
   notes.
3. If the section needs material the notes don't have, write what you can
   and append a research task with the chapter's `@slug` for the gap.
4. If the file is new, add it to book/src/SUMMARY.md, indented under its
   chapter's entry.
5. Append one review task: `- [ ] [review] @slug <file> (refs: <same notes>)`.

## Closing a chapter

If the task says `close chapter`, all its work is done: write no new section
and append no task. Rewrite book/src/<slug>/index.md with: the question, the
answer in one paragraph drawn from the chapter's sections, links to its
sections, and an `## Open questions` list gathering the open questions
already there and the tasks under "Chapter tasks not done" below.
```

- [ ] **Step 5: `prompts/review.md`**

Replace step 4 with:

```markdown
4. Each section gets exactly one review: never append a task for it. List
   problems you can't fix here (a missing or doubtful fact, a section that
   needs restructuring) under `## Open questions` in the chapter's
   book/src/<slug>/index.md.
```

- [ ] **Step 6: `template/BACKLOG.md`**

Replace its line with:

```markdown
- [ ] [plan] read the questions to cover in AGENTS.md and append one proposed chapter per question to CHAPTERS.md, in the same order
```

- [ ] **Step 7: `README.md`**

In "Start a project", after the sentence ending "maki loads it into every session.", add: `Each question to cover becomes a chapter.`

Replace the "Run" bullets with:

```markdown
- Follow: before each session the loop prints task and chapter counts and
  the next task, then how long it took and its summary, and
  `chapter closed: @slug` when a chapter is ready for you. More detail in
  `JOURNAL.md` and `git log --stat`.
- Review: closed chapters (`[x]` in `CHAPTERS.md`) are finished; the loop
  won't touch them again. Read them with `mdbook serve book`.
- Steer: write requests in `INBOX.md`, or edit `CHAPTERS.md`: reorder or
  delete proposed chapters, add one ending with `(human)`, or set a closed
  chapter back to `[ ]` to reopen it.
- Stop: `touch STOP`. The current session finishes first. The loop also
  stops on its own once every chapter is closed and none is proposed.
```

Add rows to the variables table, after `MAX_OPEN`:

```markdown
| `MAX_CHAPTERS` | 2 | chapters worked on at a time |
| `CHAPTER_BUDGET` | 15 | sessions per chapter before it wraps up |
| `MAX_PROPOSED` | 10 | proposed chapters (not yours) above which the queue gets pruned |
```

In the project files table, add after the `INBOX.md` row:

```markdown
| `CHAPTERS.md` | loop, you can edit | chapters: `- [ ] slug: question`, proposed `[ ]`, open `[>]`, wrapping up `[~]`, closed `[x]` |
```

and change the `BACKLOG.md` and `book/src/` rows to:

```markdown
| `BACKLOG.md` | loop | task queue: `- [ ] [type] @chapter description (refs: ...)` |
| `book/src/` | loop | the book, one folder per chapter |
```

- [ ] **Step 8: Check nothing references the removed behaviour**

Run: `grep -rn -e DONE -e 'backlog empty' -e 'extend the plan' loop.sh prompts template README.md tests`
Expected: no output.

- [ ] **Step 9: Run tests and commit**

Run: `tests/test_loop.sh` → `all passed`.

```bash
git add prompts template README.md
git commit -m "docs: prompts, template seed and README for converging chapters"
```

---

### Task 10: Verify

- [ ] **Step 1: Full test run**

Run: `tests/test_loop.sh`
Expected: `all passed`.

- [ ] **Step 2: Static check, if shellcheck is installed**

Run: `command -v shellcheck && shellcheck loop.sh tests/*.sh`
Expected: no new warnings compared to `git stash; shellcheck loop.sh; git stash pop` (skip if not installed).

- [ ] **Step 3: Live smoke run (human, on the research machine)**

```bash
cd ~/agent-loop && git pull
~/agent-loop/loop.sh init ~/research/smoke && cd ~/research/smoke
cp ~/agent-loop/examples/agent-loop.md AGENTS.md
MODEL=<provider/model> MAX_SESSIONS=40 CHAPTER_BUDGET=10 ~/agent-loop/loop.sh
```

Working if: at least one `chapter closed` line; that chapter's `index.md` answers its question; `mdbook build book` succeeds; `grep -vE '^- \[.\] \[(plan|review)\]' BACKLOG.md | grep -v ' @'` shows no untagged research/write task; new questions appear in `CHAPTERS.md`; no `[F]` task caused by a format problem.
