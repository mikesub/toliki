---
name: t-review
description: Independently review a local epic's complete code change against its spec, or check a repair or rebase against an earlier review, writing findings in .epics/title/review.md without fixing code.
---

Read the [shared contract](EPIC-CONTRACT.md). Review only in a fresh session, or
a fresh subagent that does not inherit another conversation, that has not run
t-architect or t-code for this epic and was not launched by one. Otherwise
stop without writing `review.md` and ask the human to open one.

Locate the epic's worktree and compute the base and the change key before
reading, saving the diff you review as `reviewed-<fingerprint>.diff` as the
contract describes. Read `spec.md`. Do not read `architecture.md`, `code.md`,
`ship.md`, `epic-log.md`, builder reports, the builder conversation or epic
commit messages. Read the project's own instructions and source as needed.

A full review, the default mode, covers the whole change (`git -C <worktree>
diff <base>`: committed, staged and unstaged edits plus staged new files). Also
check `git -C <worktree> status --untracked-files=all` for untracked files that
look like part of the change but are not staged, and report them. Establish
behavior from code, including what removed code used to provide. Assess
requirements coverage, bugs, regressions, error handling, security, and whether
tests prove the claimed behavior. Report concrete defects that matter; avoid
style findings and speculative hardening.

When `spec.md`'s `Walk-through:` line names a way, start the app from the
worktree as it says and exercise each requirement whose behavior shows in the
UI in a real browser, as a user would, then stop the app; with `Walk-through:
none`, tests and code are the evidence, as they are for a spec written before
that line existed. Ask the human when you need them, for example to log in. A requirement you could not exercise, because you cannot
drive a browser or the app does not start, is `unproven` with a major finding
saying why, never `met`.

A repair check or rebase check starts from the `From:` key in its brief, which
must be the change key of the last round in `review.md`, on its `Change key:`
line, and both that round's saved diff and yours must hash to their keys;
otherwise stop and report the mismatch. Read your earlier rounds and the delta:
`git diff --no-index` of the `From:` round's saved diff and yours. Judge from
current code, never from your memory of earlier rounds or a builder's account:

- In a repair check, judge each finding named in the brief as `resolved` or
  still `open`, one the walk-through found from the running app, not from code
  alone.
- In a rebase check, also read what main changed since the `From:` round's
  `Base:` in the files the change touches, `git -C <worktree> diff <that base>
  main -- <files>` with the files from `git -C <worktree> diff --name-only
  <base>`, and judge how the two interact.
- List every other open finding as carried when the delta does not touch its
  file; otherwise judge it again under the same ID.
- Report new defects only inside the delta, and a blocker you notice outside
  it as a finding marked outside the delta. Do not widen the check into
  another full review.

Run the tests that exercise the change yourself; do not rely on the coder's
account. They are not the full verification and never make the change green;
the full verification is t-ship's gate. Never edit code, tests, the index or
Git history.

Write only `review.md` and your saved diff. Append one round per review and
keep earlier rounds. Open the round with the contract's round lines: its number
and mode, for a check the `From:` key from your brief, the base commit, and the
change key you computed before reading. Follow with a brief scope statement,
the tests you ran and their results, and a finding line for each finding,
`open` unless a check resolves or carries it, with an ID (R1, R2, …) that later
rounds keep for the same defect. Rate each finding:

- blocker: an unmet requirement, data loss, a security hole or a broken main
  path;
- major: a real defect on a plausible path, or required behavior that neither
  a test nor the walk-through proves;
- minor: a contained defect on an unlikely path.

Follow each finding line with the triggering condition and consequence, and a
concrete fix or test that would expose it. Report each unmet requirement as a
blocker finding, and list verification gaps explicitly. If there are no
qualifying defects, say so; a failing test must still be disclosed. End a full
review with the contract's `Requirement` line for each numbered requirement,
citing what you saw where you exercised it; for a spec written before
requirements were numbered, give one for each requirement you identify, citing
its words in place of `<n>`.

Recompute the change key after writing. If it changed, tell the human the
review does not apply to the current code; never replace the recorded key.
Present the findings for discussion and stop. Do not implement findings or
launch another skill.
