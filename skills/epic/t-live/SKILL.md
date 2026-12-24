---
name: t-live
description: After a local epic has shipped, push main to its upstream on the human's word, wait for the deploy, run the spec's approved live checks in a real browser exactly as written, and record each result in the epic's archive. Never forces, reverts or redeploys.
---

Read the [shared contract](EPIC-CONTRACT.md). Run only on the human's
invocation, which authorizes pushing main and running the live checks the human
approved, nothing more: no other skill pushes, and this one never forces, never
edits code, the index or history, and never opens a PR or an issue.

1. Landed. Find the epic's archive under
   `<main>/.epics/<title>/releases/<commit>/`, the one whose `ship.md`
   `Commit:` line names `<commit>`, and confirm `git -C <main> merge-base
   --is-ancestor <commit> main`. Without both, the epic has not landed: say so
   and stop. Read the archived `spec.md` for its live checks, their
   `Live environment:` line and its `Not checked live:` lines. With
   `Live checks: none`, push and record the push, and run nothing. The spec's
   `Approved for t-epic` line is the human's approval of its checks only when
   the archive also holds `spec.approved.md` and `cmp` finds it identical to
   the archived `spec.md`. Otherwise, with no line, no approved copy or the
   two differing, show the human the `Live environment:` line and every check,
   and run them only on their explicit approval, recorded as the `Approved:`
   line below in their words; without it, still push, and record every check
   `not run`.
2. Push. The upstream is `git -C <main> config branch.main.remote` and `git -C
   <main> config branch.main.merge`; when either prints nothing, main has no
   upstream: report it and stop. When `git -C <main> config branch.main.pushRemote`
   or `git -C <main> config remote.pushDefault` names a remote other than
   `<remote>`, the human's own push would go elsewhere: report it and stop.
   Note what the upstream held with `git -C <main> ls-remote <remote> <merge
   ref>`, after a `git -C <main> fetch <remote>` so that hash can be read. When
   it already contains the epic, `git -C <main> merge-base --is-ancestor
   <commit> <that hash>`, push nothing, since main may hold commits nobody
   released, and go on to the deploy. Otherwise show the human what the push
   will send, `git -C <main> log --oneline <that hash>..main`, or all of main
   when it held nothing; this is showing, not a stop. Then push with the one
   command below, which sends main alone, no tags and no submodules, never with
   `--force`, `--force-with-lease`, `--mirror`, `--delete` or a `+` refspec. When
   Git refuses, report why and stop; never retry in a forcing form. After the push,
   confirm `git -C <main> merge-base --is-ancestor <commit> <hash>` with the
   hash `ls-remote` now prints, or report and stop. Name each other shipped
   epic in the pushed range whose archive has no `live.md`.

   ```sh
   git -C <main> push --no-follow-tags --recurse-submodules=no <remote> refs/heads/main:<merge ref>
   ```

3. Deploy. A deploy is confirmed only on positive proof that the environment
   runs the pushed commit, or a later one that contains `<commit>`, such as a
   version endpoint or a deploy status command. When the project offers no such proof, follow the
   `Live environment:` line for how to tell the deploy has finished, record it
   as unconfirmed, run the checks, and say in the report that a pass does not
   prove the pushed commit. A timeout, a failed deploy or a state you cannot
   read at all is not deployed: record every check as `not run` and stop.
4. Run. Run the approved checks against that environment in a real browser,
   as a user would; without a browser, every check is `not run`. With
   subagents, hand them to a fresh one whose brief holds the environment, the
   account and data the spec names, each check's steps and expected result,
   and the runner rules below, verbatim. It returns each check's result, and
   any question for the human, to you, and you ask the human. Without
   subagents, run them yourself under the same rules. When a check's undo
   fails, tell the human at once what was left behind and where.

   Runner rules:

   - Never read the code or the builders' handovers, and never edit anything.
   - Perform only the steps written, as written: do not explore and take no
     action a check does not describe. In production, use only the account
     and data the spec names.
   - When a step turns out to do more than the check says, such as a
     confirmation that it will notify someone, charge something or start an
     external process, do not go on with that check: record it `not run` with
     what you saw.
   - When a check's undo fails, stop running checks: record that check `fail`
     and the rest `not run`, and report at once what was left behind and
     where.
   - When only the human can act, say to log in, return the question instead
     of acting.

5. Record. Write `<main>/.epics/<title>/releases/<commit>/live.md` with these
   lines: an `Approved:` line only when you asked for the approval, one
   `Deployed:` line in the form that applies, and one `Check` line for every
   live check in the spec. A check is `pass` only when every written step ran,
   its undo included, and the result seen is the one it states; one that was
   not run, or was stopped, is `not run`, never `pass`. `<branch>` is
   `<merge ref>` without `refs/heads/`:

   ```text
   Approved: <the checks approved>; <the human's words>
   Pushed: <commit> to <remote>/<branch>
   Deployed: confirmed; <how it was confirmed>
   Deployed: unconfirmed; <what it waited for>
   Check L<k>: <pass | fail | not run>; <what was seen>
   ```

Report each check. For a `fail` or a `not run`, the decision is the human's:
never revert, push again, redeploy or start a fix on your own.

Run within t-epic's session, t-epic invokes this only once the epic has
shipped and its caller has explicitly said to push; what this skill asks or
shows the human goes to that caller through t-epic's stop report. Invoked
instead by a session that stands in for the human and says it is delegated by
`<caller>`, that session plays the human's part: end your turn with the question
and wait to be resumed, never asking through a question tool.
