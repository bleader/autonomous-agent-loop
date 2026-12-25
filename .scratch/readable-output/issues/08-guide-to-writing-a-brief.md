# 08: Guide to writing a Brief

**What to build:** A person can write a good Brief by following one document, and an agent given the same document and a discussion can draft one. It is a plain document in the Tool, not a skill. See "Documents and prompts" in the spec.

**Blocked by:** 03

**Status:** ready-for-agent

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [ ] It explains every part of the Brief in the order of the template, and which parts are required
- [ ] It shows good and bad examples of a goal, a scope and a question with its "Answered when"
- [ ] It explains that each question becomes a Chapter, and what makes one too broad for a Chapter's budget
- [ ] It limits "What is already known" to 20 lines, because the Brief is loaded in every Session
- [ ] It tells an agent what to ask or flag when the discussion leaves a part open, instead of inventing it
- [ ] It ends with a checklist
- [ ] The README and the template point to it, and the loop still refuses an unedited template
- [ ] A fresh agent given only the guide and a short discussion drafts a Brief that passes the startup checks
- [ ] The full test suite passes
