# 01: Readable commits

**What to build:** `git log --oneline` in a Project is readable. Every commit the loop makes has a subject `<prefix>: <title>` of at most 72 characters, and a body holding the full Task line and the Session's summary. The Session gives the title in a `TITLE:` line, the first line of `REPLY.txt`; without one, the loop uses the Task description. See "Commits" in the spec.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [ ] The prefix is the Chapter's slug when the Task has one (opening and closing included), `plan` for other plan Tasks, `loop` for everything else, including `human edits` and `project finished`
- [ ] No subject exceeds 72 characters; longer ones are cut at a word boundary with `...`, never inside a multi-byte character
- [ ] The title comes from the `TITLE:` line, which appears in neither the Journal nor the summary; `BLOCKED:` after a title still marks the Task Blocked
- [ ] Without a title, the subject is the Task description without marker, type, slug and refs
- [ ] Failed Sessions show `Failed:` and blocked ones `Blocked:` in the subject
- [ ] The body has the full Task line and the summary
- [ ] Journal lines still hold the full Task, and Chapter budgets count as before
- [ ] The common prompt explains the `TITLE:` line
- [ ] The README and the design document describe the new behaviour
- [ ] The full test suite passes
