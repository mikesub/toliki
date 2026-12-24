![piglets.png](piglets.png)

# toliki

Seven agent skills for a human-led coding workflow on your own machine. Each
feature ("epic") goes through phases — spec, optional architecture, code,
independent review, ship, and once you say push, live checks — and the agent
does the Git work with plain `git` commands the skills spell out. Run the phases
yourself, or hand the request to **t-epic**, which runs the epic on its own: it
writes the spec and stops once for your approval, then decides the rest on its
own recommendations, stopping only at escalations. Works in any agent harness
that loads `SKILL.md` skills; setup wires Claude Code and Codex, and t-epic
needs a harness with subagents.

```text
t-spec -> [t-architect] -> t-code -> t-review -> t-ship -> [t-live]
                             ^           |
                             +- repairs -+
```

No phase starts the next one. Each phase takes its recommended answer where one
option is favoured and lists those answers for you to overrule; it asks you only
when no option is favoured, when only you can act, or for a decision the
contract keeps for you, such as approving a spec or accepting an unmet
requirement. Run by hand, you read each handover and choose what happens next;
t-epic does that sequencing for you. See the [skills
overview](skills/epic/README.md) and the [shared
contract](skills/epic/EPIC-CONTRACT.md) for the exact rules.

## One session per epic

`/t-epic` with your request runs in the main checkout and works on its own,
with no discussion. It writes the spec from the request, its recommended answers
as numbered assumptions for you to strike or change, installs dependencies and
runs the full verification once as a baseline, and then stops once for your
approval, showing the assumptions, each question it has no favoured answer to,
each one-way door the change includes and a red baseline when there is one. It
never approves the spec itself. It has no architecture phase: to discuss the
design before coding, run t-spec and then t-architect by hand, in a session of
their own, before starting t-epic, which picks up that spec for your approval.
After approval a subagent writes the code, shows each numbered requirement by a
test, and writes the verification result and, at the top of `code.md`, a
one-page summary of the design as built. A fresh reviewer subagent, briefed with
nothing but the epic and its worktree, reviews the change. t-epic triages the
findings at once on its own recommendation: fix every blocker and major, and
with them each small, local minor; with only minors left, it defers them all and
ships, and its report lists each one. The coder fixes each finding marked fix or
disputes it with evidence, and t-epic settles the dispute with the reviewer's
claim and the coder's evidence side by side, rejecting a finding only on
evidence that it is wrong. A fresh reviewer checks only what the repair changed.
Then t-epic ships.

After approval the subagents take their own recommendations and report each
answer they took; t-epic logs it and steps in only when it would have answered
differently. It stops for you only at an escalation: a one-way door the approved
spec does not state, which a revert and redeploy cannot undo (destroying or
rewriting stored data, breaking a contract deployed clients still use, anything
that goes public on push, production data or config, messages to real people, a
new third party that receives user data, pricing or limits); a choice that
matters with no favoured option; a change to the spec's meaning, a requirement
left unmet included; and a safety check that fails. Each stop ends its turn with
a short stop report, the question, the options, its recommendation and why it
escalated, and you answer by continuing the session. A lead session that stands
in for you can call t-epic the same way, as a subagent, and its approval is
recorded under its name, on your delegation. It appends every decision to an
`epic-log.md` beside the handovers, and its report lists your decisions and,
separately, every one taken on a recommendation. A subagent also returns
anything around it that failed or that it worked around, such as a tool that did
not work; t-epic logs each and lists them in its report. t-epic never pushes on
its own: only when your request or a later answer says to push does it run
t-live, which pushes main, waits for the deploy and runs the spec's live checks.

The review cannot loop by itself. There is one full review per epic. Later
checks judge only the repair's own diff and carry everything else forward.
Triage never lets a blocker or major go unfixed, and after two code rounds
t-epic may take one more, once; then it accepts what remains, never an unmet
requirement, or stops and keeps the worktree.

## A lead session

The `lead` agent is a session you talk to while t-epic does the work. It agrees
each task with you in the project's issue tracker and claims it, runs t-epic in
a fresh background subagent with itself as the caller, answers t-epic's stop
reports as t-epic's own skill defines them, and closes the task when the epic
ships. It comes to you only for a one-way door, including any the project's
instructions mark as public or irreversible and a spec that states one, for a
choice that matters with no favourite, and for a change to what the task means.
Unlike the skills, it pushes: once the project's full verification passed on an
exact sha it pushes that sha without asking, unless the push is a one-way door.
Run one lead per repository: it runs epics side by side only when their files do
not overlap, and lands them one at a time, so none has to verify again because
main moved under it.
After a push it runs the live checks of every epic the push carried, through
t-live, and files a bug for each one that fails.
It also delegates research and long checks to background agents, to keep its
own context small. When a task fixes a bug, it has the bug traced to the commit
that introduced it and, when an epic landed that commit, adds a `Missed: epic`
line to the task saying whether the review never saw it, dismissed it, or the
spec was at fault. Search the tracker for those lines before changing t-review.

In Claude Code, start it with `claude --agent lead`. Codex loads it as a custom
agent, which it can spawn but not start a session as.

## A maintenance scan

`/t-scan` stands apart from the epic workflow. Run in any repository, it looks
for stale docs, dead code, and flaky or slowing CI on the remote's main branch,
and files at most five tasks in the project's issue tracker, labelled
`maintenance` and unclaimed, for you to agree or decline. It never changes code.
`/t-scan dry run` writes the tasks out and files nothing. Toliki does not
schedule it: to run it weekly, have your own scheduler start your agent CLI in
the repository with that command.

## A security audit

`/t-audit` stands apart too. It reads the code on the remote's main branch for
security holes, against the project's own `SECURITY.md` (at the root or in
`docs/`): what it protects, the rules that must hold and the risks you accepted.
Each audit rechecks the open findings of the last one, reads what changed since,
then goes through the rules and the places untrusted input enters, the one read
longest ago first. It also asks who can write the stored data that privileged
code acts on, and what each failure path gives away. It is a code review, not a
penetration test: it attacks nothing, contacts no running system and changes no
code.

Everything it learns goes in the project's issue tracker: an unclaimed task
labelled `security` for each finding, with how it can be exploited and the fix,
one marked unproven for each suspicion only a test could settle, and a closed
task labelled `security-audit` that records what the audit read and learned, for
the next one to continue from. To accept a finding, close its task as declined
and later audits stop raising it. When outsiders can read the tracker, or the
project's instructions keep holes out of it, the audit files nothing and puts it
all in its answer, as `/t-audit dry run` does. Schedule it the same way as t-scan.

## How an epic runs

- **t-spec** agrees requirements with you, its recommended answers listed as
  assumptions, writes the live checks to run after deploy, states the feature's
  real use (who, what scale, which inputs are trusted, who can write the stored
  data it acts on, what data must not be lost), notes in a short code map where
  the change meets the existing code, and creates branch `epic/<title>` in a worktree at `worktrees/<repo>/<title>`, in
  a shared folder beside the main checkout (`~/code/app` ->
  `~/code/worktrees/app/<title>`).
- **t-architect** (optional) proposes a design for discussion.
- **t-code** implements in that worktree, shows each required behavior by a
  test that runs the code (never one that only reads source text), stages the
  change, runs the project's full verification command, and records
  the result with a fingerprint of the exact change it tested.
- **t-review** runs in a fresh session, reads only the spec and the code (never
  the coder's notes), runs the relevant tests itself, and records the
  fingerprint of the change it reviewed. It drives no browser: a full review
  ends with one line per numbered requirement, met, unmet, unproven, or live
  when a live check in the spec names it and the code implements it. Each
  finding names a path a real user or caller can take; a case the spec's real
  use rules out, or no caller reaches, is listed as excluded rather than rated,
  and t-epic's report lists every one. For each defect it searches the whole
  change for the same mistake and reports every instance, and a repair fixes
  them together. What was only tried against a fake, such as a database right or
  a vendor's reply, is not met until a test or a live check runs it for real,
  unless you approved leaving it out, and what only ship can see is left to ship.
- **t-ship** makes one commit, re-verifies it, and fast-forwards local `main`
  (`--ff-only`) only when the review's fingerprint still matches the change, or
  you explicitly accept unreviewed code. It then archives the handovers and
  removes the worktree and branch with Git's own safety checks (no `--force`,
  `branch -d` only).
- **t-live** runs only when you say push: it pushes main with a plain push,
  never forced, waits for the deploy, runs the live checks in a real browser
  exactly as written, and records each as pass, fail or not run.

The change fingerprint hashes `git diff --binary` against the merge base with
main (the [contract](skills/epic/EPIC-CONTRACT.md) gives the exact command):
it survives committing, and a rebase when main changed none of the epic's
files, but changes with any edit, so ship can tell whether the reviewed code is
the code it is about to land.

Handovers live in the worktree's `.epics/<title>/` (excluded from Git) and are
archived under the main checkout's `.epics/<title>/releases/<commit>/`. Other
ignored files in the worktree are copied to `.epics/<title>/preserved/<commit>/`
unless a project command or tool recreates them (dependencies, build output,
caches) or they match the main checkout's copy; ship decides this itself and
copies anything it is unsure of. Everything stays local, and no issue or PR is
created, except that t-live pushes main when you say so.

## What it expects

- Git. The skills run no scripts of their own.
- Target repositories with a local `main` branch checked out in the main
  checkout.
- A documented full verification command per project, ideally
  `package.json`'s `scripts.verify`; otherwise t-spec agrees one with you and
  records it in the spec.
- For t-live's checks of a change with a UI, a harness that can drive a real
  browser; without one, every check is recorded as not run.

## Setup

```bash
gh repo clone mikesub/toliki
cd toliki
./setup.sh
```

[setup.sh](setup.sh) installs each skill, t-scan and t-audit included, as a self-contained copy of this
checkout's **committed** `HEAD` into `~/.claude/skills` (Claude Code) and
`~/.agents/skills` (Codex). It also installs the [lead agent](agents/lead.md)
as `~/.claude/agents/lead.md` and, generated from the same file,
`~/.codex/agents/lead.toml`. Uncommitted edits are never installed, so you can
develop the skills here and release them when ready: commit, re-run
`./setup.sh`, and start a fresh agent session. Each copy carries
a `.toliki-install` marker naming its commit, a file in a skill's directory and
the last line of an agent file; setup overwrites only marked copies, removes
marked copies of skills and agents that no longer exist, and refuses to touch
anything else. Never copy the skills into target
repositories.

## Developing

[CLAUDE.md](CLAUDE.md) has the maintenance rules. `./test.sh` runs every
suite; they are hermetic and use temporary repositories and homes.

## Caveats

This is a personal setup shared as-is. Git worktrees are not a security
boundary, and the agents run whatever your harness permits. If a fix benefits
more than your local setup, a PR is welcome.
