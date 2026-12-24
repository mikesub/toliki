---
name: t-ship
description: Ship a local epic as one verified commit fast-forwarded onto local main, archive its handovers, and safely clean up its worktree and branch. Never pushes or opens a PR.
---

Read the [shared contract](EPIC-CONTRACT.md). The user's invocation authorizes
the commit, rebase, fast-forward of main and safe cleanup; do not ask for
routine permission. Never push, publish or deploy, and do not launch reviewers
or coders.

First find out whether the epic has landed. While `git -C <main> worktree list
--porcelain` lists a worktree on branch `epic/<title>`, only that worktree's
own `ship.md` decides, since an archived one may be an earlier epic's under the
same title; an archived `ship.md` under `<main>/.epics/<title>/releases/`
decides only when no worktree is left, and then all that remains is the branch
deletion in step 5. If the `Commit:` line of the `ship.md` that decides names a
commit main already contains (`git -C <main> merge-base --is-ancestor <commit>
main`), the epic has landed: go to step 5. Otherwise locate the worktree and
read `spec.md`, `code.md` and `review.md`. If there is no change, report that
there is nothing to ship. If a rebase is in progress, continue with step 3.

1. Review. Check that `review.md` holds a current review of the current change
   key, as the contract defines one, and handle a missing or stale review as the
   contract requires. List the last round's finding lines marked `open` or
   `carried`, unmet requirements included, each numbered requirement in
   `spec.md` with no `Requirement` line in the last full review, which counts as
   unmet, each `live` line that cites no live check in `spec.md` naming its
   requirement, or whose requirement a `Not checked live:` line lists, which
   counts as unmet too, each `ship` line of that review with nothing to check
   named, which also counts as unmet, and any open decisions in the handovers;
   each needs an `Accepted:` line in `ship.md` that still applies: the human's
   explicit acceptance, or one by t-epic's recommendation, which never clears an
   unmet requirement, the finding a `Requirement` line marks `unmet` included,
   or an unreviewed change; `code.md` dispositions never clear a finding.
   Acceptances t-epic recorded count; do not ask again.
2. Commit. If `git -C <worktree> status --porcelain --untracked-files=all`
   lists untracked files, stop and ask the human to stage, move or ignore
   them. Commit every tracked edit, which is exactly what the fingerprint
   covers: `git -C <worktree> commit -a` with no epic commit, `commit -a
   --amend` with one. With several, show `git -C <worktree> log --oneline
   main..HEAD`; stop if a commit holds unrelated work, otherwise ask to squash
   and, with consent, run
   `git -C <worktree> reset --soft "$(git -C <worktree> merge-base main HEAD)"`
   and `commit -a`. Title: imperative, at most 72 characters; body: why, key
   decisions, accepted exclusions.
3. Rebase. Finish a rebase in progress; otherwise rebase only if `git -C
   <worktree> merge-base --is-ancestor main HEAD` fails. Rebase only on a
   clean worktree, with `git -C <worktree> rebase --no-autostash main`, so
   `rebase.autoStash` cannot stash anything. Preserve both sides' intent in
   conflicts. Resume with `git -C <worktree> rebase --continue`, or with
   `git -C <worktree> rebase --abort` when a conflict's intent is unclear;
   never `git rebase --skip` the epic commit, which drops the work. Main may
   have changed dependencies, so reinstall them in the worktree as the project
   documents before verifying a rebase.
4. Land. Check the landing gate below, running the full verification on the
   clean worktree, even on resume. The worktree is clean when `git -C
   <worktree> status --porcelain --untracked-files=all` prints nothing.
   Immediately before advancing main, confirm for `<commit>`:

   - it is the worktree's `HEAD`, and `git -C <worktree> rev-list --count
     main..HEAD` prints `1`;
   - the worktree was clean before and after its green full verification;
   - its change key has a current review or an `Accepted:` line for the
     unreviewed change, and every open finding, unmet requirement and open
     decision has a recorded acceptance;
   - each `ship` line of the last full review has its `Checked:` line in
     `ship.md` for `<commit>`, written only after you read the evidence itself:
     the commit's message, the handover, this commit's green verification, or
     the human's word that they did their part. One you cannot show is an unmet
     requirement;
   - `git -C <main> branch --show-current` prints `main`.

   If verification fails, keep everything and report it for t-code; if the
   change key no longer matches, return to step 1. Write the green run's
   `Verified:` line in `ship.md`, and with it the line the landed check reads:

   ```text
   Commit: <commit>
   ```

   Then fast-forward main with `git -C <main> merge --ff-only --no-autostash
   --no-overwrite-ignore <commit>`; if Git refuses, report why and stop. Any
   rebase, amendment, interruption or failed check restarts these checks;
   never infer green from ancestry.
5. Archive the handovers and clean up. After main contains the commit (`git -C
   <main> merge-base --is-ancestor <commit> main`), save everything the
   worktree holds outside Git before removing anything. `git worktree remove`
   refuses untracked files but deletes ignored ones without asking, so:

   1. List ignored paths with `git -C <worktree> ls-files --others --ignored
      --exclude-standard --directory` and decide each yourself, without asking
      the human. Outside `.epics/`, a path may go without a copy only when it
      is reproducible, because a documented project command or the tools
      themselves recreate it (installed dependencies, build and test output,
      caches), or when it is identical to the same path in `<main>` (`cmp`
      for a file, `diff -r` for a directory), such as a `.env` copied from
      there. When unsure, preserve it: a needless copy costs disk space, a
      wrong removal loses work. Record in `ship.md` each path left uncopied
      and why, as this line:

      ```text
      Left uncopied: <path>; <the command that recreates it, or its match in <main>>
      ```

   2. Every other ignored path is preserved. List its files with the same
      command without `--directory`, since a directory entry hides the files
      inside it, and copy each to
      `<main>/.epics/<title>/preserved/<commit>/<path>`, confirming each copy
      with `cmp`.
   3. Archive the handovers and confirm the copy is complete:

      ```sh
      mkdir -p <main>/.epics/<title>/releases/<commit>
      cp -R <worktree>/.epics/<title>/. <main>/.epics/<title>/releases/<commit>
      diff -r <worktree>/.epics/<title> <main>/.epics/<title>/releases/<commit>
      ```

   Only then, running from `<main>` because the worktree directory disappears,
   remove the worktree with `git -C <main> worktree remove <worktree>` and the
   branch with `git -C <main> branch -d epic/<title>`. Never pass `--force` or
   `-D`; when Git refuses, report why and leave the resources. If cleanup
   stops, main keeps the commit; report which resources remain.

Report the commit on main, verification, review status and acceptances, the
live checks still to run, with the requirements marked `live` not proven until
they pass, the archive and preserved paths, and what cleanup removed or kept.

Run within t-epic's session, hand a stale review or a failed verification back
to t-epic.
