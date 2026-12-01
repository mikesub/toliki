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
documents; copy ignored local settings such as `.env` as `spec.md` records,
otherwise decide as the contract describes for a choice. Before your first
change to this epic, run the full verification as a baseline (its fingerprint is
the empty hash, never a change key); report any failure and agree with the human
how to proceed, unless `spec.md` records that failure as this epic's to fix.

Before changing code, read the code the change touches and follow its existing
patterns. Start from the pointers in `spec.md`'s code map when it has one, but
check each against the code, since it may be stale. When the change spans
several modules or layers, adds or changes a contract between components (an
API, schema, data format, persisted state or migration), or has more than one
plausible approach with real trade-offs, settle the approach before
implementing, unless an agreed `architecture.md` already settles it, and write
it in `code.md`'s `## Summary`: the approach, what it follows, and the
alternative you rejected. That section becomes the design as built once the
work is done. A requirement that proves ambiguous while you design goes to the
human as a question, not into an interpretation.

Implement the settled scope, staging each new file when you create it. Follow an
agreed architecture, and raise meaningful deviations for discussion. Add
regression coverage for changed behavior and run focused checks during
development. Do not build or test for a case the statement of real use in
`spec.md` excludes; one you notice goes into the summary as a known limitation.
Never weaken tests to make the result pass or refactor unrelated code.

If the user authorizes parallel coders, give them independent units with
exclusive file ownership and complete briefs. Wait for every coder to finish
before full verification. You run the full verification command yourself; a
subagent's report is not that evidence.

Repair failures within the requested scope and verify again. After two
unsuccessful repair attempts against the same failure, report the evidence and
diagnosis for the human to decide. Do not turn a failed check into an accepted
baseline or a completed handover.

For a review repair, read `review.md` and take each finding selected to fix:
change the code, or, when the finding is wrong, leave the code unchanged and
dispute it with evidence, citing `file:line` or a test, or the statement of real
use when it excludes the finding's trigger. Record each change or dispute in
`code.md` and discuss each dispute with the human; do not rewrite the review or
declare your own repairs independently accepted. Resumed for new work, inspect
the status, the change and the handovers again first; they may have moved since
your last turn.

When the work is done, and before the final full verification, show every
numbered requirement in `spec.md` by the evidence the contract gives its kind.
Show behavior by a test that runs the code and fails when the behavior breaks,
faking an external system as the project's tests do; name a live check only for
a requirement one in `spec.md` names whose behavior shows only in the deployed
app, and code at `file:line` only for one that describes no runtime behavior:
the reviewer rates required behavior that no test proves and no live check
names as a major. Show appearance, a fixed look, wording or layout, by a test
that renders it where the project's tests render, and otherwise by the live
check that names it or the code at `file:line`; show a removal by the diff,
citing the `file:line` it left, with no test that it stays gone. Never write a
test that reads source text, or that repeats a constant, a string or a prompt's
wording, unless the spec asks for that value to be pinned: it counts for
nothing, and the reviewer reports it. Then re-read your own change, `git -C <worktree> diff
<base>`, against the numbered requirements.

Next, check `git -C <worktree> status --untracked-files=all`: stage any new file
that belongs to the change and ask the human about every other untracked file.
Then run the full verification as the contract describes. Update `code.md` with
the scope completed, key decisions, changed files, the test, live check or
`file:line` that shows each numbered requirement, the contract's `Verified:`
line for each full verification run but the baseline, each repair's change or
dispute when applicable, deviations and outstanding work. Keep human decisions
distinguishable from your proposals and from the answers you took on your
recommendation.

Open `code.md` with a section headed `## Summary` for whoever triages the
review findings: at most one page on the design as built, giving the approach,
the key decisions and trade-offs, any deviation from `architecture.md` when one
exists, the main components and contracts touched, and the risks and known
limitations. Leave out file-by-file detail. Update it when a repair changes any
of these. Report the handovers and stop; do not invoke t-review, commit, or
t-ship.

Delegated by t-epic, return each dispute as a question with its evidence. Skip
your own baseline only when the last `Baseline:` line in `epic-log.md` shows
`exit 0`, the full verification command, and a `base` equal to the current `git
-C <worktree> merge-base main HEAD`; with no such line, a different base or
command, or a non-zero exit, run the baseline yourself while no change exists.
Take your own recommended answer elsewhere as the contract describes, and stop
and return the question unanswered on a red baseline that `spec.md` does not
record as this epic's to fix, after two unsuccessful repair attempts against the
same failure, on a requirement that proves ambiguous, and on each dispute.
