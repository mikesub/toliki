# Shared local epic contract

All six skills follow this contract. Each skill directory carries a copy, so
read it from the invoked skill's own directory. Never copy skills or this
contract into target projects.

## Transitions and questions

Perform the invoked skill only; a phase never invokes another. Run by hand,
each phase discusses its result and stops, and the human chooses what follows.
Only t-epic sequences phases: one interactive session that talks to the human,
delegates architecture, coding and review to subagents, and stops for the human
at the gates it defines. Use decisions already agreed in the conversation.
Resolve missing requirements with the human, and record decisions in the owning
document before handing over. Do not invent requirements or expand into rare
edge cases without the user's agreement. Project instructions still apply.

Ask the human one question at a time and wait for the answer before the next,
since an answer can settle or change later questions. When the harness offers a
tool that asks the user a question with selectable answers, ask through it
rather than in prose: give the context needed to decide, put your proposed
answer first marked as recommended, add the realistic alternatives, and leave
room for an answer in the human's own words. Without such a tool, ask the same
way in plain text. Questions are for decisions the human owns, not for routine
permission or for presenting a handover to discuss.

A delegated phase, one t-epic launched as a subagent, cannot reach the human.
Where its skill says to ask or discuss, it stops and returns each question with
its recommended answer to t-epic, which takes that answer or asks the human, as
t-epic describes, records the outcome in the owning handover and resumes it. It
returns only its status, change key, verification result and questions, since
the details belong in its handover, and it never messages another agent. The
one exception is the delegated coder's summary: some harnesses refuse a file a
subagent writes as a report, so the coder returns the summary's full text in
its final report instead of writing `summary.md`, and
t-epic saves that text unchanged as `summary.md`.

Each skill acts directly in the current agent session or subagent, whichever
harness runs it. Outside t-epic, subagents are optional when the user
authorizes parallel work; they do not replace the human's phase decisions. A
reviewer is a fresh session, or a fresh subagent that does not inherit another
conversation, that has not run t-architect or t-code for the epic and
was not launched by one. Its brief names only the epic, its worktree, the
review mode and the keys, finding IDs or commit that mode needs, never a
builder's account.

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

If the branch or path already exists, do not create or remove anything: it is
an existing epic to resume, or a collision to raise with the human. With
neither, an archive under the title means an earlier epic shipped under it, and
ship would take that epic's archived `ship.md` for this one's: create nothing,
leave the archive, and have the human choose another title. Creating does not
install dependencies or copy ignored local settings, and does not mean the
requirements are settled. Whichever phase is invoked first with a spec but no
worktree creates it this way.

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
`change <fingerprint> spec <spec-hash>`, with the verification in `code.md` and
with the review in `review.md`.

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
log afterwards in a separate command:

```sh
cd <worktree> && <command> > <worktree>/.epics/<title>/verification.log 2>&1
```

## Handover ownership

| File | Owner and purpose |
| --- | --- |
| `spec.md` | spec: requirements, clarifications, accepted scope and deferrals; under t-epic, the human's approval, with the approved copy in `spec.approved.md` |
| `architecture.md` | architect: optional design, files or modules, contracts, open decisions |
| `code.md` | code: implementation, verification, replies to findings, repair dispositions, outstanding work |
| `summary.md` | code: at most one page on the design as built, for whoever triages the findings; under t-epic, the coder returns its text and t-epic saves it unchanged |
| `verification.log` | code and ship: the output of the latest full verification run, which each run replaces |
| `review.md` | review: one round per review with its mode and change keys, findings and unmet requirements |
| `reviewed-<fingerprint>.diff` | review: the exact change each round judged |
| `ship.md` | ship: acceptances with the change key each covers, including the dispositions t-epic records at triage, the landed commit and its verification, the ignored paths left uncopied and why |

Every handover distinguishes completed work from proposals, open questions,
human decisions and decisions t-epic took on its recommendation. Update the
owning document as discussion resolves it. Other skills may read allowed inputs
but must not silently rewrite another role's conclusions.
If design or implementation exposes a requirements change, discuss it and have
the human return to spec or explicitly authorize the spec update.
Review may read only `spec.md`, its own earlier rounds and its saved diffs from
the handover directory, never the architecture or coding narratives or
`summary.md`.

## Shipping and preservation

Only ship commits, rebases, fast-forwards main, or removes the workspace. Until
then preserve the existing branch and changes; never stash, discard or clean to
make a check pass. The only reset is ship's `reset --soft` squash. Everything
remains local: no push, PR, or issue.

Ship rebases only on a clean worktree, with `git -C <worktree> rebase
--no-autostash main`, so `rebase.autoStash` cannot stash anything. Resume with
`git -C <worktree> rebase --continue`, or with `git -C <worktree> rebase
--abort` when a conflict's intent is unclear; never `git rebase --skip` the epic
commit, which drops the work. Main may have changed dependencies, so reinstall
them in the worktree as the project documents before verifying a rebase.

A review is current only when the last round in `review.md` records the current
change key and is a full review, or is a check whose `From:` key is the previous
round's change key with the same spec hash, back to a full review, and every
round in that chain has a saved diff that hashes to its change key. A check
judges only what changed since its `From:` key, so only that unbroken chain
covers the whole change, and a spec change breaks it: after one, only a new
full review or the human's acceptance covers the change. If the review is
missing or stale, say whether the code or the spec moved and let the human
choose another review or acceptance of the unreviewed state; under t-epic,
t-epic launches a check when only the code moved and a full review when the
spec moved. Record every
acceptance in `ship.md` with the change key it covers. Only a minor finding can
be accepted on t-epic's triage proposal; every other acceptance is the human's
explicit decision. An acceptance never applies to another key, except that an
accepted finding stays accepted through each later check in the chain that
lists it as carried.

The worktree is clean when `git -C <worktree> status --porcelain
--untracked-files=all` prints nothing. Immediately before advancing main,
confirm for `<commit>`:

- it is the worktree's `HEAD`, and `git -C <worktree> rev-list --count
  main..HEAD` prints `1`;
- the worktree was clean before and after its green full verification;
- its change key has a current review or a recorded acceptance, and every
  open finding, unmet requirement and open decision has a recorded acceptance;
- `git -C <main> branch --show-current` prints `main`.

Then run `git -C <main> merge --ff-only --no-autostash --no-overwrite-ignore
<commit>`. Any rebase, amendment, interruption or failed check restarts these
checks; never infer green from ancestry.

After main contains the commit (`git -C <main> merge-base --is-ancestor
<commit> main`), save everything the worktree holds outside Git before removing
anything. `git worktree remove` refuses untracked files but deletes ignored ones
without asking, so:

1. List ignored paths with `git -C <worktree> ls-files --others --ignored
   --exclude-standard --directory` and decide each yourself, without asking
   the human. Outside `.epics/`, a path may go without a copy only when it is
   reproducible, because a documented project command or the tools themselves
   recreate it (installed dependencies, build and test output, caches), or
   when it is identical to the same path in `<main>` (`cmp` for a file,
   `diff -r` for a directory), such as a `.env` copied from there. When
   unsure, preserve it: a needless copy costs disk space, a wrong removal
   loses work. Record in `ship.md` each path left uncopied and why: the
   command that recreates it, or its match in `<main>`.
2. Every other ignored path is preserved. List its files with the same command
   without `--directory`, since a directory entry hides the files inside it,
   and copy each to `<main>/.epics/<title>/preserved/<commit>/<path>`,
   confirming each copy with `cmp`.
3. Archive the handovers and confirm the copy is complete:

   ```sh
   mkdir -p <main>/.epics/<title>/releases/<commit>
   cp -R <worktree>/.epics/<title>/. <main>/.epics/<title>/releases/<commit>
   diff -r <worktree>/.epics/<title> <main>/.epics/<title>/releases/<commit>
   ```

Only then, running from `<main>` because the worktree directory disappears,
remove the worktree with `git -C <main> worktree remove <worktree>` and the
branch with `git -C <main> branch -d epic/<title>`. Never pass `--force` or
`-D`; when Git refuses, report why and leave the resources. If cleanup stops,
main keeps the commit; report which resources remain.
