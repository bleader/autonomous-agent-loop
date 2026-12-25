# 04: Generated Introduction

**What to build:** A reader opening the book sees its topic, its goal, and links to the Tool, the Project's repo and its Brief. The loop generates the page from the Brief, with no Session involved. See "Introduction" in the spec; the run history is ticket 05.

**Blocked by:** 03

**Status:** resolved

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [x] The Introduction has the topic, the goal and the links, and follows Brief changes at the next Run
- [x] SSH and https remotes both give https links, without a trailing `.git`
- [x] User names, passwords and tokens in a remote URL never reach the book
- [x] A repo without a remote is named without a link
- [x] The Brief link uses GitHub's form for github.com and the Gitea/Forgejo form for other hosts
- [x] Session edits to the Introduction are restored, with a saved diff and a Journal warning
- [x] Without a title field, the Introduction is neither changed nor protected
- [x] The README and the design document describe the new behaviour
- [x] The full test suite passes
