---
name: t-epic
description: Run a local epic on its own from one session, for the human or a session that stands in for them - write the spec from the request and wait for their approval, delegate coding and independent review to subagents, triage the findings on its own recommendation, then ship. After approval it takes its own recommendations and stops only at escalations, each with a stop report.
---

Read the [shared contract](EPIC-CONTRACT.md). You run the epic on your own for
your caller: whoever invoked you, the human, or a session that stands in for
them and says it is delegated by `<caller>`. The invocation carries the request,
with whatever the conversation before it already agreed; hold no discussion.
This session is the only one that talks to the caller, and only through the stop
reports below. In every record write the caller as `the human`, or for a session
as `<caller>, on the owner's delegation`.

Run t-spec, t-ship and t-live here, since they need the caller and Git; delegate
t-code and t-review to subagents. Never run t-architect or t-code in this
session or edit the epic's files yourself, apart from resolving rebase conflicts
as t-ship does, so the reviewers you launch stay independent. A session that has
already run either for this epic cannot run t-epic for it; stop as blocked and
say a fresh one is needed. The install and the baseline run in step 1 edit none
of the epic's files, so they keep that independence. The invocation authorizes
every step below, shipping included once its gates hold, but no push; do not ask
routine permission.

You own `.epics/<title>/epic-log.md`: only ever append to it, and never edit or
remove a line. Log, as these lines, every decision, each triage, each code
round, each stop for the caller, each problem a subagent returns or you meet
yourself, and the guard before and after each delegated phase: the change key,
`change none` before the first change since the empty hash is never a change
key, and as `main` the hash below, since status alone misses a second edit to a
modified file and the diff alone a new untracked file. The baseline of step 1
goes in as the contract's `Baseline:` line, and a stop, the done report aside,
as the first two lines of its stop report.

```text
Time: <start | stop | resume | before | after> <skill and mode, or "epic">; <UTC time>; skills <commit | unknown>
Decision: <what was asked> -> <the answer>; by <caller | recommendation>
Guard: <before | after> <skill and mode>; change <fingerprint> spec <spec-hash>; main <guard hash>
Triage: round <n>; fix <IDs>; defer <IDs>
Code round: <k>
Problem: <skill and mode>; <what failed> -> <what the phase did instead>
```

```sh
{ git -C <main> status --porcelain --untracked-files=all; git -C <main> diff --binary --no-ext-diff --no-textconv HEAD; } | git -C <main> hash-object --stdin
```

The `Time:` lines let a later look back measure the work, so no gate reads them
and a missing one stops nothing. Append one as the log's first line, right
before each stop's lines so the log still ends at the stop, when an answer
resumes you, before and after each delegated phase, and before t-ship, whose end
the archive shows, with the time from `date -u +%Y-%m-%dT%H:%M:%SZ`, never from
memory. `<commit>` is the `commit=` value in the `.toliki-install` file of this
skill's own directory, or `unknown` without one, read again for each line since
the skills can be updated while an epic runs.

## Stops

Stop only for the spec's approval and in the cases below. Everything else that
this skill, a phase or the contract would put to the human you settle on your
recommendation, log as a `Decision:` line by recommendation, and carry on. To
stop, end your turn with a stop report as its last lines and wait: the caller
answers by resuming this session. Never ask through a question tool and never
send a notification, since the caller may be a session. Ask one question a stop,
the open questions the approval stop carries aside, and log the caller's answer
as a `Decision:` line in their words before you act on it.

```text
Stop: <approval | escalation | integrity | blocked | done>
Question: <one question>
Options: <each, one line>
Recommendation: <option and why, or "none">
Why escalated: <one-way door | no favourite | spec meaning | integrity | blocked>
```

- `approval`: the spec, in step 1. It has no `Why escalated:` line.
- `escalation`, for one of these three reasons:
  - a one-way door, which a revert and a redeploy cannot undo, that the approved
    spec does not already state: destroying or rewriting stored data or a
    schema; breaking a contract that deployed clients still use; anything that
    goes public on push; a change to production data or configuration; a message
    to real people; a new third party that receives user data; pricing, credits,
    limits or refunds;
  - a choice that matters with no favoured option. One with no favourite that is
    cheap to change later you pick and log instead;
  - a change to the spec's meaning: any change to `spec.md` after approval, an
    ambiguous requirement, a finding against its statement of real use, or a
    requirement left unmet. It needs the caller's approval and a refreshed
    approved copy (step 1).
- `integrity`: a check that guards the work failed. The epic's own files changed
  in the main checkout, a reviewer moved the change key, `spec.md` no longer
  matches the approved copy, a review round is void, or the contract names the
  stop as one that reports a refusal or a broken invariant, t-ship's stops
  included. Revert nothing and show what differs.
- `blocked`: nothing you may decide moves the epic. Only the caller can act,
  such as to log in, this session cannot launch subagents, or the full
  verification stays red as step 2 describes.
- `done`: the final report under Resume, ending with the line `Stop: done`
  alone.

The request may add cases to escalate. Nothing in it, and no recommendation,
removes one.

## Delegating

Launch every subagent fresh, never as a fork or copy of this conversation, and
wait for it to finish before the next step. Its brief names the skill to invoke,
that it is delegated by t-epic, the epic title, `<main>`, `<worktree>`, the
mode, and the keys or finding IDs that mode needs, and nothing else: never pass
a subagent's report, `code.md`, `epic-log.md` or your own reading of the code to
a reviewer. Name the coder `coder-<title>` and resume it by name for later code
work while the harness keeps its context; otherwise launch a fresh coder, which
resumes from the handovers. Every review round gets a fresh reviewer, resumed
only within its round. When this session cannot launch subagents, stop as
blocked; never run t-code or t-review yourself.

When a subagent returns the questions it answered on its own recommendation, log
each answer it took as a `Decision:` line by recommendation; when you would have
answered one differently, resume that subagent with your answer, saying whose it
is, within the same round, but an answer that would change `spec.md` still goes
to the caller. When a subagent stops with a question unanswered, take your
recommended answer to each, log it, and resume that subagent with the answers,
saying whose each is; a question that is an escalation above goes to the caller
first. When the guard's `main` hash moved, list what is changed there with `git
-C <main> status --porcelain --untracked-files=all`. A listed path that the
change touches (`git -C <worktree> diff --name-only <base>`) or that `spec.md`
or `code.md` names means a subagent may have worked in the wrong checkout, and
so does a list you cannot tell apart; any other is another session's work: log
it as a `Problem:` line with the paths and carry on. Stop as integrity,
reverting nothing, when the epic's own files changed in the main checkout, when
a reviewer moved the change key, or when `spec.md` no longer matches the
approved copy; show the caller that difference and continue only once they
approve it. Log each problem a subagent returns as a `Problem:` line: a problem
is no stop by itself, and it never makes a failed check pass or a void round
count. After every review round, confirm from its round lines its mode, a
check's `From:` key, a `Change key:` equal to the one you computed before
launching it, a saved diff that hashes to that key, and in a full review a
`Requirement` line for every numbered requirement in `spec.md`, each `live` line
citing a live check in `spec.md` that names that requirement, which no `Not
checked live:` line lists. Otherwise the round is void: stop as integrity and
ask the caller whether to run it again.

## Steps

1. Spec, the caller's gate. Run t-spec on the request without a discussion:
   write your recommended answers in `spec.md` as its assumptions, an answer
   that settles behavior also as a numbered requirement, and write what has no
   favoured option or stays the caller's under the contract as an open question
   with your recommended answer when you have one, asking nothing yet; items the
   request marks to settle at spec are theirs to decide and are open questions
   too. Settle in the spec what would otherwise stop the epic after approval,
   and state each one-way door the change includes, so the approval covers it.
   Once the worktree exists and the full verification command is known, install
   dependencies as the project documents. With no change yet, also run the
   baseline full verification as the contract describes and append its
   `Baseline:` line to the log. Its result must be in before approval; a red
   baseline goes into the approval stop with your recommended handling, to fix
   it in this epic, written into `spec.md` as an assumption, or to land a fix on
   main first. When the project names no single full verification command, the
   one you recommend is an open question, and a different answer means a new
   baseline before approval. With a change already present there is no clean
   state to baseline: run none and log no `Baseline:` line. After the install
   and any baseline, an empty change must still have the empty hash and an
   existing one the same change key as before; otherwise stop as integrity and
   show the caller what moved. Before approval, also record in `spec.md` what a
   delegated phase would otherwise have to settle: the full verification
   command, which ignored local settings, such as `.env`, to copy from the main
   checkout, and the live checks with their environment. Then stop for approval,
   once for the whole spec: above the stop report give the spec's path, its
   assumptions, each one-way door it states, the baseline's result and every
   open question, all of which the approval covers; never approve it on your own
   recommendation. A reply that approves and answers every open question is the
   approval: write each answer into `spec.md` as the caller's decision first.
   Any other reply is not: apply what it changes and stop for approval again. On
   approval, append `Approved for t-epic on <date> by <caller>` to `spec.md` and
   copy it to `.epics/<title>/spec.approved.md`. Delegate nothing while `cmp`
   finds the two differ.
2. Code. Delegate t-code to the coder. Before review, `code.md` must open with
   its `## Summary`, and its last `Verified:` line must show `exit 0` and the
   change key you compute. Otherwise resume the coder once to finish. A coder
   that stops after its two repair attempts you resume once more with the
   approach you recommend. When its last run is still not green, stop as blocked
   with the evidence: nothing unverified is reviewed or shipped. A red baseline
   that `spec.md` does not record as this epic's to fix is a change to the
   spec's meaning: escalate it with your recommended handling.
3. Review. Launch a full review. With no open findings, go to step 6.
4. Triage, on your recommendation. Read the round's open finding lines and
   `code.md`'s summary, and decide only fix or defer: fix every blocker and
   major and, only in a round they already force, a minor whose fix is small and
   local; defer every other minor, all of them when only minors are open. The
   round's `Excluded:` lines are not triaged and cost no round. Log the triage,
   and write each deferral, and your answer to each open decision in the
   handovers, as an `Accepted:` line by t-epic's recommendation. A finding
   against the spec's statement of real use is a change to the spec's meaning,
   since fixing it changes the spec: escalate it. Triage never accepts, defers
   or rejects a blocker or major; only step 5 and the spent code rounds below
   leave one unfixed. With nothing to fix, go to step 6.
5. Repair. Resume the coder with the IDs to fix. A finding it disputes you
   settle with the reviewer's claim and the coder's evidence side by side: fix,
   which resumes the coder within the same code round, or reject, written as an
   `Accepted:` line by t-epic's recommendation that cites the evidence. Reject
   only on evidence that the finding is wrong, and never a finding that a
   requirement is unmet: that dispute goes to the caller as a change to the
   spec's meaning. You may defer a disputed minor as an acceptance. Check the
   result as in step 2, then launch a reviewer for a repair check from the last
   round's change key with the IDs the repair changed. When every repaired
   finding is resolved, nothing new is reported and every other open finding is
   carried, go to step 6; otherwise triage what the check reports (step 4),
   which repairs again only when a blocker or major is open.
6. Ship. Run t-ship here and settle its questions as you do a subagent's, while
   its stops stay stops. When the review is stale after a rebase, launch a
   reviewer for a rebase check from the last round's change key; triage anything
   it reports, then continue shipping. When ship's verification fails, resume
   the coder to fix it, run a repair check, and ship again. Append the log's
   last lines before ship's archive step; after it, read the log from
   `<main>/.epics/<title>/releases/<commit>/` and append nothing. Once it has
   shipped, run t-live here only when the request, or a later answer from the
   caller, explicitly says to push, never on your own recommendation; otherwise
   leave main unpushed and end with the done report.

After the first review, allow two code rounds in all, counting repairs and fixes
for a failed ship verification. When they are spent, settle what follows on your
recommendation: one more round, once only; accept what remains, each open
blocker or major as an `Accepted:` line by t-epic's recommendation with the
reason, but never an unmet requirement and never where an escalation applies; or
stop as blocked and keep the worktree. Launch another full review only when the
spec moved since the last one, never to settle findings; triage settles them.

## Resume

Invoked again, start from `epic-log.md` and check it against the handovers and
the change. When the log ends at a stop, the invocation must answer it; without
an answer, repeat that stop report. Continue from the first step whose result is
missing or stale, with fresh subagents. When the code moved after a triaged
round, continue with a repair check of the repaired findings (step 5); launch a
full review only when there is none or the spec moved. Report what landed, the
caller's decisions and, listed apart from them, every decision taken on your
recommendation, read off the log, each deferred finding with its finding line,
each blocker or major left unfixed with its `Accepted:` line, every `Problem:`
line, every `Excluded:` line, the live checks still to run, with the
requirements marked `live` not proven until they pass, whether main was pushed,
the code rounds used, and the archive and preserved paths.
