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
contract describes. Read `spec.md`. When it has no numbered requirements, no
statement of real use or no live checks section, stop without writing a round
and say what is missing. Do not read `architecture.md`, `code.md`, `ship.md`,
`epic-log.md`, builder reports, the builder conversation or epic commit
messages. Read the project's own instructions and source as needed.

A full review, the default mode, covers the whole change (`git -C <worktree>
diff <base>`: committed, staged and unstaged edits plus staged new files). Also
check `git -C <worktree> status --untracked-files=all` for untracked files that
look like part of the change but are not staged, and report them. Establish
behavior from code, including what removed code used to provide. Assess
requirements coverage, bugs, regressions, error handling, security, and whether
tests prove the claimed behavior. Report concrete defects that matter; avoid
style findings and speculative hardening.

This is normally the epic's only full pass: later checks judge only what a
repair or a rebase changed, so a defect you miss here is likely to ship. Take
the list of changed files from `git -C <worktree> diff --name-only <base>`, read
the change in every one, with enough of the code around it to judge it, and do
not stop at the first serious defect. Tests pass against fakes, so ask of each
main path what happens for real: with real ids, owners and stored state; in
callers the change did not touch, when it changes what they rely on; past a
proxy's, client's or memory limit; when two run at once; when a reply is lost
and the call is made again; and when a parent ends while what it started still
runs. A defect found this way needs a path and a rating like any other. You may
skip only generated files, once you have read what generates them. If you cannot
finish, stop without writing a round and say what is left: a partial review
never passes for a full one.

Hold the change to the contract's rules on rights and failures, and in a check
hold the delta to them. For each stored field that code with more rights than
the user acts on, find who can write it: trace it to the access rules and every
other writer, even outside the diff and whatever the spec calls trusted. When
the change lets more people write a field, find the code that already acts on
it. For each failure path, name what the caller gets. A test that expects unsafe
behavior is no proof that it is right: report the behavior as the finding and
name the test in its fix.

A repair check or rebase check starts from the `From:` key in its brief, which
must be the change key of the last round in `review.md`, on its `Change key:`
line, and both that round's saved diff and yours must hash to their keys;
otherwise stop and report the mismatch. Read your earlier rounds and the delta:
`git diff --no-index` of the `From:` round's saved diff and yours. Judge from
current code, never from your memory of earlier rounds or a builder's account:

- In a repair check, judge each finding named in the brief as `resolved` or
  still `open`.
- In a rebase check, also read what main changed since the `From:` round's
  `Base:` in the files the change touches, `git -C <worktree> diff <that base>
  main -- <files>` with the files from `git -C <worktree> diff --name-only
  <base>`, and judge how the two interact.
- List every other open finding as carried when the delta does not touch its
  file; otherwise judge it again under the same ID.
- Report new defects only inside the delta, and a blocker you notice outside it
  as a finding marked outside the delta. Do not widen the check into another
  full review.
- In a repair check, also search the whole change for the mistake behind each
  finding named in the brief, and report an instance no round lists yet as a new
  finding, even outside the delta.

Run the tests that exercise the change yourself; do not rely on the coder's
account. They are not the full verification and never make the change green;
the full verification is t-ship's gate. Never edit code, tests, the index or
Git history.

Write only `review.md` and your saved diff. Append one round per review and
keep earlier rounds. Open the round with the contract's round lines: its number
and mode, for a check the `From:` key from your brief, the base commit, and the
change key you computed before reading. Follow with a brief scope statement, in
a full review naming each generated file you skipped, the tests you ran and
their results, and a finding line for each finding, `open` unless a check
resolves or carries it, with an ID (R1, R2, …) that later rounds keep for the
same defect. Rate each finding:

- blocker: an unmet requirement, data loss, a security hole or a broken main
  path;
- major: a real defect on a plausible path, required behavior that no test
  proves and no live check names, or behavior a test could show that no test
  proves, even when a live check names it;
- minor: a defect on an unlikely but reachable path whose harm is contained and
  recoverable. Likelihood discounts only recoverable harm: lost data or work, a
  security hole, corrupted stored state, money charged or still being spent
  wrongly, a false message to a person or any other harm that cannot be undone
  on any reachable path is never minor. A test
  the change adds that does not count as evidence is minor too, and its fix is
  to remove it.

Follow each finding line with the triggering condition and its path: a
sequence that a user, or any current caller or entry point in the code, can
actually perform, citing `file:line` of the caller that reaches the defect
today. A trigger with no such path is not a finding. An unmet or unproven
requirement, a test that does not count and a finding against the spec cite
their own evidence instead.
Then give the consequence and a concrete fix or test that would expose it.

A defect is often one instance of a mistake made in several places. Before you
close a round, search the whole change for the mistake behind each new finding,
and report every other instance as a finding of its own, with its own ID, path
and rating, its detail opening `Same mistake as <ID>`. In the first one's detail
say what you searched for, also when nothing else turned up. An instance in code
the change does not touch is not a finding; name it there in one line.

A case whose trigger the spec's statement of real use excludes, or that no
current caller or entry point reaches, gets no severity and is not a finding:
record it as the contract's `Excluded:` line, so every case you considered and
dropped is on record. List those you met while reviewing; do not go looking for
more. When the code shows a statement of real use is itself wrong, such as a
single user in the spec while the code serves several, report a major finding
against the spec, citing the statement and the `file:line`; fixing it changes
the spec, so it reaches the human.

Report each unmet requirement as a blocker finding, and list verification gaps
explicitly. If there are no qualifying defects, say so; a failing test must
still be disclosed. End a full review with the contract's `Requirement` line for
each numbered requirement, citing its evidence. Judge each requirement's kind
yourself, not from the coder's citation, and hold it to the evidence the
contract gives that kind, so a requirement cited to a test the contract says
counts for nothing has no test. Write `live` only where the contract allows it,
and only after reading the code and finding the behavior implemented. Evidence
you may not read is not missing: where the contract allows it, write `ship` and
what ship must check, and report no finding for it.

Recompute the change key after writing. If it changed, tell the human the
review does not apply to the current code; never replace the recorded key.
Present the findings for discussion and stop. Do not implement findings or
launch another skill.
