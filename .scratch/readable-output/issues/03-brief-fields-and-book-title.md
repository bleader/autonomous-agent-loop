# 03: Brief fields and book title

**What to build:** The Brief starts with `Title:`, `Topic:` and `Goal:` fields, and the book carries that title instead of "Research". A Brief with no title field still runs, with a warning. See "Brief" and "Run start" in the spec.

**Blocked by:** 02

**Status:** resolved

Spec: `.scratch/readable-output/spec.md`. Terms: `GLOSSARY.md`. Tests go through the one seam: `tests/test_loop.sh` with the fake agent, checking only what a human could see (files, commits, output, prompts, exit status).

- [x] The template and the example Brief start with the three fields; the template has an optional "What is already known" section
- [x] At Run start the title is copied to the book configuration, within the Run start commit; other settings are kept
- [x] Titles with quotes, ampersands, slashes and backslashes give a valid configuration with the exact title
- [x] With a title field present, each missing, empty or placeholder field is refused with exit 1 and named
- [x] Without a title field, a warning is printed, the Run continues and the book title is unchanged
- [x] An unedited template is still refused
- [x] A Project without a book configuration still runs, and none is created
- [x] The README and the design document describe the new behaviour
- [x] The full test suite passes
