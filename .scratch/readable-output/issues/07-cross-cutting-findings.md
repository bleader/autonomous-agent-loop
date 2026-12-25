# 07: Cross-cutting findings in the Conclusions

**What to build:** Once no other work is left, one Session writes the findings that cut across Chapters at the top of the Conclusions, and then the Project is Finished. See "Conclusions" in the spec, and ADR 0001: the loop decides when, never the model.

**Blocked by:** 06

**Status:** resolved

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [x] With nothing else to pick and a Chapter closed since the last `conclusions updated` Journal line, the cross-cutting Session runs, then the Project is Finished
- [x] `conclusions updated` is journaled only when that Session succeeds
- [x] Restarting a Finished Project doesn't run it again; closing another Chapter does
- [x] It never runs when the page is missing or has no marker
- [x] The prompt limits the Session to the cross-cutting part, drawn from the Chapters' opening pages, with no research
- [x] Its commit subject starts with `loop:`
- [x] The README and the design document describe the new behaviour
- [x] The full test suite passes
