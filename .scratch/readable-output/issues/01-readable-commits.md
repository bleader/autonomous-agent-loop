# 01: Readable commits

**What to build:** `git log --oneline` in a Project is readable. Every commit the loop makes has a subject `<prefix>: <title>` of at most 72 characters, and a body holding the full Task line and the Session's summary. The Session gives the title in a `TITLE:` line, the first line of `REPLY.txt`; without one, the loop uses the Task description. See "Commits" in the spec.

**Blocked by:** None (can start immediately)

**Status:** resolved

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [x] The prefix is the Chapter's slug when the Task has one (opening and closing included), `plan` for other plan Tasks, `loop` for everything else, including `human edits` and `project finished`
- [x] No subject exceeds 72 characters; longer ones are cut at a word boundary with `...`, never inside a multi-byte character
- [x] The title comes from the `TITLE:` line, which appears in neither the Journal nor the summary; `BLOCKED:` after a title still marks the Task Blocked
- [x] Without a title, the subject is the Task description without marker, type, slug and refs
- [x] Failed Sessions show `Failed:` and blocked ones `Blocked:` in the subject
- [x] The body has the full Task line and the summary
- [x] Journal lines still hold the full Task, and Chapter budgets count as before
- [x] The common prompt explains the `TITLE:` line
- [x] The README and the design document describe the new behaviour
- [x] The full test suite passes
