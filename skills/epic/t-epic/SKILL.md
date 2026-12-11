---
name: t-epic
description: Run a local epic from one interactive session - agree the spec with the human and wait for their approval, delegate coding and independent review to subagents, triage the findings on its own fix-or-defer proposal, then ship. After approval it takes its own recommendations and stops for the human only at escalations.
---

Read the [shared contract](EPIC-CONTRACT.md). This session is the only one that
talks to the human. Run t-spec, t-ship and t-live here, since they need the
human and Git; delegate t-code and t-review to subagents. Never run t-architect
or t-code in this session or edit the epic's files yourself, apart from
resolving rebase conflicts as t-ship does, so the reviewers you launch stay
independent. A session that has already run either for this epic cannot run
t-epic for it; tell the human to start a fresh one. The install and the baseline
run in step 1 edit none of the epic's files, so they keep that independence. The
human's invocation authorizes every step below, shipping included once its gates
hold; do not ask routine permission. Keep the human posted in one line: what
runs now and when you will need them next. Each time you stop for the human, at
every `Stop:` line, and once the epic has shipped, also notify them through the
harness's notification when it has one.

You own `.epics/<title>/epic-log.md`: only ever append to it, and never edit or
remove a line. Log, as these lines, every decision, each triage, each code
round, each stop for the human, each problem a subagent returns or you meet
yourself, and the guard before and after each delegated phase: the change key,
`change none` before the first change since the empty hash is never a change
key, and as `main` the hash below, since status alone misses a second edit to a
modified file and the diff alone a new untracked file. The baseline of step 1
goes in as the contract's `Baseline:` line.

```text
Decision: <what was asked> -> <the answer>; by <the human | recommendation>
Guard: <before | after> <skill and mode>; change <fingerprint> spec <spec-hash>; main <guard hash>
Triage: round <n>; fix <IDs>; defer <IDs>
Code round: <k>
Problem: <skill and mode>; <what failed> -> <what the phase did instead>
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

When a subagent returns the questions it answered on its own recommendation, log
each answer it took as a `Decision:` line by recommendation; when you would have
answered one differently, resume that subagent with your answer, saying whose it
is, within the same round, but an answer that would change `spec.md` still goes
to the human. When a subagent stops with a question unanswered, take your
recommended answer to each, log it, and resume that subagent with the answers,
saying whose each is. Ask the human, as the contract describes, only when no
option is favoured, at a stop this skill names, when only they can act, when the
choice is one the contract keeps for the human, or when the answer would change
`spec.md`: that is a spec change, which needs the human's approval and a
refreshed approved copy (step 1). Stop and report, reverting nothing, when the
main checkout's state changed, when a reviewer moved the change key, or when
`spec.md` no longer matches the approved copy; show the human that difference
and continue only once they approve it. Log each problem a subagent returns as a
`Problem:` line and name it in the one line you keep the human posted with: a
problem is no stop by itself, and it never makes a failed check pass or a void
round count. After every review round, confirm from
its round lines its mode, a check's `From:` key, a `Change key:` equal to the
one you computed before launching it, a saved diff that hashes to that key, and
in a full review a `Requirement` line for every numbered requirement in
`spec.md`, each `live` line citing a live check in `spec.md` that names that
requirement, which no `Not checked live:` line lists. Otherwise the round is
void; tell the human and ask whether to run it again.

## Steps

1. Spec, the human's gate. Run t-spec with the human as it describes: write your
   recommended answers in `spec.md` as its assumptions, an answer that settles
   behavior also as a numbered requirement, and ask them, waiting for each
   answer, only what has no favoured option or stays theirs under the contract;
   items their request marks to settle at spec are theirs to decide. Settle now,
   while the human is here, what would otherwise stop the epic after approval.
   Once the worktree exists and the full verification command is known, install
   dependencies as the project documents. With no change yet, also run the
   baseline full verification as the contract describes, in the background while
   the discussion continues when the harness can, and append its `Baseline:`
   line to the log. Its result must be in before approval; a red baseline goes
   to the human now, to fix in this epic with a spec change or by landing a fix
   first, and their decision goes into `spec.md` before approval. With a change
   already present there is no clean state to baseline: run none and log no
   `Baseline:` line. After the install and any baseline, an empty change must
   still have the empty hash and an existing one the same change key as before;
   otherwise show the human what moved and do not continue on your own. Before
   approval, also record in `spec.md` what a delegated phase would otherwise
   have to settle: the full verification command, which ignored local settings,
   such as `.env`, to copy from the main checkout, and the live checks with
   their environment. Ask the human to approve the spec and wait, showing them
   its assumptions, which the approval covers; never approve it on your own
   recommendation. On approval, append `Approved for t-epic on <date>` to
   `spec.md` and copy it to `.epics/<title>/spec.approved.md`. Delegate nothing
   while `cmp` finds the two differ.
2. Code. Delegate t-code to the coder. Before review, `code.md` must open with
   its `## Summary`, and its last `Verified:` line must show `exit 0` and the
   change key you compute. Otherwise resume the coder once to finish, then take
   the evidence to the human. A coder that stops after its two repair attempts
   or on a red baseline also goes to the human.
3. Review. Launch a full review. With no open findings, show the human the
   round's `Excluded:` lines and go to step 6.
4. Triage, on your proposal. Show the human one screen: the change key and
   verification result, `code.md`'s summary, each open finding line and open
   decision with your proposal, and the round's `Excluded:` lines, which are not
   triaged and cost no round. Propose only fix or defer: fix every blocker and
   major and, only in a round they already force, a minor whose fix is small and
   local; defer every other minor, all of them when only minors are open. A
   finding against the spec's statement of real use goes to the human too, since
   fixing it changes the spec. Apply the proposal without asking: log it and
   write each deferral as an `Accepted:` line by t-epic's proposal. The proposal
   never accepts, defers or rejects a blocker or major: stop for the human
   before any of those, confirm each one separately and record their words. With
   nothing to fix, go to step 6.
5. Repair. Resume the coder with the IDs to fix. A blocker or major it disputes
   goes to the human at once, the reviewer's claim and the coder's evidence side
   by side: they say fix or reject. Record their words, a reject as their
   `Accepted:` line; a fix resumes the coder within the same code round. You may
   defer a disputed minor on your proposal, as an acceptance. Check the result
   as in step 2, then launch a reviewer for a repair check from the last round's
   change key with the IDs the repair changed. When every repaired finding is
   resolved, nothing new is reported and every other open finding is carried,
   show the human the round's `Excluded:` lines and go to step 6; otherwise
   triage what the check reports (step 4), which repairs again only when a
   blocker or major is open.
6. Ship. Run t-ship here and settle its questions as you do a subagent's. When
   the review is stale after a rebase, launch a reviewer for a rebase check from
   the last round's change key; triage anything it reports, then continue
   shipping. When ship's verification fails, resume the coder to fix it, run a
   repair check, and ship again. Append the log's last lines before ship's
   archive step; after it, read the log from
   `<main>/.epics/<title>/releases/<commit>/` and append nothing. Once it has
   shipped, run t-live here only when the human says to push, never on your own
   recommendation.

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
read off the log, each deferred finding with its finding line, every `Problem:`
line, every `Excluded:` line, the live checks still to run, with the
requirements marked `live` not proven until they pass, the code rounds used, and
the archive and preserved paths.
