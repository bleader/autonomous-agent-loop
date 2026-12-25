# 06: Conclusions entry for each Closed Chapter

**What to build:** The book has a Conclusions page that gains a condensed answer each time a Chapter closes, so it is useful even if the Project is never Finished. See "Conclusions" in the spec; the cross-cutting findings are ticket 07.

**Blocked by:** 03

**Status:** ready-for-agent

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [ ] A new Project has the page, with its hidden marker, right after the Introduction in the table of contents, and the book builds
- [ ] In an opted-in Project without the page, the loop creates it and its table of contents entry at Run start
- [ ] The `close chapter` Session is told to write or replace its Chapter's entry, with the confidence words kept, no new research, and the Chapter link on its own line under the heading
- [ ] No extra Session is used for an entry
- [ ] A page without the marker is never changed: Session edits to it are restored, and closing Sessions aren't asked for an entry
- [ ] Without a title field, no page is created
- [ ] The README and the design document describe the new behaviour
- [ ] The full test suite passes
