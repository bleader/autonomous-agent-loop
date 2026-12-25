# Project goal

Title: Agent Loops with Small Models
Topic: how to run an autonomous, continuous agent loop with small models and short sessions
Goal: Let developers understand why such a loop works, and run one that works well on their own hardware.

Research and write a book on this topic.

Today most agent loops assume a large hosted model and one long session that
keeps everything in context. Small local models can't do that: their context
is short and they drift. The starting point is the agent-loop tool that runs
this very project: a shell loop (loop.sh) that runs one short agent session
per task and keeps state in files (backlog, notes, journal) instead of in the
model's context. The book explains how and why such a loop works, and how to
make it work well with small local models, for developers who want to run
one on their own hardware.

The tool's source is in ~/agent-loop (loop.sh, prompts/, template/,
docs/superpowers/specs/). Read it to describe the loop accurately; never
edit anything there.

## Scope

- Subject: loops that run an LLM agent unattended for many sessions on one
  goal, and how they keep state, size tasks and recover from failures.
- Context: small models (roughly 7B to 70B parameters) running locally,
  sessions of minutes rather than hours, 2023 onwards.
- Out of scope: training or fine-tuning models, multi-agent chat
  frameworks, hosted agent products' internals, benchmarks of model quality
  in general.
- Sources: the tool's own source, official docs, papers, source code of
  similar projects, their authors' own posts. English.

## Questions to cover

- Why short sessions instead of one long one? Answered when the chapter
  names the limits of small models that short sessions work around, with
  evidence for each.
- How should state be kept in files between sessions? Answered when the
  chapter compares backlogs, notes, journals and indexes, and says which
  worked and why.
- How small should a task be for a small model? Answered when the chapter
  gives sizing rules and examples of tasks that fit one session and tasks
  that don't.
- How should prompts be written for small models? Answered when the chapter
  shows narrow, typed prompts and what they prevent compared with one
  general prompt.
- How can a human steer the loop without blocking it? Answered when the
  chapter describes at least two ways to intervene and what each costs.
- How do such loops fail, and what guards against it? Answered when the
  chapter lists the failure modes (loops, drift, runaway backlogs, broken
  output) with a guard for each.
- How does this compare with prior art? Answered when the chapter compares
  Ralph loops, agent harnesses and similar projects on the same criteria.
- Which local models suit this, and how should they run? Answered when the
  chapter recommends models and settings, with the trade-offs behind them.

## Audience and style

- Readers: developers comfortable with the shell and git, new to agent
  loops.
- Kind of book: explanation, with short how-to passages where a reader
  must set something up.
- Each section opens with its answer in one or two sentences, then the
  reasons, then the evidence.
- Sentences under 25 words, one idea each, active voice.
- One term per concept: define it on first use, then don't vary it. Use
  the tool's own terms (session, task, chapter, backlog).
- Concrete examples over abstractions: real commands, real file excerpts.
  No hype, no filler.
- Every factual claim links to its source. Judgments carry a confidence
  word (see the prompts' evidence rules).

## Output

An mdbook in book/. book/src/SUMMARY.md is the table of contents.
