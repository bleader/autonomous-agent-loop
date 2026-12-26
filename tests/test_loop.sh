#!/usr/bin/env bash
# Tests loop.sh against tests/fake-agent.sh in throwaway git repos.
# no pipefail: grep -q stops reading early, which would fail `git log | grep -q`
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
failed=0
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

# a tool directory with one-line prompts, so tests don't depend on the real ones
tool=$(mktemp -d)
cp "$root/loop.sh" "$tool/"
cp -r "$root/template" "$tool/"
mkdir "$tool/prompts"
for p in common plan research write review; do echo "$p rules" > "$tool/prompts/$p.md"; done

# setup [TASK...]: cd into a fresh project whose backlog holds the given lines
setup() {
  cd "$(mktemp -d)" || exit 1
  git init -q
  mkdir notes logs
  echo goal > AGENTS.md
  : > INBOX.md; : > JOURNAL.md; : > notes/INDEX.md; : > BACKLOG.md; : > CHAPTERS.md
  for t in "$@"; do echo "$t" >> BACKLOG.md; done
  printf 'logs/\nSTOP\n' > .gitignore
  git add -A && git commit -qm init
}

run() { AGENT_CMD="$root/tests/fake-agent.sh" MODEL=test/model "$tool/loop.sh" > logs/loop.out 2>&1; status=$?; }

commits() { git rev-list --count HEAD; }

check() {
  if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; failed=$((failed + 1)); fi
}

echo "# marks tasks done, one journal line and commit per session"
setup "- [ ] [research] first" "- [ ] [write] second"
MAX_SESSIONS=2 run
check "first done" "grep -qxF -- '- [x] [research] first' BACKLOG.md"
check "second done" "grep -qxF -- '- [x] [write] second' BACKLOG.md"
check "run start and 2 session journal lines" '[[ $(wc -l < JOURNAL.md) == 3 ]]'
check "run start and 2 session commits" '[[ $(commits) == 4 ]]'
check "exit 0" '[[ $status == 0 ]]'
check "summary is first 3 non-empty lines of REPLY.txt" "grep -q 'line one line two line three$' JOURNAL.md && ! grep -q 'line four' JOURNAL.md"
check "chat output not journaled" "! grep -q 'Let me check' JOURNAL.md"
check "REPLY.txt moved to logs, not committed" "[[ ! -e REPLY.txt ]] && ls logs/*-1.reply > /dev/null && ! git ls-files --error-unmatch REPLY.txt 2> /dev/null"
check "progress before session" "grep -qxF '[1/2] tasks: 0 done, 2 open, 0 blocked | chapters: 0 closed, 0 open, 0 proposed | next: [research] first' logs/loop.out && grep -qF '[2/2] tasks: 1 done, 1 open, 0 blocked | chapters: 0 closed, 0 open, 0 proposed | next: [write] second' logs/loop.out"
check "progress after session" "grep -qE '^\[1/2\] finished in 0m0[0-9]s: line one line two line three$' logs/loop.out"
check "agent args" "grep -qF -- '-p --yolo -m test/model --max-turns 30' logs/fake-args.log"
check "prompt has rules and task" "grep -qx 'research rules' logs/*-1.prompt && grep -qxF -- '- [ ] [research] first' logs/*-1.prompt"

echo "# progress lines fit in 120 characters"
setup "- [ ] [write] $(printf 'x%.0s' {1..200})"
MAX_SESSIONS=1 run
check "cut to 120 with ..." "grep -qE '^\[1/1\] tasks: .*\.\.\.$' logs/loop.out && ! grep -qE '.{121}' logs/loop.out"

echo "# BLOCKED reply marks the task blocked"
setup "- [ ] [write] block me"
MAX_SESSIONS=1 run
check "blocked" "grep -qxF -- '- [!] [write] block me' BACKLOG.md"

echo "# a session without REPLY.txt counts as done, journal shows the chat tail"
setup "- [ ] [write] no reply"
MAX_SESSIONS=1 run
check "done" "grep -qxF -- '- [x] [write] no reply' BACKLOG.md"
check "journaled" "grep -q '(no REPLY.txt) .*Let me check' JOURNAL.md"

echo "# a session that leaves no reply and changes nothing failed, whatever its exit status"
setup "- [ ] [plan] api error" "- [ ] [write] after"
MAX_SESSIONS=1 run
check "task still open" "grep -qxF -- '- [ ] [plan] api error' BACKLOG.md"
check "journaled with the agent's output" "grep -q 'no REPLY.txt and no file changed.*token expired' JOURNAL.md"
check "Failed in the subject" "git log -1 --format=%s | grep -q '^plan: Failed: api error$'"
MAX_SESSIONS=4 run
check "failed after 3 more, the next task runs" "grep -qxF -- '- [F] [plan] api error' BACKLOG.md && grep -qxF -- '- [x] [write] after' BACKLOG.md"

echo "# failing on the last task isn't Finished"
setup "- [ ] [plan] api error"
MAX_SESSIONS=9 run
check "not Finished" "! grep -q 'project finished' JOURNAL.md logs/loop.out"
check "says why" "grep -q 'last session failed' logs/loop.out"
check "exit 1, nothing left uncommitted" '[[ $status == 1 && -z $(git status --porcelain) ]]'

echo "# unknown type is failed without running the agent"
setup "- [ ] [dance] wiggle"
MAX_SESSIONS=1 run
check "failed" "grep -qxF -- '- [F] [dance] wiggle' BACKLOG.md"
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
check "plan prefix" '[[ $(git log -1 --format=%s) == "plan: process inbox" ]]'

echo "# too many open tasks triggers a prune"
setup "- [ ] [write] a" "- [ ] [write] b" "- [ ] [write] c"
MAX_OPEN=2 MAX_SESSIONS=1 run
check "journaled" "grep -q 'prune backlog' JOURNAL.md"
check "pruned" "! grep -q '^- \[ \]' BACKLOG.md"

echo "# nothing left to pick: the project is Finished"
setup
echo "- [x] a: done already" > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=5 run
check "no session run" '[[ ! -e logs/fake-args.log ]]'
check "one finish commit" '[[ $(commits) == 4 ]]'
check "journaled" "grep -q 'project finished' JOURNAL.md"
check "announced" "grep -q 'project finished' logs/loop.out"
check "exit 0" '[[ $status == 0 ]]'

echo "# follow-up tasks appended by the agent survive marking"
setup "- [ ] [write] add followup"
MAX_SESSIONS=1 run
check "done" "grep -qxF -- '- [x] [write] add followup' BACKLOG.md"
check "followup queued" "grep -qxF -- '- [ ] [write] followup task' BACKLOG.md"

echo "# 3 failures on one task mark it failed"
setup "- [ ] [write] crash" "- [ ] [write] after"
MAX_SESSIONS=4 run
check "crash failed" "grep -qxF -- '- [F] [write] crash' BACKLOG.md"
check "next task runs" "grep -qxF -- '- [x] [write] after' BACKLOG.md"

echo "# 5 consecutive failures stop the loop"
setup "- [ ] [write] crash a" "- [ ] [write] crash b"
MAX_SESSIONS=10 run
check "stopped after 5 sessions" '[[ $(commits) == 7 ]]'
check "exit message" "grep -q '5 consecutive' logs/loop.out"
check "exit 1" '[[ $status == 1 ]]'

echo "# STOP file stops before any session"
setup "- [ ] [write] a"
touch STOP
run
check "no session" '[[ $(commits) == 2 && ! -e logs/fake-args.log ]]'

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
check "committed" "git log --format=%s | grep -qx 'loop: human edits'"

echo "# a project prompt overrides the tool's and can add task types"
setup "- [ ] [research] first" "- [ ] [dance] wiggle"
mkdir prompts && echo "custom research" > prompts/research.md && echo "dance rules" > prompts/dance.md
git add -A && git commit -qm prompts
MAX_SESSIONS=2 run
check "project prompt used" "grep -qx 'custom research' logs/*-1.prompt && ! grep -qx 'research rules' logs/*-1.prompt"
check "tool common prompt used" "grep -qx 'common rules' logs/*-1.prompt"
check "custom type runs" "grep -qxF -- '- [x] [dance] wiggle' BACKLOG.md"

echo "# prompt files created by a session are removed, diff kept"
setup "- [ ] [write] override prompt"
MAX_SESSIONS=1 run
check "override removed" '[[ ! -e prompts/review.md ]]'
check "diff kept" 'grep -q sneaky logs/*.protected.diff'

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

echo "# stray tasks first, then the first open chapter's tasks"
setup "- [ ] [research] @b bee" "- [ ] [research] @a ay" "- [ ] [review] fix book build: boom"
printf -- '- [>] a: qa\n- [>] b: qb\n' > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=2 run
check "stray first" "sed -n 2p JOURNAL.md | grep -q 'fix book build'"
check "first chapter's task next" "grep -qxF -- '- [x] [research] @a ay' BACKLOG.md"
check "second chapter waits" "grep -qxF -- '- [ ] [research] @b bee' BACKLOG.md"

echo "# a chapter's lifecycle: opened, worked on, closed, then Finished"
setup
echo "- [ ] alpha: why alpha?" > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=10 run
check "closed" "grep -qxF -- '- [x] alpha: why alpha?' CHAPTERS.md"
check "its task ran" "grep -qxF -- '- [x] [research] @alpha look into it' BACKLOG.md"
check "close task ran third" "sed -n 4p JOURNAL.md | grep -qF '[write] @alpha close chapter: why alpha?'"
check "opening commit has the slug prefix" "git log --format=%s | grep -qxF 'alpha: open chapter: why alpha?'"
check "closing announced" "grep -qE '^\[3/10\] chapter closed: @alpha$' logs/loop.out"
check "closing journaled in the same commit" "git show HEAD~1:JOURNAL.md | tail -n 1 | grep -q 'chapter closed: @alpha$'"
check "then Finished" "tail -n 1 JOURNAL.md | grep -q 'project finished' && [[ \$(commits) == 7 ]]"
check "exit 0" '[[ $status == 0 ]]'

echo "# the close chapter prompt lists the chapter's tasks not done"
setup "- [!] [research] @a stuck" "- [-] [research] @a dropped" "- [F] [research] @a broke" "- [x] [research] @a fine"
echo "- [>] a: qa" > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=1 run
check "blocked listed" "grep -qxF -- '- [!] [research] @a stuck' logs/*-1.prompt"
check "dropped listed" "grep -qxF -- '- [-] [research] @a dropped' logs/*-1.prompt"
check "failed listed" "grep -qxF -- '- [F] [research] @a broke' logs/*-1.prompt"
check "done not listed" "! grep -qxF -- '- [x] [research] @a fine' logs/*-1.prompt"
check "chapter closed" "grep -qxF -- '- [x] a: qa' CHAPTERS.md"

echo "# a close chapter session that crashes leaves the chapter open"
setup
echo "- [>] crash: qc" > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=1 run
check "still open" "grep -qxF -- '- [>] crash: qc' CHAPTERS.md"
check "no closing announced" "! grep -q 'chapter closed: @' logs/loop.out JOURNAL.md"

echo "# a stray close chapter task closes nothing"
setup "- [ ] [write] @ghost close chapter: boo"
MAX_SESSIONS=1 run
check "no closing announced or journaled" "! grep -q 'chapter closed: @' logs/loop.out JOURNAL.md"

echo "# over budget, a chapter wraps up: research dropped, writing goes on"
setup "- [ ] [research] @a three" "- [ ] [write] @a more research" "- [ ] [write] @a section"
echo "- [>] a: qa" > CHAPTERS.md
printf '%s\n' "2026-01-01 00:00 [plan] open chapter @a: qa — opened" \
  "2026-01-01 00:01 [research] @a one — ok" "2026-01-01 00:02 [research] @a two — ok" > JOURNAL.md
git add -A && git commit -qm history
CHAPTER_BUDGET=2 MAX_SESSIONS=2 run
check "wrapping up" "grep -qxF -- '- [~] a: qa' CHAPTERS.md"
check "research dropped" "grep -qxF -- '- [-] [research] @a three' BACKLOG.md"
check "writing goes on" "grep -qxF -- '- [x] [write] @a more research' BACKLOG.md && grep -qxF -- '- [x] [write] @a section' BACKLOG.md"
check "later research dropped" "grep -qxF -- '- [-] [research] @a later' BACKLOG.md"
check "journaled" "grep -q 'chapter wrapping up: @a' JOURNAL.md"

echo "# loop events in the journal don't count toward the budget"
setup "- [ ] [research] @a two"
echo "- [>] a: qa" > CHAPTERS.md
printf '%s\n' "2026-01-01 00:00 [plan] open chapter @a: qa — opened" "2026-01-01 00:01 [research] @a one — ok" \
  "2026-01-01 00:02 chapter closed: @a" "2026-01-01 00:03 run started: agent-loop unknown" > JOURNAL.md
git add -A && git commit -qm history
CHAPTER_BUDGET=2 MAX_SESSIONS=1 run
check "research ran" "grep -qxF -- '- [x] [research] @a two' BACKLOG.md"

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

echo "# a book build fix may edit a closed chapter"
setup "- [ ] [review] fix book build: touch closed chapter"
echo "- [x] a: qa" > CHAPTERS.md
mkdir -p book/src/a && echo final > book/src/a/index.md
git add -A && git commit -qm chapters
MAX_SESSIONS=1 run
check "edit kept" "grep -q hacked book/src/a/index.md"

echo "# too many proposed chapters triggers a prune; human ones don't count"
setup
printf -- '- [ ] a: qa\n- [ ] b: qb\n- [ ] h: qh (human)\n' > CHAPTERS.md && git commit -qam chapters
MAX_PROPOSED=1 MAX_SESSIONS=1 run
check "prune queued" "grep -q 'prune proposed chapters to at most 1' JOURNAL.md"
setup
printf -- '- [ ] a: qa\n- [ ] h: qh (human)\n- [ ] i: qi (human)\n' > CHAPTERS.md && git commit -qam chapters
MAX_PROPOSED=1 MAX_SESSIONS=1 run
check "human entries not counted" "! grep -q 'prune proposed' JOURNAL.md && grep -qF 'open chapter @a' JOURNAL.md"

echo "# commits: short subject with a prefix, full task and summary in the body"
setup "- [ ] [research] @a look (refs: notes/x.md)" "- [ ] [review] fix book build: boom" "- [ ] [write] @gone stray (refs: notes/y.md) again"
echo "- [>] a: qa" > CHAPTERS.md && git commit -qam chapters
MAX_SESSIONS=5 run
check "prefixes and task descriptions" '[[ $(git log -5 --reverse --format=%s) == "loop: fix book build: boom
loop: stray again
a: look
a: close chapter: qa
loop: project finished" ]]'
check "body" '[[ $(git log -1 --format=%b HEAD~2) == "- [ ] [research] @a look (refs: notes/x.md)

line one
line two
line three" ]]'
check "journal keeps the full task" "grep -qF '[research] @a look (refs: notes/x.md) — line one' JOURNAL.md"

echo "# the reply's TITLE line becomes the subject and stays out of the summary"
setup "- [ ] [write] titled work" "- [ ] [write] titled block" "- [ ] [write] empty title" "- [ ] [write] block me" "- [ ] [dance] wiggle" "- [ ] [write] crash"
MAX_SESSIONS=6 run
check "titles and outcomes" '[[ $(git log -6 --reverse --format=%s) == "loop: Compare the two
loop: Blocked: Look for sources
loop: empty title
loop: Blocked: block me
loop: Failed: wiggle
loop: Failed: crash" ]]'
check "summary is the 3 lines after the title" "sed -n 2p JOURNAL.md | grep -q '— line one line two line three$'"
check "no title in journal, output or bodies" "! grep -q TITLE JOURNAL.md logs/loop.out && ! git log --format=%b | grep -q TITLE"
check "blocked after a title" "grep -qxF -- '- [!] [write] titled block' BACKLOG.md"
check "blocked reason in the body" "git log --format=%b | grep -qx 'BLOCKED: no sources'"
check "failure in the body" "git log -1 --format=%b | grep -q 'agent failed (exit 1'"

echo "# subjects fit in 72 characters, cut at a word, whatever the locale"
setup "- [ ] [write] overlong title" "- [ ] [write] $(printf 'x%.0s' {1..66})" "- [ ] [write] $(printf 'é%.0s' {1..100})" "- [ ] [write] $(printf 'x%.0s' {1..62}) fits not" "- [ ] [write] crash $(printf 'y%.0s' {1..100})"
LC_ALL=C MAX_SESSIONS=5 run
check "cut subjects" '[[ $(git log -5 --reverse --format=%s) == "loop: Compare how agents keep notes in plain files with how others...
loop: $(printf "x%.0s" {1..66})
loop: $(printf "é%.0s" {1..63})...
loop: $(printf "x%.0s" {1..62})...
loop: Failed: crash..." ]]'
check "none over 72" "! git log --format=%s | LC_ALL=C.UTF-8 grep -qE '^.{73}'"

echo "# each run is recorded, after pending human edits"
setup "- [ ] [write] a"
echo "new goal" > AGENTS.md
MAX_SESSIONS=1 run
check "commits" '[[ $(git log -3 --reverse --format=%s) == "loop: human edits
loop: run started: agent-loop unknown
loop: a" ]]'
check "human edits on their own" '[[ $(git show --format= --name-only HEAD~2) == AGENTS.md ]]'
check "journaled" "head -n 1 JOURNAL.md | grep -qE '^[0-9-]+ [0-9:]+ run started: agent-loop unknown$'"
check "no notice on the first run" "! grep -q 'agent-loop changed' logs/loop.out"

echo "# the tool version is recorded, a notice tells when it changed"
tagged=$(mktemp -d)
cp -r "$tool/." "$tagged"
git -C "$tagged" init -q && git -C "$tagged" add -A && git -C "$tagged" commit -qm tool
hash=$(git -C "$tagged" rev-parse --short HEAD)
setup "- [ ] [write] a"
tool=$tagged MAX_SESSIONS=0 run
check "commit hash without a tag" "tail -n 1 JOURNAL.md | grep -q \"agent-loop $hash$\""
git -C "$tagged" tag v1.0
tool=$tagged MAX_SESSIONS=0 run
check "tag" "tail -n 1 JOURNAL.md | grep -q 'agent-loop v1.0$'"
check "notice has both versions" "grep 'agent-loop changed' logs/loop.out | grep -F $hash | grep -qF v1.0"
tool=$tagged MAX_SESSIONS=0 run
check "no notice for the same version" "! grep -q 'agent-loop changed' logs/loop.out"
echo "changed" >> "$tagged/prompts/plan.md"
tool=$tagged MAX_SESSIONS=1 run
check "uncommitted tool changes" "grep -q 'agent-loop v1.0-dirty$' JOURNAL.md"
check "the run goes on after a notice" "grep -q 'agent-loop changed' logs/loop.out && grep -qxF -- '- [x] [write] a' BACKLOG.md"

# brief TITLE: a Brief with all its fields
brief() { printf '# Goal\n\nTitle: %s\nTopic: a topic\nGoal: a goal\n\n## Scope\n' "$1" > AGENTS.md; }

echo "# the title is copied from the Brief to the book, other settings are kept"
setup
brief 'A "quoted" & C:\new / b\1 | é'
mkdir book && printf '%s\n' '[book]' 'language = "en"' 'title = "Research"' '[output.html]' 'title = "kept"' > book/book.toml
git add -A && git commit -qm book
MAX_SESSIONS=0 run
expected=$(printf '%s\n' '[book]' 'title = "A \"quoted\" & C:\\new / b\\1 | é"' 'language = "en"' '[output.html]' 'title = "kept"')
check "exact title, settings kept" '[[ $(cat book/book.toml) == "$expected" ]]'
check "in the run start commit" '[[ $(commits) == 3 && $(git show --format= --name-only | paste -sd " ") == "JOURNAL.md book/book.toml" ]]'
check "no warning" "! grep -q warning logs/loop.out"
brief "Second title"
MAX_SESSIONS=0 run
check "changed title picked up" "grep -qxF 'title = \"Second title\"' book/book.toml && ! grep -q quoted book/book.toml"

echo "# a book configuration without a title gains one"
setup
brief "New" && mkdir book && printf '[output.html]\n' > book/book.toml
MAX_SESSIONS=0 run
check "title added" '[[ $(paste -sd " " book/book.toml) == "[output.html] [book] title = \"New\"" ]]'

echo "# spaces in the [ book ] header are fine"
setup
brief "New" && mkdir book && printf '[ book ]\ntitle = "Old"\n' > book/book.toml
MAX_SESSIONS=0 run
check "title replaced" '[[ $(paste -sd " " book/book.toml) == "[ book ] title = \"New\"" ]]'

echo "# a project without a book configuration still runs"
setup "- [ ] [write] a"
brief "No book"
MAX_SESSIONS=1 run
check "ran, none created" "grep -qxF -- '- [x] [write] a' BACKLOG.md && [[ ! -e book ]]"

echo "# with a title field, a bad field is refused by name"
setup "- [ ] [write] a"
for f in Title Topic Goal; do
  for v in "" "   " "<placeholder>"; do
    brief "A title" && sed -i "s/^$f: .*/$f: $v/" AGENTS.md
    run
    check "$f: '$v'" '[[ $status == 1 ]] && grep -q "$f:" logs/loop.out && [[ $(commits) == 1 ]]'
  done
done
for f in Topic Goal; do
  brief "A title" && sed -i "/^$f:/d" AGENTS.md
  run
  check "$f missing" '[[ $status == 1 ]] && grep -q "$f:" logs/loop.out && [[ $(commits) == 1 ]]'
done

echo "# a Brief without a title field: a warning, and the book title is left alone"
setup "- [ ] [write] a"
printf 'goal\n\n## Section\nTitle: not a field\n' > AGENTS.md
mkdir book && echo 'title = "Mine"' > book/book.toml
MAX_SESSIONS=1 run
check "warned" "grep -q '^warning: .*Title:' logs/loop.out"
check "ran" "grep -qxF -- '- [x] [write] a' BACKLOG.md"
check "title unchanged" '[[ $(cat book/book.toml) == "title = \"Mine\"" ]]'

echo "# the Introduction is generated from the Brief"
intro=book/src/introduction.md
setup
brief "A title" && mkdir -p book/src && echo old > $intro
git add -A && git commit -qm book
MAX_SESSIONS=0 run
check "topic and goal" "grep -qxF '**Topic:** a topic' $intro && grep -qxF '**Goal:** a goal' $intro && ! grep -q old $intro"
check "in the run start commit" '[[ $(commits) == 3 && -z $(git status --porcelain) ]]'
check "no remote: names without links" "grep -qF agent-loop $intro && grep -qF '${PWD##*/}' $intro && grep -qF AGENTS.md $intro && ! grep -qF '](' $intro"
sed -i 's/^Goal: .*/Goal: another goal/' AGENTS.md
MAX_SESSIONS=0 run
check "changed goal picked up" "grep -qxF '**Goal:** another goal' $intro"

echo "# links come from the origin remotes, without credentials"
# remote URL WEB: with origin URL, the Project's link is WEB, or there is none
remote() {
  git remote remove origin 2> /dev/null
  git remote add origin "$1"
  MAX_SESSIONS=0 run
  if [[ $2 ]]; then check "$1" "grep -qF '[${2##*/}]($2)' $intro"
  else check "$1: no link" "! grep -qF '](' $intro"; fi
  check "no credentials" "! grep -qiE 's3cret|git@' $intro"
}
branch=$(git symbolic-ref --short HEAD)
remote git@github.com:me/book.git https://github.com/me/book
check "GitHub Brief link" "grep -qF '(https://github.com/me/book/blob/$branch/AGENTS.md)' $intro"
remote ssh://git@git.example.org:2222/me/book.git https://git.example.org/me/book
check "Forgejo Brief link" "grep -qF '(https://git.example.org/me/book/src/branch/$branch/AGENTS.md)' $intro"
remote https://github.com/me/book.git/ https://github.com/me/book
remote https://me:s3cret@git.example.org:3000/me/book.git https://git.example.org:3000/me/book
remote https://s3cret@github.com/me/book https://github.com/me/book
remote https://me:s3cret@x@github.com/me/book.git https://github.com/me/book
remote "https://github.com/me/book.git?token=s3cret" https://github.com/me/book
remote https://me:12/s3cret@github.com/me/book.git ""
remote 'https://me:12/s3cret?x@github.com/me/book.git' ""
remote 'https://me:12/s3cret#x@github.com/me/book.git' ""
remote 'ssh://me:12/s3cret#x@github.com/me/book.git' ""
remote 'me:s3cret?x@github.com:me/book.git' ""
remote /srv/s3cret/book.git ""
remote ssh://git@ssh.github.com:443/me/book.git https://github.com/me/book
git -C "$tagged" remote add origin git@github.com:me/tool.git
tool=$tagged MAX_SESSIONS=0 run
check "Tool link" "grep -qF '[agent-loop](https://github.com/me/tool)' $intro"

echo "# session edits to the Introduction are restored"
setup "- [ ] [write] touch introduction"
brief "A title" && mkdir -p book/src
git add -A && git commit -qm brief
MAX_SESSIONS=1 run
check "restored" "grep -qxF '**Topic:** a topic' $intro && ! grep -q hacked $intro"
check "diff kept" "grep -q hacked logs/*.protected.diff"
check "journaled" "grep -q 'protected files' JOURNAL.md"

echo "# the Introduction ends with one row per run that had sessions"
setup "- [ ] [dance] wiggle" "- [ ] [write] touch introduction" "- [ ] [write] crash"
brief "A title" && mkdir -p book/src
printf '%s\n' "2026-01-01 00:00 [research] @a before the feature — ok" "2026-01-01 00:01 chapter closed: @old" \
  "2026-01-02 00:00 run started: agent-loop v1.0" "2026-01-02 00:01 [research] @a one — ok" \
  "2026-01-02 00:02 [warn] session edited protected files, restored (diff in x)" \
  "2026-01-02 00:03 [write] @a close chapter: qa — run started: agent-loop v9, chapter closed: @no" "2026-01-02 00:04 chapter closed: @a" \
  "2026-01-03 00:00 run started: agent-loop v1.1" "2026-01-03 00:01 project finished" > JOURNAL.md
git add -A && git commit -qm history
MAX_SESSIONS=0 run
check "past runs only" '[[ $(tail -n 3 $intro) == "| Date | agent-loop version | Sessions | Chapters closed |
|---|---|---|---|
| 2026-01-02 | v1.0 | 2 | 1 |" ]]'
MAX_SESSIONS=3 run
check "this run: unknown types and warnings are no sessions" '[[ $(tail -n 2 $intro) == "| 2026-01-02 | v1.0 | 2 | 1 |
| $(date +%F) | unknown | 2 | 0 |" ]]'

echo "# a journal without a final newline, a task without a space after its type"
setup "- [ ] [write]a"
brief "A title" && mkdir -p book/src
printf '2026-01-02 00:00 run started: agent-loop v1.0\n2026-01-02 00:01 [write] b — ok' > JOURNAL.md
MAX_SESSIONS=1 run
check "one row each" '[[ $(tail -n 2 $intro) == "| 2026-01-02 | v1.0 | 1 | 0 |
| $(date +%F) | unknown | 1 | 0 |" ]]'

echo "# the run history is current in the last commit, however the run stops"
# check_history NAME ROW: the committed Introduction ends with today's ROW
check_history() {
  check "$1" "[[ \$(git show HEAD:$intro | tail -n 1) == '| $(date +%F) | unknown | $2 |' && -z \$(git status --porcelain) ]]"
}
setup
echo "- [ ] alpha: why alpha?" > CHAPTERS.md
brief "A title" && mkdir -p book/src && MAX_SESSIONS=0 run
check "no table before the first session" "! grep -q '|' $intro"
MAX_SESSIONS=10 run
check_history "Finished" "3 | 1"
setup "- [ ] [write] a" "- [ ] [write] b"
brief "A title" && mkdir -p book/src && MAX_SESSIONS=1 run
check_history "MAX_SESSIONS" "1 | 0"
setup "- [ ] [write] ask to stop" "- [ ] [write] b"
brief "A title" && mkdir -p book/src && MAX_SESSIONS=5 run
check_history "STOP" "1 | 0"
setup "- [ ] [write] crash a" "- [ ] [write] crash b"
brief "A title" && mkdir -p book/src && MAX_SESSIONS=10 run
check_history "repeated failures" "5 | 0"

echo "# without a title field the Introduction is neither generated nor protected"
setup "- [ ] [write] touch introduction"
mkdir -p book/src && echo mine > $intro && git add -A && git commit -qm book
MAX_SESSIONS=1 run
check "session edit kept, nothing else" '[[ $(paste -sd " " $intro) == "mine hacked" ]]'

echo "# the Conclusions page is created at run start, after the Introduction"
concl=book/src/conclusions.md
marker='<!-- agent-loop: conclusions -->'
# setup_book TASK...: an opted-in project with a book and chapter a open
setup_book() {
  setup "$@"
  brief "A title" && mkdir -p book/src
  printf '%s\n' '# Summary' '' '[Introduction](introduction.md)' '' '- [A](a/index.md)' > book/src/SUMMARY.md
  echo "- [>] a: qa" > CHAPTERS.md
  git add -A && git commit -qm book
}
setup_book
MAX_SESSIONS=0 run
check "page with the marker" "grep -qxF '$marker' $concl"
check "entry after the Introduction" '[[ $(sed -n 3,6p book/src/SUMMARY.md) == "[Introduction](introduction.md)
[Conclusions](conclusions.md)

- [A](a/index.md)" ]]'
check "in the run start commit" '[[ $(commits) == 3 && -z $(git status --porcelain) ]]'
MAX_SESSIONS=0 run
check "created once" '[[ $(grep -c onclusions.md book/src/SUMMARY.md) == 1 ]]'
setup_book
sed -i 's/^\[Intro/- [Intro/' book/src/SUMMARY.md
MAX_SESSIONS=0 run
check "a numbered Introduction gets a numbered entry" "grep -qxF -- '- [Conclusions](conclusions.md)' book/src/SUMMARY.md"
setup_book
sed -i 's/^\[Intro.*/- [Introduction](.\/introduction.md)\n  - [Scope](scope.md)/' book/src/SUMMARY.md
MAX_SESSIONS=0 run
check "after the Introduction's own sections" "grep -A 1 Scope book/src/SUMMARY.md | grep -qxF -- '- [Conclusions](conclusions.md)'"
setup_book
echo '  - [Conclusion](a/end.md)' >> book/src/SUMMARY.md
MAX_SESSIONS=0 run
check "a chapter's own conclusion doesn't count" "grep -qxF '$marker' $concl"
setup_book
sed -i '/Intro/d' book/src/SUMMARY.md
MAX_SESSIONS=0 run
check "without an Introduction, first entry" '[[ $(sed -n 1,2p book/src/SUMMARY.md) == "# Summary
[Conclusions](conclusions.md)" ]]'
setup_book
echo '- [Conclusions](end/index.md)' >> book/src/SUMMARY.md
MAX_SESSIONS=0 run
check "a Conclusions entry elsewhere: no second page" '[[ ! -e $concl && $(grep -c Conclusions book/src/SUMMARY.md) == 1 ]] && grep -q "^notice: .*Conclusions" logs/loop.out'
setup_book
echo goal > AGENTS.md
MAX_SESSIONS=0 run
check "no title field: no page" '[[ ! -e $concl ]] && ! grep -q Conclusions book/src/SUMMARY.md'

echo "# only a close chapter session is asked for an entry, and no session is added"
setup_book "- [ ] [write] @a section"
MAX_SESSIONS=5 run
check "not asked in other sessions" "! grep -q '^## Conclusions page' logs/*-1.prompt"
check "asked when closing" "grep -A 1 '^## Conclusions page' logs/*-2.prompt | grep -qxF $concl"
check "section, close, cross-cutting findings: no other session" '[[ $(wc -l < logs/fake-args.log) == 3 ]]'

echo "# the loop's page keeps its marker"
setup_book "- [ ] [write] @a touch conclusions" "- [ ] [write] @a rewrite conclusions" "- [ ] [write] @a delete conclusions"
MAX_SESSIONS=1 run
check "session edits kept" "grep -q hacked $concl"
MAX_SESSIONS=1 run
check "marker put back" "grep -q rewritten $concl && grep -qxF '$marker' $concl"
check "and journaled" "grep -q '\[warn\] .*Conclusions' JOURNAL.md"
MAX_SESSIONS=1 run
check "deleted page restored" "grep -q rewritten $concl"

echo "# a Conclusions page without the marker is left alone"
setup_book "- [ ] [write] @a touch conclusions"
echo mine > $concl && git add -A && git commit -qm mine
MAX_SESSIONS=2 run
check "restored" '[[ $(cat $concl) == mine ]]'
check "diff kept, journaled" "grep -q hacked logs/*.protected.diff && grep -q 'protected files' JOURNAL.md"
check "closing isn't asked for an entry" "grep -q 'close chapter' logs/*-2.prompt && ! grep -q '^## Conclusions page' logs/*-2.prompt"

echo "# cross-cutting findings: one session once no work is left, then Finished"
# findings: number of cross-cutting sessions journaled so far
findings() { grep -c '\[write\] write the cross-cutting findings' JOURNAL.md; }
# reopen: have chapter a closed once more
reopen() { sed -i 's/^- \[x\] a:/- [>] a:/' CHAPTERS.md; }
setup_book
MAX_SESSIONS=9 run
check "after the close, then Finished" '[[ $(tail -n 5 JOURNAL.md | cut -c18- | cut -d" " -f1-3 | paste -sd "|") == "[write] @a close|chapter closed: @a|[write] write the|conclusions updated|project finished" ]]'
check "loop prefix" "git log -1 --format=%s HEAD~1 | grep -q '^loop: write the cross-cutting findings$'"
MAX_SESSIONS=9 run
check "not again on restart" '[[ $(findings) == 1 ]] && tail -n 1 JOURNAL.md | grep -q "project finished"'
reopen
MAX_SESSIONS=9 run
check "again after another close" '[[ $(findings) == 2 ]]'

echo "# cross-cutting findings that fail or are blocked are tried again"
setup_book
touch logs/crash
MAX_SESSIONS=2 run
check "not journaled as updated after a failure" '[[ $(findings) == 1 ]] && ! grep -q "conclusions updated" JOURNAL.md'
rm logs/crash && touch logs/blocked
MAX_SESSIONS=9 run
check "blocked: once per run, not updated" '[[ $(findings) == 2 ]] && ! grep -q "conclusions updated" JOURNAL.md && tail -n 1 JOURNAL.md | grep -q "project finished"'
rm logs/blocked
MAX_SESSIONS=9 run
check "retried at the next run" '[[ $(findings) == 3 ]] && grep -q "conclusions updated$" JOURNAL.md'

setup_book
touch logs/blocked logs/new-chapter
MAX_SESSIONS=9 run
check "blocked: tried again in the same run once another chapter closes" '[[ $(findings) == 2 ]] && grep -q "chapter closed: @b" JOURNAL.md'

echo "# a copy of the cross-cutting task in the backlog is an ordinary task"
setup_book "- [ ] [write] write the cross-cutting findings"
MAX_SESSIONS=1 run
check "not journaled as updated" '[[ $(findings) == 1 ]] && ! grep -q "conclusions updated" JOURNAL.md'
MAX_SESSIONS=9 run
check "the loop's own still runs" '[[ $(findings) == 2 ]] && grep -q "conclusions updated$" JOURNAL.md'

echo "# no cross-cutting findings while work is left, or without the loop's page"
setup_book
echo "- [ ] b: qb" >> CHAPTERS.md
MAX_SESSIONS=3 run
check "chapter b first" '[[ $(findings) == 0 ]] && grep -q "open chapter @b" JOURNAL.md'
setup_book
echo mine > $concl
MAX_SESSIONS=9 run
check "page without the marker" '[[ $(findings) == 0 ]] && grep -q "project finished" JOURNAL.md'
setup_book
rm book/src/SUMMARY.md
MAX_SESSIONS=9 run
check "no page" '[[ $(findings) == 0 ]] && grep -q "project finished" JOURNAL.md'

echo "# init creates a project the loop accepts once AGENTS.md is filled in"
cd "$(mktemp -d)" || exit 1
"$root/loop.sh" init p > init.out
check "init points to the guide" 'grep -qF "$root/docs/writing-a-brief.md" init.out && [[ -f $root/docs/writing-a-brief.md ]]'
check "project created" '[[ -f p/AGENTS.md && -f p/BACKLOG.md && -f p/CHAPTERS.md && -f p/book/book.toml && $(git -C p rev-list --count HEAD) == 1 ]]'
check "chapters format explained" "grep -qF -- '- [marker] slug: question' p/CHAPTERS.md"
check "Conclusions after the Introduction" "grep -A 1 Introduction p/book/src/SUMMARY.md | grep -qxF '[Conclusions](conclusions.md)' && grep -qxF '$marker' p/$concl"
check "init commit has the loop prefix" '[[ $(git -C p log -1 --format=%s) == "loop: init from agent-loop" ]]'
check "init refuses a non-empty dir" '! "$root/loop.sh" init p 2> /dev/null'
check "template AGENTS.md is refused" '! (cd p && MODEL=x MAX_SESSIONS=0 "$root/loop.sh" 2> /dev/null)'
check "old template AGENTS.md is refused" '! (cd p && echo "**<topic in one sentence>.**" > AGENTS.md && MODEL=x MAX_SESSIONS=0 "$root/loop.sh" 2> /dev/null)'
git -C p checkout -q AGENTS.md
sed -i 's/^Title: .*/Title: My book/; s/^Topic: .*/Topic: my topic/; s/^Goal: .*/Goal: my goal/' p/AGENTS.md
check "filled-in project accepted" '(cd p && MODEL=x MAX_SESSIONS=0 "$root/loop.sh")'
check "book has its title" "grep -qxF 'title = \"My book\"' p/book/book.toml"
# the guide repeats the parts of the template a Brief keeps
kept() { grep -E '^- (Readers|Kind of book):' "$1" | cut -d: -f1; sed -n '/^- Each section opens/,/evidence rules/p; /^An mdbook in/p' "$1"; }
check "guide and template agree" '[[ $(kept "$root/template/AGENTS.md") && $(kept "$root/template/AGENTS.md" | sort) == "$(kept "$root/docs/writing-a-brief.md" | sort)" ]]'
cp "$root/examples/agent-loop.md" p/AGENTS.md
check "example Brief accepted without a warning" '[[ -z $(cd p && MODEL=x MAX_SESSIONS=0 "$root/loop.sh" 2>&1) ]]'
rm p/CHAPTERS.md
check "missing CHAPTERS.md is refused" '! (cd p && MODEL=x MAX_SESSIONS=0 "$root/loop.sh" 2> /dev/null)'

echo "# broken book build queues a review task"
setup "- [ ] [write] a"
mkdir book bin && touch book/book.toml
printf '#!/bin/sh\necho "2026 [ERROR] boom"\nexit 1\n' > bin/mdbook && chmod +x bin/mdbook
git add -A && git commit -qm book
PATH="$PWD/bin:$PATH" MAX_SESSIONS=1 run
check "review queued" "grep -qxF -- '- [ ] [review] fix book build: 2026 [ERROR] boom' BACKLOG.md"

echo
(( failed == 0 )) && echo "all passed" || { echo "$failed failed"; exit 1; }
