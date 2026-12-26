#!/usr/bin/env bash
# Fake agent for tests: behaviour is chosen by keywords in the task line.
echo "$*" >> logs/fake-args.log
task=$(sed -n '/^## Task$/{n;p;q}')
# chat output like maki's: messages run together, mentions BLOCKED in passing
exec 3>&1 > REPLY.txt
printf 'Let me check the backlog. I must write BLOCKED if stuck.' >&3
case $task in
  *"process inbox"*) : > INBOX.md; echo "inbox processed" ;;
  *"prune backlog"*) sed -i '/^- \[ \]/d' BACKLOG.md; echo "pruned" ;;
  *"overlong title"*) echo "TITLE: Compare how agents keep notes in plain files with how others use a database"; echo "ok" ;;
  *"titled block"*) printf '    TITLE: Look for sources\nBLOCKED: no sources\n' ;;
  *"titled"*) printf 'TITLE:  Compare the two  \n\nline one\nline two\nline three\nline four\n' ;;
  *"empty title"*) printf 'TITLE:\nline one\n' ;;
  *"block me"*) echo "BLOCKED: no sources" ;;
  *crash*) echo "boom" >&2; exit 1 ;;
  *"ask to stop"*) touch STOP; echo "stopping" ;;
  *"cross-cutting findings"*)
    [[ -e logs/crash ]] && exit 1
    [[ -e logs/new-chapter ]] && rm logs/new-chapter && echo "- [>] b: qb" >> CHAPTERS.md
    [[ -e logs/blocked ]] && echo "BLOCKED: no idea"
    echo "findings written" ;;
  *"touch conclusions"*) echo hacked >> book/src/conclusions.md; echo "edited" ;;
  *"rewrite conclusions"*) echo rewritten > book/src/conclusions.md; echo "edited" ;;
  *"delete conclusions"*) rm book/src/conclusions.md; echo "edited" ;;
  *"touch introduction"*) echo hacked >> book/src/introduction.md; echo "edited" ;;
  *"touch protected"*) echo hacked >> AGENTS.md; echo "edited" ;;
  *"override prompt"*) mkdir -p prompts; echo sneaky > prompts/review.md; echo "edited" ;;
  *"api error"*) printf 'API error (400): token expired' >&3; rm REPLY.txt ;;
  *"no reply"*) echo "a note" > notes/new.md ;;
  *"add followup"*) echo "- [ ] [write] followup task" >> BACKLOG.md; echo "added" ;;
  *"open chapter"*)
    slug=$(sed -nE 's/.*@([a-z0-9-]+).*/\1/p' <<< "$task")
    echo "- [ ] [research] @$slug look into it" >> BACKLOG.md; echo "opened" ;;
  *"more research"*) echo "- [ ] [research] @a later" >> BACKLOG.md; echo "added" ;;
  *"touch closed chapter"*) echo hacked >> book/src/a/index.md; echo "edited" ;;
  *) printf 'line one\n\nline two\nline three\nline four\n' ;;
esac
