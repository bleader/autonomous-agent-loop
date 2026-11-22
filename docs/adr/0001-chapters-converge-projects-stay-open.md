# Chapters converge, Projects stay open-ended

Research by small-model Sessions fans out without end: every research, write and review Task can queue more, so the backlog only grows and nothing ever reaches a reviewable state. We still want a loop that keeps running, so instead of making the Project converge we make each Chapter converge: one Chapter answers one question, only a few are open at a time, each has a session budget after which it wraps up (no new research) and closes, and a Closed Chapter is frozen for the agent. New directions become Proposed Chapters in a capped queue rather than new work in the backlog.

## Considered Options

- **Coverage of the Brief's questions defines a Finished Project**: rejected because the agent must stay free to open new directions, which makes coverage a moving target.
- **The model judges when the book covers the goal**: this was the original design and never once said DONE; a small model asked to find gaps always finds some.

## Consequences

- A Project may never be Finished, and that is expected; the human reviews Closed Chapters as they appear.
- Budgets and caps are deterministic loop rules, not model judgment, so a weak model cannot keep a Chapter open forever.
