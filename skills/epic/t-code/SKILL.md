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

Before changing code, read the code the change touches and follow its existing
patterns. When the change spans several modules or layers, adds or changes a
contract between components (an API, schema, data format, persisted state or
migration), or has more than one plausible approach with real trade-offs,
settle the approach before implementing, unless an agreed `architecture.md`
already settles it, and write it in `code.md`'s `## Summary`: the approach,
what it follows, and the alternative you rejected. That section becomes the
design as built once the work is done. A requirement that proves ambiguous
while you design goes to the human as a question, not into an interpretation.

Implement the settled scope, staging each new file when you create it. Follow
an agreed architecture, and raise meaningful deviations for discussion. Add
regression coverage for changed behavior and run focused checks during
development. Never weaken tests to make the result pass or refactor unrelated
code.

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
dispute it with evidence, citing `file:line` or a test. Record each change or
dispute in `code.md` and discuss each dispute with the human; do not rewrite
the review or declare your own repairs independently accepted. Resumed for new
work, inspect the status, the change and the handovers again first; they may
have moved since your last turn.

When the work is done, check `git -C <worktree> status --untracked-files=all`:
stage any new file that belongs to the change and ask the human about every
other untracked file. Then run the full verification as the contract describes.
Update `code.md` with the scope completed, key decisions, changed files, the
contract's `Verified:` line for each full verification run but the baseline,
each repair's change or dispute when applicable, deviations and outstanding
work. Keep human decisions distinguishable from your proposals.

Open `code.md` with a section headed `## Summary` for whoever triages the
review findings: at most one page on the design as built, giving the approach,
the key decisions and trade-offs, any deviation from `architecture.md` when one
exists, the main components and contracts touched, and the risks and known
limitations. Leave out file-by-file detail. Update it when a repair changes any
of these. Report the handovers and stop; do not invoke t-review, commit, or
t-ship.

Delegated by t-epic, return each dispute as a question with its evidence.
