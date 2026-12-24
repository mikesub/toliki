# Shared local epic contract

All seven skills follow this contract. Each skill directory carries a copy, so
read it from the invoked skill's own directory. Never copy skills or this
contract into target projects.

## Transitions and questions

Perform the invoked skill only; a phase never invokes another. Run by hand, each
phase discusses its result and stops, and the human chooses what follows. Only
t-epic sequences phases: one session that runs the epic on its own for its
caller, delegates coding and review to subagents, and stops only for the spec's
approval and at the escalations it defines. Its caller is whoever invoked it,
the human or a session that stands in for the human on their delegation. The
caller plays the human's part: where this contract or a skill run under t-epic
says the human, the caller is meant, and what the caller decides counts as the
human's decision and is recorded under the caller's name. Use decisions already
agreed in the conversation, and record each decision in the owning document
before handing over. Do not invent requirements or expand into rare edge cases
without the user's agreement. Project instructions still apply.

Where a phase would ask the human to choose and one option is favoured, run by
hand or under t-epic, it takes its recommended answer, records it in its
handover as taken on its recommendation, continues, and lists those answers
when it presents its handover, so the human can overrule any of them. It asks
the human only when no option is favoured, when only the human can act, such
as to log in, or when the choice stays the human's.

These stay the human's and are never taken on a recommendation:

- a decision the human has already made, which no recommendation overrides:
  the spec, a choice agreed in `architecture.md` and a recorded human decision
  each change only by the human;
- approving the spec under t-epic, and any change to a spec after it is
  approved or handed over, an ambiguous requirement found later included;
- the full verification command when the project does not name exactly one,
  since it defines green;
- accepting an unmet requirement or an unreviewed change;
- pushing main, which only t-live does, on the human's invocation;
- every live check, which runs only as the human approved it, with the spec
  under t-epic while its approved copy still matches and otherwise on t-live's
  explicit ask: no recommendation, the spec phase's or the runner's, lets a
  check take a step it does not describe or an action that reaches another
  person or an external system;
- every stop that reports a refusal or a broken invariant rather than a choice:
  t-ship's stops (untracked files, unrelated commits, squash consent, a stale or
  missing review, Git refusing), a reviewer that is not independent, a moved
  change key, a void review round, a change to the epic's own files in the main
  checkout, `spec.md` differing from the approved copy, and a title collision.

These no phase takes on its own recommendation either. Run by hand they are the
human's; under t-epic, t-epic settles each on its own recommendation, as its
skill describes, and stops for its caller only where its escalations say so:

- a red baseline, and two unsuccessful repair attempts against the same
  failure;
- accepting, deferring or rejecting a finding that is no unmet requirement, or
  an open decision;
- a dispute of a finding;
- what follows once t-epic's two code rounds are spent.

Ask the human one question at a time and wait for the answer before the next,
since an answer can settle or change later questions. When the harness offers a
tool that asks the user a question with selectable answers, ask through it
rather than in prose: give the context needed to decide, put your proposed
answer first marked as recommended when you lean one way, add the realistic
alternatives, and leave room for an answer in the human's own words. Without
such a tool, ask the same way in plain text. Questions are for decisions the
human owns, not for routine permission or for presenting a handover to discuss.
t-epic asks its caller only through the stop report its skill defines, never
through such a tool, since its caller may be a session.

A phase is delegated only when its brief says it is delegated by t-epic, which
runs it as a subagent. A delegated phase cannot reach the human, so it differs
only in that what it would ask the human goes back to t-epic. When it finishes
it returns each answer it took on its recommendation with its question. It stops
mid-work instead and returns the question unanswered, with its recommendation
when it has one, only when no option is favoured, when the answer would change
`spec.md`, an ambiguous requirement included, when only the human can act, such
as to log in, when the choice is on either list above, or when its skill or
t-epic names the case as one a phase does not settle: a red baseline that
`spec.md` does not record as this epic's to fix, two unsuccessful repair
attempts against the same failure, a dispute of a finding, or a reviewer that
cannot proceed. t-epic answers that question or stops for its caller, as t-epic
describes, logs it and resumes the phase with it; the phase records the answer
in its own handover. It returns only its status, change key, verification
result, questions and problems, since the details belong in its handover, and it
never messages another agent. A problem is anything outside the change that
failed or that the phase worked around, such as an install step that errored, a
tool that did not work or a credential that was refused: it returns one line for
each, what failed and what it did instead, or says there were none, since a
problem worked around in silence looks to t-epic like a clean run. Returning a
problem never stands in for a stop above and never makes a failed check pass.

Each skill acts directly in the current agent session or subagent, whichever
harness runs it. Outside t-epic, subagents are optional when the user
authorizes parallel work; they do not replace the human's phase decisions. A
reviewer is a fresh session, or a fresh subagent that does not inherit another
conversation, that has not run t-architect or t-code for the epic and
was not launched by one. Its brief names only the epic, its worktree, the
review mode and the keys, finding IDs or commit that mode needs, and under
t-epic that it is delegated by t-epic, never a builder's account.

## Workspace

`<title>` is a short lowercase hyphenated name, such as `saved-searches`. It
names branch `epic/<title>` and a worktree in a shared `worktrees/` directory
beside the main checkout, one subdirectory per repository: `~/code/app` keeps
its epics under `~/code/worktrees/app/<title>`. Here `<main>` is the checkout
that has local `main` checked out (find it with `git worktree list`) and
`<worktree>` is the epic's worktree; `<repo>` is the main checkout's directory
name (`app` here). Use explicit paths or `git -C` for every command; never
change the main checkout's product code while working on an epic. Run any other
command, such as an install or a test, as one shell command that starts with
`cd <worktree> &&`: a session or subagent may have started in the main
checkout, where the same command reads main's code.

Create a new epic from main with this one command, whose tests first confirm
that no earlier epic left an archive under the title in the main checkout:

```sh
test ! -e <main>/.epics/<title>/releases && test ! -e <main>/.epics/<title>/preserved && git -C <main> worktree add -b epic/<title> <main>/../worktrees/<repo>/<title> main
```

If the branch or path already exists, do not create or remove anything: it is an
existing epic to resume, or a collision to raise with the human. With neither,
an archive under the title means an earlier epic shipped under it, and once this
one's worktree is gone ship would take that epic's archived `ship.md` for this
one's: create nothing, leave the archive, and have the human choose another
title. Creating does not install dependencies or copy ignored local settings,
and does not mean the requirements are settled. Whichever phase is invoked first
with a spec but no worktree creates it this way.

Handovers live in `<worktree>/.epics/<title>/` and must never be committed.
Ensure `/.epics/` is a line in the file `git -C <main> rev-parse
--git-path info/exclude` names, relative to `<main>` (create it if missing; it
applies to every worktree), and confirm `git -C <worktree> check-ignore -q
.epics/<title>/spec.md` succeeds. If the user brings an existing spec, copy it
to `spec.md` once, preserving the source; never overwrite a refined worktree
spec on resume.

To resume, locate the worktree through `git worktree list` (branch
`epic/<title>`) and read the existing handovers and actual changes; a commit or
handover file alone proves no phase complete. An interrupted rebase belongs to
ship: when `git -C <worktree> status` reports a rebase in progress, only ship
resumes it, and any other phase reports it and stops.

## The change and its fingerprint

The change is every committed, staged and unstaged edit to tracked files since
the base, plus staged new files; untracked files are not part of it, so stage
each new file when you create it. The base is `git -C <worktree> merge-base main
HEAD`; read the change with `git -C <worktree> diff <base>`, never `git diff
HEAD`, which loses changes once committed.

The change fingerprint identifies exactly what was verified or reviewed.
Compute it with this one command, never with a base carried over from an
earlier command:

```sh
git -C <worktree> diff --binary --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ "$(git -C <worktree> merge-base main HEAD)" | git -C <worktree> hash-object --stdin
```

`e69de29bb2d1d6434b8b29ae775ad8c2e48c5391` is the hash of empty input: the
command failed or there is no change. Never record or accept it as a change key;
only a baseline run before the first change legitimately shows it. Committing
keeps the fingerprint, a rebase keeps it only when main changed none of the
epic's files, and any edit changes it. The spec hash is `git -C <worktree>
hash-object .epics/<title>/spec.md`. Record both as one line, the change key
`change <fingerprint> spec <spec-hash>`, in the recorded lines below.

A review keeps the exact change it judged. It runs the fingerprint command with
`| tee <worktree>/.epics/<title>/reviewed.diff` inserted before its final
`| git -C <worktree> hash-object --stdin`, then renames the file to
`reviewed-<fingerprint>.diff`. `git -C <worktree> hash-object --no-filters
<file>` prints a saved diff's fingerprint; without `--no-filters`, line-ending
conversion can change the hash. A saved diff whose hash differs from its name
is not that change. What changed between two reviewed states is
`git diff --no-index <older> <newer>` of their saved diffs, which exits 1 when
they differ. Check both saved diffs before reading that delta: a missing file
also makes it exit 1, with nothing on standard output.

## Verification

The full verification command is `package.json`'s `scripts.verify` or the
project's documented full check; when neither names exactly one command, agree
it with the human and record it in `spec.md`. Every full verification run uses
exactly that command, never a narrower one or a stub.

Run it in the worktree as `cd <worktree> && <command>`, compute the
fingerprint immediately before and after, and report the command, exit status
and fingerprint. Green means exit status 0 with the same fingerprint before and
after; a claim without a run, a timeout or an interruption is not green. A
failure that already exists on main still blocks shipping: fix it in this epic
with a spec change, or land a fix first.

Only the command's own exit status counts, so a run whose status came from
anything else is not green: a pipe takes its last command's status, and
`<command> | tail` exits 0 when the command fails. For long output, redirect it
rather than pipe it, which leaves the status the command's own, and read the
log afterwards in a separate command. Keep the parentheses: a full verification
command is often several joined with `&&`, and without them only the last one's
output reaches the log, so a failure in an earlier one leaves no trace there:

```sh
cd <worktree> && ( <command> ) > <worktree>/.epics/<title>/verification.log 2>&1
```

## Rights and failures

Each of these holes looks safe in the step that makes it, so every change holds
to both rules:

- Stored data is only as trusted as whoever can write it; coming from the
  project's own database proves nothing. Code that acts on it with more rights
  than the user, such as a service, job, webhook or agent tool, first checks
  that an id, path, URL or date in it is one its writer was entitled to set,
  before using it to read, change, delete, send or spend. This holds for a
  change that adds such code and for one that lets more people write what such
  code already acts on.
- A failure never gives more than success would: no fallback returns a wider or
  longer-lived credential, more access or a skipped check.

## Handover ownership

| File | Owner and purpose |
| --- | --- |
| `spec.md` | spec: the assumptions taken on its recommendation first, numbered `A1`, `A2` apart from the requirements, an answer that settles behavior also written as a numbered requirement, numbered requirements, the live checks `L1`, `L2` with their environment and the requirements not checked live, a statement of real use, a code map of `file:line` pointers to the existing code the change meets, clarifications, accepted scope and deferrals; under t-epic, its caller's approval, with the approved copy in `spec.approved.md` |
| `architecture.md` | architect: optional design, files or modules, contracts, open decisions |
| `code.md` | code: a `## Summary` of the design as built first, then implementation, the test, live check or `file:line` that shows each numbered requirement, `Verified:` lines, each repair's change or dispute, outstanding work |
| `verification.log` | code and ship: the output of the latest full verification run, t-epic's baseline included, which each run replaces |
| `review.md` | review: one round per review, each opening with its round lines, then its findings and unmet requirements as finding lines, its `Excluded:` lines, and a full review's `Requirement` lines last |
| `reviewed-<fingerprint>.diff` | review: the exact change each round judged |
| `ship.md` | ship: `Accepted:` lines, including those t-epic writes, a `Checked:` line for each requirement the review left to ship, the landed `Commit:` with its `Verified:` line, a `Left uncopied:` line for each ignored path left behind |
| `epic-log.md` | t-epic: an append-only log of its decisions, guard values, baseline, triages, code rounds, problems and stops, with the time and skills version of each phase |
| `live.md` | live: in the archive `<main>/.epics/<title>/releases/<commit>/`, the push, the deploy and each live check's result |

Every handover distinguishes completed work from proposals, open questions,
human decisions and answers taken on a recommendation, a phase's own or
t-epic's. Update the owning document as discussion resolves it. Other
skills may read allowed inputs but must not silently rewrite another role's
conclusions.
If design or implementation exposes a requirements change, discuss it and have
the human return to spec or explicitly authorize the spec update.
Review may read only `spec.md`, its own earlier rounds and its saved diffs from
the handover directory, never the architecture or coding narratives.

## Recorded lines

Gates read these lines, so write each record as one line in exactly its form.
Spec records in `spec.md` the checks to run after deploy against a live
environment, each opening with its first line below, where `<numbers>` lists the
requirements it proves, followed by its steps and the result one can see; the
second line when nothing in the change shows in a UI; with any check, the
environment as the third line; and each requirement left out of the live checks
as the fourth:

```text
L<k>: requirements <numbers>
Live checks: none
Live environment: <staging | production>; <where it is>; <how to tell a deploy has finished>
Not checked live: requirement <n>; <what the action would trigger>
```

Code writes a `Verified:` line in `code.md` after every full verification run
but the baseline, and ship one in `ship.md` for the run that lands; a run whose
fingerprint moved is not green and gets none:

```text
Verified: exit <status>; change <fingerprint> spec <spec-hash>; command <command>
```

Under t-epic, the baseline t-epic runs before the first change is recorded in
`epic-log.md` as this line, with `<commit>` from `git -C <worktree> merge-base
main HEAD`; a delegated coder reads the last one to decide whether it may skip
its own baseline. A baseline run whose fingerprint moved is not green and gets
none:

```text
Baseline: exit <status>; base <commit>; command <command>
```

Each round in `review.md` opens with these lines, the `From:` line only in a
check, and gives each finding, an unmet requirement included, as a finding
line followed by its detail:

```text
## Round <n>: <full review | repair check | rebase check>
From: change <fingerprint> spec <spec-hash>
Base: <commit>
Change key: change <fingerprint> spec <spec-hash>
<ID> <blocker | major | minor> <open | resolved | carried>: <file:line> <claim in one line>
```

A case the round met and dropped, because the spec's statement of real use
excludes its trigger or no current caller or entry point reaches it, has no
severity and is not a finding. It is one line after the round's finding lines,
before a full review's `Requirement` lines, and needs no acceptance:

```text
Excluded: <trigger> -> <consequence>; <the real-use statement that excludes it, or "no caller reaches it">
```

A full review ends with one line per numbered requirement in `spec.md`, one
marked withdrawn aside; checks do not repeat them. `unmet` always has a blocker
finding and `unproven` a major one. The evidence a requirement needs follows its
kind, which the reviewer judges. Behavior is what the code does and when,
anything shown or done only under a condition included. Required behavior is
`met` only on a test that counts: one that runs the code and fails when the
behavior breaks, faking an external system as the project's tests do. A fake
shows only this code's side, though. A requirement that also depends on how a
real system behaves, such as SQL, database rights, a vendor's replies, or a
sandbox, proxy or memory limit, is `met` on a test that runs against that system
or a local copy with the project's own schema, roles and limits. When it was
only faked or read, it is `live` when a live check names it, `met` with `never
run against <system>` in its evidence when a `Not checked live:` line lists it
and a test with the fake passes, and otherwise `unproven`. A test that reads
source text, or that repeats a constant, a string or a prompt's wording, counts
for nothing and is not written, unless the spec asks for that value to be
pinned. Appearance, a fixed look, wording or layout, is `met` on a test that
renders it where the project's tests render, and otherwise on the code cited as
`file:line`. A removal is `met` on the diff that removes the thing, cited as the
`file:line` it left, and is owed no test that it stays gone. Code cited as
`file:line` alone otherwise makes `met` only a requirement that describes no
runtime behavior, a constraint such as adding no dependency. `live` cites the
live check `L<k>` that names the requirement in `spec.md` and is written only
for a requirement whose behavior shows only in the deployed app or against a
real system no test runs against, or whose appearance no test renders, that the
code implements and that no `Not checked live:` line lists; behavior a test
could show is owed a test even when a check names it; it needs no finding and no
acceptance, and the behavior is not proven until that check passes after deploy.
A requirement listed `Not checked live:` is `met` only on a test and otherwise
`unproven`. Code that does not implement the behavior is `unmet`, a requirement
a test proves is `met` even when a check names it, and one no test proves and no
check names is `unproven`. `ship` is only for a requirement the reviewer cannot
judge because its evidence is the commit message, a handover the reviewer may
not read, the full verification or something a person must do before landing,
never for what the code does; it needs no finding, and ship checks it:

```text
Requirement <n>: <met | unmet | unproven | live | ship>; <the test or file:line that shows it, the finding ID, the live check, or what ship must check>
```

Ship clears each `ship` requirement in `ship.md` only on evidence it read
itself, for the commit it lands; one without this line counts as unmet:

```text
Checked: requirement <n>; commit <commit>; <the evidence>
```

Each acceptance is a line in `ship.md`:

```text
Accepted: <finding ID, unmet requirement, open decision, or unreviewed change>; change <fingerprint> spec <spec-hash>; by <the human | t-epic's caller | t-epic's recommendation>; <their words, or the reason>
```

## Ship's authority and the current review

Only ship commits, rebases, fast-forwards main, or removes the workspace. Until
then preserve the existing branch and changes; never stash, discard or clean to
make a check pass. The only reset is ship's `reset --soft` squash. Everything
remains local, with no PR or issue, except that t-live pushes main to its
upstream on the human's invocation.

A review is current only when the last round in `review.md` has the current
change key on its `Change key:` line and is a full review, or is a check whose
`From:` line holds the previous round's change key with the same spec hash, back
to a full review, and every round in that chain has a saved diff that hashes to
its change key. A check judges only what changed since its `From:` key, so only
that unbroken chain covers the whole change, and a spec change breaks it: after
one, only a new full review or the human's acceptance covers the change. If the
review is missing or stale, say whether the code or the spec moved and let the
human choose another review or acceptance of the unreviewed state; under t-epic,
t-epic launches a check when only the code moved and a full review when the spec
moved. Record every acceptance in `ship.md` as an `Accepted:` line with the
change key it covers, for a finding that of the last round in `review.md`. Run
by hand, every acceptance is the human's explicit decision. Under t-epic, t-epic
records one on its own recommendation only where its skill allows, for a finding
or an open decision, and never for an unmet requirement, the finding a
`Requirement` line marks `unmet` included, or for an unreviewed change: those
only its caller accepts, written as t-epic names the caller. An acceptance never
applies to another key, except that an accepted finding stays accepted through
each later check in the chain that lists it as carried.
