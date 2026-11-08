# Project goal

Research and write a book: **how to run an autonomous, continuous agent loop
with small models and short sessions.**

The starting point is the agent-loop tool that runs this very project: a
shell loop (loop.sh) that runs one short agent session per task and keeps
state in files (backlog, notes, journal) instead of in the model's context.
The book explains how and why such a loop works, and how to make it work
well with small local models.

The tool's source is in ~/agent-loop (loop.sh, prompts/, template/,
docs/superpowers/specs/). Read it to describe the loop accurately; never
edit anything there.

## Questions to cover

- Why short sessions: context limits of small models, drift in long sessions.
- Keeping state in files: backlogs, notes, journals, indexes. What works.
- Task design: sizing tasks so a small model can finish one per session.
- Prompt design for small models: narrow, typed prompts.
- Keeping a human in the loop without blocking it.
- Failure modes (loops, drift, runaway backlogs, broken output) and guards.
- Prior art: Ralph loops, agent harnesses, similar projects, and how they
  compare.
- Choosing and running local models for this.

## Audience and style

- Developers comfortable with the shell and git, new to agent loops.
- Plain, direct English. Short paragraphs, concrete examples, no hype.
- Every factual claim links to its source.

## Output

An mdbook in book/. book/src/SUMMARY.md is the table of contents.
