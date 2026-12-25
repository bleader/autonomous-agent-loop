# 05: Run history in the Introduction

**What to build:** An author can see at the end of the Introduction what each Run did and with which Tool version, so they know where to pick up. See "Introduction" in the spec.

**Blocked by:** 04

**Status:** ready-for-agent

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [ ] The Introduction ends with a table with one row per Run: date, Tool version, Sessions run, Chapters closed
- [ ] The table is computed from the Journal only; `[warn]` lines don't count as Sessions
- [ ] Runs with no Session are omitted
- [ ] The table is current in the last commit however the Run stops (Finished, `STOP`, `MAX_SESSIONS`, repeated failures), with no extra commit at the end
- [ ] A Journal with Sessions from before this feature is handled: they appear in no row and cause no error
- [ ] The README and the design document describe the new behaviour
- [ ] The full test suite passes
