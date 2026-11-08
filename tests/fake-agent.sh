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
  *"override prompt"*) mkdir -p prompts; echo sneaky > prompts/review.md; echo "edited" ;;
  *"add followup"*) echo "- [ ] [write] followup task" >> BACKLOG.md; echo "added" ;;
  *) printf 'line one\n\nline two\nline three\nline four\n' ;;
esac
