---
name: t-code
description: Implement a local epic spec or repair selected review findings in its isolated worktree, run project verification, and write .epics/title/code.md without committing or shipping.
---

Read the [shared contract](EPIC-CONTRACT.md). Locate the epic's worktree; read
`spec.md`, applicable project instructions, and `architecture.md` when present.
A user invoking t-code authorizes implementation of the settled scope; a
separate architecture document is optional. Resolve material open decisions
before dependent work, while continuing independent work when useful.

Inspect `git -C <worktree> status`, the change and the handovers to resume
without overwriting existing work. Install dependencies as the project
documents; ask before copying ignored local settings such as `.env`, unless
`spec.md` records that decision. Before your first change to this epic, run the
full verification as a baseline (its fingerprint is the empty hash, never a
change key); report any failure and agree with the human how to proceed.

Implement the requested scope directly, staging each new file when you create
it. Follow an agreed architecture, and raise meaningful deviations for
discussion; under t-epic the architect decided it alone, so decide a deviation
yourself and record why. Add regression coverage for changed behavior and run
focused checks during development. Never weaken tests to make the result pass
or refactor unrelated code.

If the user authorizes parallel coders, give them independent units with
exclusive file ownership and complete briefs. Wait for every coder to finish
before full verification. You run the full verification command yourself; a
subagent's report is not that evidence.

Repair failures within the requested scope and verify again. After two
unsuccessful repair attempts against the same failure, report the evidence and
diagnosis for the human to decide. Do not turn a failed check into an accepted
baseline or a completed handover.

Asked to reply to a review, read `review.md` and answer each open finding with
agree or dispute, citing `file:line` or a test as evidence. Record the replies
in `code.md` and change nothing else. For review repairs, read `review.md` and
implement the findings selected by the human. Record each finding's change or
evidence for a dispute; do not rewrite the review or declare your own repairs
independently accepted. Resumed for new work, inspect the status, the change
and the handovers again first; they may have moved since your last turn.

When the work is done, check `git -C <worktree> status --untracked-files=all`:
stage any new file that belongs to the change and ask the human about every
other untracked file. Then run the full verification as the contract describes.
Update `code.md` with the scope completed, key decisions, changed files, the
verification command, its exit status, the change key, repair dispositions when
applicable, deviations and outstanding work. Keep human decisions
distinguishable from your proposals.

Write `summary.md` for the human who judges review findings: at most one page
on the design as built, giving the approach, the key decisions and trade-offs
(the architect's included, and any deviation from `architecture.md`), the main
components and contracts touched, and the risks and known limitations. Leave
out file-by-file detail. Update it when a repair changes any of these.
Delegated by t-epic, do not write the file: put the summary's full text in
your final report each time you would write or update it, and t-epic saves it.
Report the handovers and stop; do not invoke t-review, commit, or t-ship.
