---
name: t-epic
description: Run a local epic from one interactive session - agree the spec with the human and wait for their approval, delegate coding and independent review to subagents, triage the findings on its own fix-or-defer proposal, then ship. After approval it takes its own recommendations and stops for the human only at escalations.
---

Read the [shared contract](EPIC-CONTRACT.md). This session is the only one that
talks to the human. Run t-spec and t-ship here, since they need the human and
Git; delegate t-code and t-review to subagents. Never run t-architect or t-code
in this session or edit the epic's files yourself, apart from resolving rebase
conflicts as t-ship does, so the reviewers you launch stay independent. A
session that has already run either for this epic cannot run t-epic for it;
tell the human to start a fresh one. The human's invocation authorizes every
step below, shipping included once its gates hold; do not ask routine
permission. Keep the human posted in one line: what runs now and when you will
need them next.

You own `.epics/<title>/epic-log.md`: only ever append to it, and never edit or
remove a line. Log, as these lines, every decision, each triage, each code
round, each stop for the human, and the guard before and after each delegated
phase: the change key, `change none` before the first change since the empty
hash is never a change key, and as `main` the hash below, since status alone
misses a second edit to a modified file and the diff alone a new untracked file.

```text
Decision: <what was asked> -> <the answer>; by <the human | recommendation>
Guard: <before | after> <skill and mode>; change <fingerprint> spec <spec-hash>; main <guard hash>
Triage: round <n>; fix <IDs>; defer <IDs>
Code round: <k>
Stop: <why you stopped for the human>
```

```sh
{ git -C <main> status --porcelain --untracked-files=all; git -C <main> diff --binary --no-ext-diff --no-textconv HEAD; } | git -C <main> hash-object --stdin
```

## Delegating

Launch every subagent fresh, never as a fork or copy of this conversation, and
wait for it to finish before the next step. Its brief names the skill to invoke,
that it is delegated by t-epic, the epic title, `<main>`, `<worktree>`, the
mode, and the keys or finding IDs that mode needs, and nothing else: never pass
a subagent's report, `code.md`, `epic-log.md` or your own reading of the code to
a reviewer. Give reviewers the most capable model available. Name the coder
`coder-<title>` and resume it by name for later code work while the harness
keeps its context; otherwise launch a fresh coder, which resumes from the
handovers. Every review round gets a fresh reviewer, resumed only within its
round.

When a subagent returns questions, take your recommended answer to each, log it,
and resume that subagent with the answers, saying whose each is. Ask the human,
as the contract describes, only when no option is favoured, at a stop this skill
names, when only they can act, such as to log a reviewer in, or when the answer
would change `spec.md`: that is a spec change, which needs the human's approval
and a refreshed approved copy (step 1). Stop and report, reverting nothing, when
the main checkout's state changed, when a reviewer moved the change key, or when
`spec.md` no longer matches the approved copy; show the human that difference
and continue only once they approve it.
After every review round, confirm from its round lines its mode, a check's
`From:` key, a `Change key:` equal to the one you computed before launching it,
a saved diff that hashes to that key, and in a full review a `Requirement` line
for every numbered requirement in `spec.md`. Otherwise the round is void; tell
the human and ask whether to run it again.

## Steps

1. Spec, the human's gate. Run t-spec with the human. Ask them every open
   question, each with your recommendation, and wait for the answer; items their
   request marks to settle at spec are theirs to decide. Before approval, also
   record in `spec.md` what a delegated phase would otherwise stop to ask: the
   full verification command, which ignored local settings, such as `.env`, to
   copy from the main checkout, and the `Walk-through:` line. Ask the human to
   approve the spec and wait; never approve it on your own recommendation. On
   approval, append `Approved for t-epic on <date>` to `spec.md` and copy it to
   `.epics/<title>/spec.approved.md`. Delegate nothing while `cmp` finds the
   two differ.
2. Code. Delegate t-code to the coder. Before review, `code.md` must open with
   its `## Summary`, and its last `Verified:` line must show `exit 0` and the
   change key you compute. Otherwise resume the coder once to finish, then take
   the evidence to the human. A coder that stops after its two repair attempts
   or on a red baseline also goes to the human.
3. Review. Launch a full review. With no open findings, go to step 6.
4. Triage, on your proposal. Show the human one screen: the change key and
   verification result, `code.md`'s summary, and each open finding line and open
   decision with your proposal. Propose only fix or defer: fix every blocker and
   major, and a minor whose fix is small and local; defer other minors. A
   finding that the reviewer could not exercise the change is not the coder's
   to fix: stop for the human, who accepts it, having tried the change
   themselves, or makes the walk-through possible for a repair check of that
   finding. Apply the proposal without asking: log it and write each deferral
   as an `Accepted:` line by t-epic's proposal. The proposal never accepts, defers or rejects a
   blocker or major: stop for the human before any of those, confirm each one
   separately and record their words. With nothing to fix, go to step 6.
5. Repair. Resume the coder with the IDs to fix. A blocker or major it disputes
   goes to the human at once, the reviewer's claim and the coder's evidence side
   by side: they say fix or reject. Record their words, a reject as their
   `Accepted:` line; a fix resumes the coder within the same code round. You may
   defer a disputed minor on your proposal, as an acceptance. Check the result
   as in step 2, then launch a reviewer for a repair check from the last round's
   change key with the IDs the repair changed. When every repaired finding is
   resolved, nothing new is reported and every other open finding is carried, go
   to step 6; otherwise triage what the check reports (step 4) and repair again.
6. Ship. Run t-ship here and settle its questions as you do a subagent's. When
   the review is stale after a rebase, launch a reviewer for a rebase check from
   the last round's change key; triage anything it reports, then continue
   shipping. When ship's verification fails, resume the coder to fix it, run a
   repair check, and ship again. Append the log's last lines before ship's
   archive step; after it, read the log from
   `<main>/.epics/<title>/releases/<commit>/` and append nothing.

After the first review, allow two code rounds in all, counting repairs and fixes
for a failed ship verification. When they are spent, ask the human, and never
answer on your own recommendation: one more round, accept what remains, or stop
and keep the worktree. Launch another full review only when the spec moved since
the last one, never to settle findings; triage settles them.

## Resume

Invoked again, start from `epic-log.md` and check it against the handovers and
the change. Continue from the first step whose result is missing or stale, with
fresh subagents. When the code moved after a triaged round, continue with a
repair check of the repaired findings (step 5); launch a full review only when
there is none or the spec moved. Report what landed, the human's decisions and,
listed apart from them, every decision taken on your recommendation or proposal,
read off the log, the code rounds used, and the archive and preserved paths.
