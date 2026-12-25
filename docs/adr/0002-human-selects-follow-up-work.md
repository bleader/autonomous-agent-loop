# The human selects follow-up work, the loop never starts it

Closed Chapters leave long lists of Open Questions, and a Project stops with most of them unanswered. We keep it that way on purpose: the loop gathers Open Questions in one file, and works on one only after the human selects it, either for an Improvement Pass in the same Project or for a Follow-up Project. Every answer raises new questions, so a loop that pursued them on its own would never converge, which is the problem ADR 0001 solved. Not all of them are worth the Sessions either, and only the human knows which are.

## Considered Options

- **An automatic pass over all Open Questions once every Chapter is closed**: rejected because open-ended work was tried and never converged.
- **Letting the model rank or pick questions**: rejected because a small model's ranking looks more reliable than it is. Each question says what its answer would change, and the human judges.
- **Reopening a whole Chapter to improve it**: still possible, but it pursues everything the Chapter left open rather than what matters.

## Consequences

- A Finished Project can hold many Open Questions, and that is expected.
- An Improvement Pass is bounded by the questions selected: it adds newly found questions to the list unselected.
- A Chapter with more selected questions than its budget can hold is a sign that a Follow-up Project fits better.
