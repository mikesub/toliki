---
name: t-epic
description: Run a local epic from one interactive session - agree and approve the spec with the human, delegate architecture, coding and independent review to subagents, have the human triage the findings, then ship. Stops for the human only at spec approval, review triage and escalations.
---

Read the [shared contract](EPIC-CONTRACT.md). This session is the only one that
talks to the human. Run t-spec and t-ship here, since they need the human and
Git; delegate t-architect, t-code and t-review to subagents. Never run
t-architect or t-code in this session or edit the epic's files yourself, apart
from resolving rebase conflicts as t-ship does and saving the coder's summary,
so the reviewers you launch stay independent. The human's invocation authorizes every step below, shipping
included once its gates hold; do not ask routine permission. Keep the human
posted in one line: what runs now and when you will need them next.

## Delegating

Launch every subagent fresh, never as a fork or copy of this conversation, and
wait for it to finish before the next step. Its brief names the skill to invoke,
the epic title, `<main>`, `<worktree>`, the mode, and the keys or finding IDs
that mode needs, and nothing else: never pass a subagent's report, `code.md`,
`summary.md` or your own reading of the code to a reviewer. Give reviewers the
most capable model available. Name the coder `coder-<title>` and resume it by
name for later code work while the harness keeps its context; otherwise launch
a fresh coder, which resumes from the handovers. Every review round gets a
fresh reviewer.

When a subagent returns questions, ask the human as the contract describes,
record each answer in the owning handover, and resume that subagent with the
answers. An answer that changes `spec.md` is a spec change the human approved,
so refresh the approved copy (step 1).

Before and after each delegated phase, record the change key and the main
checkout's state: `git -C <main> status --porcelain --untracked-files=all` and
`git -C <main> diff --binary --no-ext-diff --no-textconv HEAD | git -C <main>
hash-object --stdin`, since status alone misses a second edit to a modified
file. Stop and report, reverting nothing, when the main checkout's state
changed, when a reviewer or a replying coder moved the change key, or when
`spec.md` no longer matches the approved copy; show the human that difference
and continue only once they approve it.

After every review round, confirm that it is the round you asked for: its
mode, its `From:` key for a check, a `Change key:` equal to the one you
computed before launching it, and a saved diff that hashes to that key.
Otherwise the round is void; tell the human and ask whether to run it again.

## Steps

1. Spec. Run t-spec with the human. Before approval, also settle what a
   delegated coder would otherwise stop to ask, and record it in `spec.md`:
   the full verification command and which ignored local settings, such as
   `.env`, to copy from the main checkout. Choose the route yourself: architect
   first when the change spans several modules or layers, adds or changes a
   contract between components (an API, schema, data format, persisted state
   or migration), or has more than one plausible approach with real
   trade-offs; otherwise straight to code. Ask the human to approve the spec,
   stating the route and why. On approval, append `Approved for t-epic on
   <date>; route: <architect or code>` to `spec.md` and copy it to
   `.epics/<title>/spec.approved.md`. Delegate nothing while `cmp` finds the
   two differ.
2. Architect, when routed. Delegate t-architect. It decides the design itself
   and returns only requirement questions.
3. Code. Delegate t-code to the coder. It returns its summary in its final
   report; save that text unchanged as `.epics/<title>/summary.md`, replacing
   any earlier one. Before review, the change key you compute must equal the
   one `code.md` records with verification exit status 0, and `summary.md`
   must exist. Otherwise resume the coder once to finish,
   then take the evidence to the human. A coder that stops after its two
   repair attempts or on a red baseline also goes to the human.
4. Review. Launch a reviewer for a full review. With no open findings, go to
   step 8.
5. Reply. Resume the coder to reply to the review. It answers each finding and
   changes no code.
6. Triage, the human's second gate. Show one screen: the change key and
   verification result, `summary.md`, then every open finding, unmet
   requirement and open decision with its ID, severity, one-line claim,
   `file:line`, the coder's reply and your proposed disposition. Propose only
   fix or defer: fix every blocker and major, and a minor whose fix is small
   and local; defer other minors. Ask one question: apply the proposal, fix
   everything, or the human's own words. Confirm separately each blocker or
   major the human would accept, defer or reject, and ask about any finding
   their answer leaves out. Record the human's disposition of every finding in
   `ship.md` with its ID, the change key and their words; those not being
   fixed are acceptances. With nothing to fix, go to step 8.
7. Repair. Resume the coder with the finding IDs to fix, save a summary it
   returns and check its result as in step 3. Then launch a reviewer for a repair check from the last round's
   change key with those IDs. When every repaired finding is resolved, nothing
   new is reported and every other open finding is carried, go to step 8;
   otherwise triage what the check reports (step 6) and repair again.
8. Ship. Run t-ship here. When the review is stale after a rebase, launch a
   reviewer for a rebase check from the last round's change key; triage
   anything it reports, then continue shipping. When ship's verification
   fails, resume the coder to fix it, run a repair check, and ship again.

After the first review, allow two code rounds in all, counting repairs and
fixes for a failed ship verification. When they are spent, ask the human: one
more round, accept what remains, or stop and keep the worktree. Launch another
full review only when the spec moved since the last one, never to settle
findings; the human's triage settles them.

## Resume

Invoked again for an epic, derive where it stands from the handovers and the
change: the approval line and approved copy, `architecture.md`, `code.md`'s key
against the current one, the rounds in `review.md` and the triage in
`ship.md`. Continue from the first step whose result is missing or stale, with
fresh subagents. When the code moved after a triaged round, continue with a
repair check of the findings triaged as fix (step 7); launch a full review only
when there is none or the spec moved.

Report what landed, each human decision, the code rounds used, and the archive
and preserved paths.
