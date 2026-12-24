---
name: t-spec
description: Discuss and refine a local feature specification with the human, saving the handover in .epics/title/spec.md for separate architecture, coding, and review sessions. Does not file GitHub issues.
---

Read the [shared contract](EPIC-CONTRACT.md) before acting. This is the first
skill of the local epic workflow; the user chooses every later phase.

Understand the problem and intended scope. Inspect the relevant existing code
read-only so requirements describe real behavior and constraints. Settle
unresolved requirements as the contract describes: take your recommended answer
to each and write it at the top of `spec.md` in a short list of assumptions,
numbered `A1`, `A2` and so on apart from the requirements, each one line giving
the question and the answer taken. An answer that settles behavior is also
written into the numbered requirements, so the review owes it a `Requirement`
line; its assumption line then only records that it was taken on your
recommendation and cites that requirement, as `requirement <n>`. Ask only the
questions with no favoured option, those the contract keeps for the human, and
whatever the human's request marks as theirs to settle; use decisions already
made instead of asking for them again. Keep the scope of ordinary features small
and separate requirements from implementation design.

Choose a filesystem title on your recommendation when the request does not make
one clear, and list it with the assumptions. Create the epic's worktree and
excluded handover directory from main as the contract describes, or locate an
existing one to resume. Write in that worktree's handover directory, even when
this discussion is happening in a session opened in main.

Write or refine `spec.md` with the goal, observable requirements, acceptance
criteria, relevant constraints, non-goals, accepted trade-offs, and
clarifications. Number the requirements and acceptance criteria in one
sequence, a numbered list being enough, so later phases cite them by number.
Once the spec is handed over, a number is never reused or renumbered: a later
change adds numbers or marks one withdrawn. Include unresolved questions
explicitly; do not portray a proposal as agreement. Keep enough context for a
fresh reader to implement and review without this conversation. Do not repeat
the project's standing instructions. If the project does not name exactly one
full verification command, agree it with the human and record it in `spec.md`.

Add a section headed `## Live checks` for whoever runs them after deploy with
nothing but that section, drafted like the assumptions and approved with the
spec; after approval they change only as the spec does. Open it with the
contract's `Live environment:` line, staging when the project has one and
otherwise production, pointing at the project's instructions when they say where
it is and how a finished deploy shows; when neither they nor the request says,
ask the human, since only they know. Give each check as the contract's `L<k>:`
line followed by its steps as a user performs them, where to start and what to
do, and the result one can see, in the user's terms for someone who has seen
neither the code nor this conversation. When nothing in the change shows in a
UI, the section is the contract's `Live checks: none`.

A live check may look: load pages, search, read what is shown. It may act only
when the action reaches nothing outside the app, no other person and no external
system: no notification, message or email, no payment, no webhook, no
third-party workflow. Read the code the action runs through to see what it
triggers. The check's own last steps undo what it changes inside the app when a
straightforward undo exists, and it names any data it leaves behind; in
production it uses only the account and data it names. Leave out every other
action, and any action you cannot tell reaches no one outside the app, rather
than guess, and say so: list each requirement left out as the contract's `Not
checked live:` line, so the human approves the omission with the spec.

Add a short section headed `## Real use` stating who uses the feature and at
what scale, where its inputs come from and which are trusted, whether anything
runs concurrently, and what stored data must not be lost. For stored data the
change starts to act on, or lets someone new write, name who can write it, as
the access rules and the code show, instead of calling it trusted. Draft the
section from the request and the code, taking what they do not state as
assumptions; the human approves it with the spec. Name there each real system
the change starts to use or uses in a new way, such as a database right, a
vendor's API or a sandbox, and what was tried against it, since how it behaves
is a fact to check and not to assume. Each requirement that depends on one needs a test that runs against it,
a live check, or a `Not checked live:` line, which is owed even when the section
is `Live checks: none`. Where the project's own instructions already state
this, point to them and add only what this change adds. Add a short section
headed `## Code map` with pointers to the existing code the change will meet,
its entry points and existing patterns, each as `file:line` with one line on
what is there: facts about existing code only, never a design or a proposed
change, and a handful of pointers, not a tour.

Present the result for the human to inspect and discuss, pointing them at the
assumptions to strike or change; rewrite an assumption the human changes as
their decision. Apply requested refinements to `spec.md`. Report the spec and
worktree paths and any remaining decisions. Do not design, implement, or invoke
another skill. The human can open that worktree in a new agent session for
t-architect or t-code when ready.

Run within t-epic's session, hold no discussion: take t-epic's request as the
human's and ask nothing. Write each question you would have asked, one with no
favoured option or one that stays the human's, into `spec.md` as an open
question with your recommended answer when you have one, and state each one-way
door t-epic lists that the change includes. Do not present the result: return to
t-epic's approval step, which puts the spec and its open questions to its caller
and chooses every later phase.
