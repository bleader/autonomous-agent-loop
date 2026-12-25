# 02: Runs recorded in the Journal

**What to build:** Each Run leaves a trace of when it started and which Tool version it used, and the human is told when that version changed. This works in every Project, including ones with an older Brief. See "Run start" in the spec.

**Blocked by:** 01

**Status:** ready-for-agent

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [ ] After the startup checks, pending human edits are committed on their own, then `run started: agent-loop <version>` is journaled in one `loop:` commit
- [ ] The version comes from `git describe` with tags, falls back to the commit hash, and ends with `-dirty` for uncommitted Tool changes; it is `unknown` when the Tool isn't a git repo
- [ ] A notice with both versions is printed only when the version differs from the previous Run's; the Run continues
- [ ] `chapter closed: @slug` is journaled when a close succeeds, and not when it fails
- [ ] The new Journal lines don't count toward any Chapter's budget
- [ ] The README and the design document describe the new behaviour
- [ ] The full test suite passes
