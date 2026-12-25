# 09: Check on a real Project

**What to build:** Confirm with the local model, on the research machine, what the fake agent can't test: that the prompts give readable output on a real Project. Use a new Project whose Brief was written with the guide, and run it until at least two Chapters close.

**Blocked by:** 01, 02, 03, 04, 05, 06, 07, 08

**Status:** ready-for-human

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`.

- [ ] Commit titles describe what each Session did, and few fall back to the Task description
- [ ] The book has the Brief's title, and its Introduction links work
- [ ] The run history matches the Runs made
- [ ] Each Closed Chapter has one Conclusions entry that matches its answer and keeps its confidence words
- [ ] The cross-cutting findings add no new claims (needs the Project to run out of work)
- [ ] `mdbook build book` succeeds
- [ ] An older Project without a title field still runs, with a warning
