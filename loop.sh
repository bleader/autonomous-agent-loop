#!/usr/bin/env bash
# Autonomous agent loop: runs one short agent session per backlog task in the
# current directory (a project created with `loop.sh init DIR`).
# Design: docs/superpowers/specs/2026-11-08-agent-loop-design.md
set -uo pipefail

TOOL=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)

if [[ ${1:-} == init ]]; then
  dir=${2:?usage: loop.sh init DIR}
  [[ -e $dir && -n $(ls -A "$dir") ]] && { echo "$dir is not empty" >&2; exit 1; }
  mkdir -p "$dir" && cp -r "$TOOL/template/." "$dir" && cd "$dir" \
    && git init -q && git add -A && git commit -qm "loop: init from agent-loop" || exit 1
  echo "created $dir: describe the topic in AGENTS.md, then run loop.sh from there"
  echo "guide: $TOOL/docs/writing-a-brief.md"
  exit 0
fi

AGENT_CMD=${AGENT_CMD:-maki}
MODEL=${MODEL:?set MODEL to a provider/model spec, e.g. ollama/qwen3}
MAX_TURNS=${MAX_TURNS:-30}
MAX_SESSIONS=${MAX_SESSIONS:-50}
SESSION_TIMEOUT=${SESSION_TIMEOUT:-20m}
MAX_OPEN=${MAX_OPEN:-40}
MAX_CHAPTERS=${MAX_CHAPTERS:-2}
CHAPTER_BUDGET=${CHAPTER_BUDGET:-15}
MAX_PROPOSED=${MAX_PROPOSED:-10}
PROTECTED=(AGENTS.md prompts)
CONCLUSIONS=book/src/conclusions.md
# the loop owns the Conclusions page only if it has this line
CONCLUSIONS_MARKER='<!-- agent-loop: conclusions -->'
OPEN='^- \[ \] \['
FINDINGS_TASK='- [ ] [write] write the cross-cutting findings'

for f in AGENTS.md BACKLOG.md CHAPTERS.md INBOX.md JOURNAL.md; do
  [[ -e $f ]] || { echo "missing $f: run loop.sh from a project created with loop.sh init" >&2; exit 1; }
done

# field NAME: value of a field at the top of the Brief, before its first ## heading
# (one s/// with an optional group keeps the leading space with musl, on Alpine)
field() { sed -nE "/^## /q; /^$1:/{s/^$1:[[:space:]]*//; s/[[:space:]]*\$//; p;}" AGENTS.md | head -n 1; }

# a title field opts the project in to the generated parts of the book
titled=
# not grep -q: it stops reading early, which pipefail would report as a failure
if sed '/^## /,$d' AGENTS.md | grep '^Title:' > /dev/null; then
  titled=1 bad=
  for f in Title Topic Goal; do
    v=$(field "$f")
    [[ -z $v || $v =~ ^\<[^\<\>]*\>$ ]] && bad+=" $f:"
  done
  [[ $bad ]] && { echo "fill in these fields at the top of AGENTS.md:$bad" >&2; exit 1; }
fi
# still needed for a Brief from the template before the fields
grep -q '<topic in one sentence>' AGENTS.md && { echo "describe the topic in AGENTS.md first" >&2; exit 1; }
if [[ $titled ]]; then
  PROTECTED+=(book/src/introduction.md)
else
  echo "warning: no Title: field at the top of AGENTS.md, the book's title, Introduction and Conclusions are left alone" >&2
fi
mkdir -p logs notes
touch notes/INDEX.md

journal() {
  # a hand edit may have left out the final newline
  [[ -n $(tail -c 1 JOURNAL.md) ]] && echo >> JOURNAL.md
  echo "$(date '+%Y-%m-%d %H:%M') $*" >> JOURNAL.md
}

# subject PREFIX TITLE: a commit subject of at most 72 characters
subject() {
  # count characters, not bytes, even when the loop runs in the C locale
  local LC_ALL=C.UTF-8
  local s="$1: $2" cut
  if (( ${#s} > 72 )); then
    cut=${s:0:70}
    cut=${cut% *}
    # no space in the title to cut at
    (( ${#cut} > ${#1} + 1 && ${#cut} < 70 )) || cut=${s:0:69}
    s=$cut...
  fi
  echo "$s"
}

# commit PREFIX TITLE [BODY]
commit() { git add -A && git commit -qm "$(subject "$1" "$2")" ${3:+-m "$3"}; }

commit_human_edits() { git add -A && { git diff --cached --quiet || commit loop "human edits"; }; }

# set_book_title: copy the Brief's title, if it has one, to the book configuration
# shortcut: only knows a one-line title under a [book] header, use a TOML parser
# if projects write book.title, "title" or a multi-line title
set_book_title() {
  [[ $titled && -f book/book.toml ]] || return 0
  local t
  t=$(field Title)
  t=${t//\\/\\\\}
  t=${t//\"/\\\"}
  T="title = \"$t\"" awk '
    /^[[:space:]]*\[/ { book = /^[[:space:]]*\[[[:space:]]*book[[:space:]]*\]/ }
    book && /^[[:space:]]*title[[:space:]]*=/ { next }
    { print }
    book && !done { print ENVIRON["T"]; done = 1 }
    END { if (!done) print "[book]\n" ENVIRON["T"] }' \
    book/book.toml > book/book.toml.tmp && mv book/book.toml.tmp book/book.toml
}

# repo_url DIR: web address of the repo's origin remote, without credentials;
# nothing if there is none or it isn't one we can safely turn into a link
repo_url() {
  # without this check, git would answer for a repo the tool merely sits in
  [[ -e $1/.git ]] || return 0
  git -C "$1" remote get-url origin 2> /dev/null | sed -nE '
    # a ? or # inside a password: what precedes it would pass for host and path
    /[?#].*@/d
    s|[?#].*||; s|/+$||; s|\.git$||
    s|^(https?)://[^/]*@|\1://|
    s|^(git\+)?ssh://([^/]*@)?([^/:]+)(:[0-9]*)?/|https://\3/|
    s|^git://([^/:]+)(:[0-9]*)?/|https://\1/|
    # GitHub over the https port
    s|^https://ssh\.github\.com/|https://github.com/|
    \|://|! s|^([^/]*@)?([^/:@]+):/*|https://\2/|
    \|^https?://[A-Za-z0-9.-]+(:[0-9]+)?/[A-Za-z0-9._~/%+-]+$| p'
}

# link TEXT URL: a markdown link, or just the text without a URL
link() { if [[ $2 ]]; then echo "[$1]($2)"; else echo "$1"; fi; }

# run_history: a table of the runs that had sessions, from the journal, or nothing
run_history() {
  awk '
    function row() {
      if (!sessions) return
      if (!rows++) print "\n## Run history\n\n| Date | agent-loop version | Sessions | Chapters closed |\n|---|---|---|---|"
      printf "| %s | %s | %d | %d |\n", date, version, sessions, closed
    }
    /^[0-9-]+ [0-9:]+ run started: agent-loop / {
      row(); date = $1; version = $6; sessions = closed = 0; next
    }
    !date || $3 == "[warn]" || / — unknown task type$/ { next }
    $3 ~ /^\[[a-z]+\]/ { sessions++ }
    /^[0-9-]+ [0-9:]+ chapter closed: @/ { closed++ }
    END { row() }' JOURNAL.md
}

# write_introduction: generate the book's Introduction from the Brief and the journal
write_introduction() {
  [[ $titled && -d book/src ]] || return 0
  local url name branch brief_url=
  url=$(repo_url .)
  name=${url:-$PWD}
  name=${name##*/}
  branch=$(git symbolic-ref -q --short HEAD)
  if [[ $url && $branch =~ ^[A-Za-z0-9._/-]+$ ]]; then
    # shortcut: every other host is taken for Gitea or Forgejo, wrong for GitLab
    case $url in
      https://github.com/*) brief_url=$url/blob/$branch/AGENTS.md ;;
      *) brief_url=$url/src/branch/$branch/AGENTS.md ;;
    esac
  fi
  cat > book/src/introduction.md << EOF
# Introduction

**Topic:** $(field Topic)

**Goal:** $(field Goal)

## Notes

- This book is researched and written by $(link agent-loop "$(repo_url "$TOOL")"), an
  autonomous agent loop.
- Its source, research notes and history are in $(link "$name" "$url").
- The questions, scope and style it follows are in $(link AGENTS.md "$brief_url").
EOF
  run_history >> book/src/introduction.md
}

# create_conclusions: add the Conclusions page to a book that has none
create_conclusions() {
  local toc=book/src/SUMMARY.md
  [[ $titled && -f $toc && ! -e $CONCLUSIONS ]] || return 0
  # the human may have one under another path
  if grep -iE '^([-*] +)?\[conclusions?\]' "$toc" | grep -vE '\((\./)?conclusions\.md\)' > /dev/null; then
    echo "notice: SUMMARY.md has its own Conclusions entry, not creating $CONCLUSIONS"
    return
  fi
  cp "$TOOL/template/$CONCLUSIONS" "$CONCLUSIONS"
  grep -qE '\((\./)?conclusions\.md\)' "$toc" && return
  # after the Introduction and its sections, as the same kind of entry, else first
  awk -v intro="$(grep -cE '\((\./)?introduction\.md\)' "$toc")" '
    function add() { print bullet "[Conclusions](conclusions.md)"; found = 0; done = 1 }
    found && !/^[[:space:]]+[^[:space:]]/ { add() }
    { print }
    !found && !done && (intro ? /\((\.\/)?introduction\.md\)/ : NR == 1) {
      if (intro) { bullet = $0; sub(/\[.*/, "", bullet) }
      found = 1
    }
    END { if (found) add() }' "$toc" > "$toc.tmp" && mv "$toc.tmp" "$toc"
}

# owns_conclusions: whether the loop owns the Conclusions page as last committed
owns_conclusions() { [[ $titled && $(git show "HEAD:$CONCLUSIONS" 2> /dev/null) == *"$CONCLUSIONS_MARKER"* ]]; }

# start_run: record the run and its tool version, tell when the version changed
start_run() {
  local version= last
  # without this check, git would describe a repo the tool merely sits in
  [[ -e $TOOL/.git ]] && version=$(git -C "$TOOL" describe --tags --always --dirty 2> /dev/null)
  version=${version:-unknown}
  last=$(sed -nE 's/^[0-9-]+ [0-9:]+ run started: agent-loop (.*)/\1/p' JOURNAL.md | tail -n 1)
  [[ $last && $last != "$version" ]] && echo "notice: agent-loop changed since the last run: $last -> $version"
  journal "run started: agent-loop $version"
  set_book_title
  write_introduction
  create_conclusions
  commit loop "run started: agent-loop $version"
}

# prompt_file TYPE: the project's own prompt if it has one, else the tool's
prompt_file() {
  if [[ -f prompts/$1.md ]]; then echo "prompts/$1.md"; else echo "$TOOL/prompts/$1.md"; fi
}

# chapters MARKER: slugs of the chapters whose marker matches MARKER, a regex
# character (' ' proposed, '>' open, '~' wrapping up, 'x' closed), in file order
chapters() { sed -nE "s/^- \[$1\] ([a-z0-9-]+):.*/\1/p" CHAPTERS.md; }

# question SLUG: the chapter's question
question() { sed -nE "s/^- \[.\] $1: (.*)/\1/p" CHAPTERS.md; }

# set_chapter SLUG MARKER: set the chapter's marker
set_chapter() { sed -i -E "s/^- \[.\] ($1:)/- [$2] \1/" CHAPTERS.md; }

# chapter_tasks SLUG [MARKER]: the chapter's backlog tasks, open ones by default
chapter_tasks() { grep -E "^- \[${2:- }\] \[[a-z]+\] @$1( |\$)" BACKLOG.md; }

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
  for s in $(chapters x); do drop "$s" '[a-z]+'; done
}

# mark TASK STATE: set the marker of the first backlog line equal to TASK
mark() {
  T=$1 S=$2 awk '!done && $0 == ENVIRON["T"] { $0 = "- [" ENVIRON["S"] "]" substr($0, 6); done = 1 } 1' \
    BACKLOG.md > BACKLOG.md.tmp && mv BACKLOG.md.tmp BACKLOG.md
}

# findings_due: whether a chapter closed since the cross-cutting findings were written
findings_due() {
  owns_conclusions && awk '
    /^[0-9-]+ [0-9:]+ chapter closed: @/ { due = 1 }
    /^[0-9-]+ [0-9:]+ conclusions updated$/ { due = 0 }
    END { exit !due }' JOURNAL.md
}

# pick_task: print the next task line, or nothing when the project is Finished
pick_task() {
  local open slugs t s
  open=$(grep -c "$OPEN" BACKLOG.md)
  if grep -q '[^[:space:]]' INBOX.md; then echo "- [ ] [plan] process inbox"; return; fi
  if (( open > MAX_OPEN )); then echo "- [ ] [plan] prune backlog to under $MAX_OPEN open tasks"; return; fi
  if (( $(grep '^- \[ \] ' CHAPTERS.md | grep -vc '(human)$') > MAX_PROPOSED )); then
    echo "- [ ] [plan] prune proposed chapters to at most $MAX_PROPOSED"; return
  fi
  # tasks of no known chapter first: the seed task, book build fixes, strays
  slugs=$(chapters . | paste -sd '|')
  # %none% never matches: slugs are [a-z0-9-]
  t=$(grep "$OPEN" BACKLOG.md | grep -vE "^- \[ \] \[[a-z]+\] @(${slugs:-%none%})( |\$)" | head -n 1)
  [[ $t ]] && { echo "$t"; return; }
  for s in $(chapters '[>~]'); do
    chapter_tasks "$s" > /dev/null || { echo "- [ ] [write] @$s close chapter: $(question "$s")"; return; }
  done
  s=$(chapters ' ' | head -n 1)
  if [[ $s ]] && (( $(chapters '[>~]' | wc -l) < MAX_CHAPTERS )); then
    echo "- [ ] [plan] open chapter @$s: $(question "$s")"; return
  fi
  s=$(chapters '[>~]' | head -n 1)
  [[ $s ]] && { chapter_tasks "$s" | head -n 1; return; }
  [[ ! $findings_blocked ]] && findings_due && echo "$FINDINGS_TASK"
}

# build_prompt: AGENTS.md is left out because maki loads it on its own
build_prompt() {
  cat "$(prompt_file common)" "$(prompt_file "$type")"
  printf '\n## Task\n%s\n' "$task"
  if [[ $closing ]]; then
    printf '\n## Chapter tasks not done\n'
    chapter_tasks "$closing" '[!F-]'
    owns_conclusions && printf '\n## Conclusions page\n%s\n' "$CONCLUSIONS"
  fi
  printf '\n## Chapters\n'
  cat CHAPTERS.md
  printf '\n## Notes index\n'
  cat notes/INDEX.md
  printf '\n## Recent journal\n'
  tail -n 20 JOURNAL.md
}

# keep_conclusions: a session rewriting the loop's page may lose it or its marker
keep_conclusions() {
  owns_conclusions || return 0
  [[ -e $CONCLUSIONS ]] || git checkout HEAD -- "$CONCLUSIONS"
  grep -qF -- "$CONCLUSIONS_MARKER" "$CONCLUSIONS" && return
  printf '\n%s\n' "$CONCLUSIONS_MARKER" >> "$CONCLUSIONS"
  journal "[warn] the Conclusions page lost its marker during a session, put back"
}

# restore_protected LOG: undo session edits to protected files, keeping a diff
restore_protected() {
  local changed f s paths=("${PROTECTED[@]}")
  # closed chapters are frozen, except to fix the book build
  if [[ $msg != *"fix book build"* ]]; then
    for s in $(chapters x); do paths+=("book/src/$s"); done
  fi
  # without the marker, the Conclusions page is the human's
  if [[ $titled ]] && ! owns_conclusions && git cat-file -e "HEAD:$CONCLUSIONS" 2> /dev/null; then
    paths+=("$CONCLUSIONS")
  fi
  changed=$(git status --porcelain -uall -- "${paths[@]}" | cut -c4-)
  [[ -z $changed ]] && return
  while read -r f; do
    if git cat-file -e "HEAD:$f" 2> /dev/null; then
      git diff HEAD -- "$f"
      git checkout HEAD -- "$f"
    else
      git diff --no-index /dev/null "$f"
      rm -f "$f"
    fi
  done <<< "$changed" > "$1.protected.diff"
  journal "[warn] session edited protected files, restored (diff in $1.protected.diff)"
}

# status TEXT: one progress line, cut so it doesn't wrap in a terminal
status() {
  local line="[$n/$MAX_SESSIONS] $1"
  (( ${#line} > 120 )) && line="${line:0:117}..."
  echo "$line"
}

# check_book: queue a review task when the mdbook build breaks
check_book() {
  [[ -f book/book.toml ]] && command -v mdbook > /dev/null || return 0
  local out
  out=$(mdbook build book 2>&1) && return
  echo "- [ ] [review] fix book build: $(grep -m1 -i error <<< "$out" || head -n1 <<< "$out")" >> BACKLOG.md
}

commit_human_edits
start_run

n=0 fails=0 task_fails=0 last_failed=
# set once the findings were blocked: they aren't in the backlog, so they'd be picked forever
findings_blocked=
while (( n++ < MAX_SESSIONS )); do
  [[ -e STOP ]] && { echo "STOP file found, exiting"; break; }
  commit_human_edits

  update_chapters
  task=$(pick_task)
  if [[ -z $task ]] && (( fails > 0 )); then
    echo "nothing left to run, but the last session failed: see JOURNAL.md, then set its task back to [ ]" >&2
    exit 1
  fi
  if [[ -z $task ]]; then
    echo "project finished: every chapter closed, none proposed"
    journal "project finished"
    commit loop "project finished"
    break
  fi
  msg=${task#- \[ \] }
  type=$(sed -E 's/^- \[ \] \[([a-z]+)\].*/\1/' <<< "$task")
  opening= closing=
  [[ $msg =~ ^\[plan\]\ open\ chapter\ @([a-z0-9-]+): ]] && opening=${BASH_REMATCH[1]}
  [[ $msg =~ ^\[write\]\ @([a-z0-9-]+)\ close\ chapter: ]] && closing=${BASH_REMATCH[1]}
  slug=$opening
  [[ $msg =~ ^\[[a-z]+\]\ @([a-z0-9-]+)(\ |$) ]] && slug=${BASH_REMATCH[1]}
  if [[ $slug ]] && grep -q "^- \[.\] $slug:" CHAPTERS.md; then prefix=$slug
  elif [[ $type == plan ]]; then prefix=plan
  else prefix=loop; fi
  # a stray task can name a chapter that doesn't exist
  [[ $prefix == "$closing" ]] || closing=
  # the same line in the backlog is an ordinary task, whoever added it
  findings=
  [[ $task == "$FINDINGS_TASK" ]] && ! grep -qxF -- "$task" BACKLOG.md && findings=1
  desc=$(sed -E 's/^\[[^]]*\] *//; s/^@[a-z0-9-]+( |$)//; s/^open chapter @[a-z0-9-]+:/open chapter:/; s/ *\(refs:[^)]*\)?//' <<< "$msg")
  desc=${desc:-$msg}
  status "tasks: $(grep -c '^- \[x\]' BACKLOG.md) done, $(grep -c "$OPEN" BACKLOG.md) open, $(grep -c '^- \[!\]' BACKLOG.md) blocked | chapters: $(chapters x | wc -l) closed, $(chapters '[>~]' | wc -l) open, $(chapters ' ' | wc -l) proposed | next: $msg"
  if [[ $type == common || ! -f $(prompt_file "$type") ]]; then
    mark "$task" F
    # run_history knows these lines by their ending
    journal "$msg — unknown task type"
    commit "$prefix: Failed" "$desc" "$task"$'\n\nunknown task type'
    continue
  fi

  log=logs/$(date +%Y%m%d-%H%M%S)-$n
  build_prompt > "$log.prompt"
  rm -f REPLY.txt
  before=$(git add -A && git write-tree)
  start=$SECONDS
  timeout "$SESSION_TIMEOUT" "$AGENT_CMD" -p --yolo -m "$MODEL" --max-turns "$MAX_TURNS" \
    < "$log.prompt" > "$log.out" 2> "$log.err"
  rc=$?
  # the summary comes from REPLY.txt: maki's chat output runs all messages together
  title= outcome= replied=1
  if [[ -s REPLY.txt ]]; then
    summary=$(sed 's/^[[:space:]]*//; /^$/d' REPLY.txt | head -n 4)
    if [[ $summary == TITLE:* ]]; then
      read -r title <<< "${summary#TITLE:}"
      summary=$(tail -n +2 <<< "$summary")
    fi
    summary=$(head -n 3 <<< "$summary")
  else
    summary="(no REPLY.txt) $(tail -c 200 "$log.out")"
    replied=
  fi
  [[ -e REPLY.txt ]] && mv REPLY.txt "$log.reply"
  failure=
  if (( rc != 0 )); then
    failure="agent failed (exit $rc, see $log.err)"
  elif [[ ! $replied && $(git add -A && git write-tree) == "$before" ]]; then
    # maki can exit 0 on an API error
    failure="agent failed: no REPLY.txt and no file changed: $(tail -c 200 "$log.out")"
  fi
  keep_conclusions
  restore_protected "$log"

  if [[ $failure ]]; then
    outcome=": Failed" findings=
    fails=$((fails + 1))
    [[ $task == "$last_failed" ]] && task_fails=$((task_fails + 1)) || task_fails=1
    last_failed=$task
    summary=$failure
    if (( task_fails >= 3 )); then mark "$task" F; summary+=", 3rd failure: failed"; fi
  else
    fails=0 task_fails=0 last_failed=
    if grep -q '^BLOCKED' <<< "$summary"; then
      mark "$task" '!'
      outcome=": Blocked"
      [[ $findings ]] && findings_blocked=1
      findings=
    else
      mark "$task" x
    fi
    # the chapter opens whatever the reply: one that found nothing still closes
    [[ $opening ]] && set_chapter "$opening" '>'
    [[ $closing ]] && set_chapter "$closing" x && findings_blocked=
  fi
  [[ $type == write || $type == plan ]] && check_book

  journal "$msg — ${summary//$'\n'/ }"
  [[ $closing && ! $failure ]] && journal "chapter closed: @$closing"
  [[ $findings ]] && journal "conclusions updated"
  write_introduction
  commit "$prefix$outcome" "${title:-$desc}" "$task"$'\n\n'"$summary"
  took=$((SECONDS - start))
  status "finished in $((took / 60))m$(printf '%02d' $((took % 60)))s: ${summary//$'\n'/ }"
  [[ $closing && ! $failure ]] && status "chapter closed: @$closing"
  (( fails >= 5 )) && { echo "5 consecutive agent failures, exiting" >&2; exit 1; }
done
exit 0
