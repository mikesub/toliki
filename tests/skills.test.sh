#!/usr/bin/env bash
set -euo pipefail

# Static checks on the skill bundle: every skill is named for its directory,
# reaches the shared contract through its own directory, and names no specific
# agent harness, so one copy works in any harness that loads SKILL.md skills;
# the contract asks the human one question at a time, through the harness's
# question tool when it has one; t-epic keeps the spec as the human's gate and
# decides the rest on its recommendations, keeps an append-only log, and states
# delegation in every brief; code.md carries the design summary, and a repair
# answers findings by fixing or disputing them.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE="$ROOT/skills/epic"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/toliki-skills.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0
ok_test() { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
nok() { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; }

# Prose wraps anywhere, so wording checks grep flat copies of the Markdown in
# which every run of whitespace, newlines included, is one space: $TMP/prose
# mirrors $ROOT and $PROSE mirrors $BUNDLE. Frontmatter, link, file and
# single-word checks read the real files.
flatten() { mkdir -p "$(dirname "$2")" && LC_ALL=C tr -s '[:space:]' ' ' <"$1" >"$2"; }
PROSE="$TMP/prose/skills/epic"
for file in "$ROOT/README.md" "$ROOT/AGENTS.md" "$BUNDLE"/*.md "$BUNDLE"/t-*/SKILL.md; do
  flatten "$file" "$TMP/prose/${file#"$ROOT/"}"
done

# Pass case: a phrase wrapped across a line break in a list item is found.
# Stop cases: a phrase the prose does not say is still missing, and a banned
# phrase wrapped across a line break is caught.
printf -- '- Ship only on a\n  clean worktree, at the second\n  gate.\n' >"$TMP/wrapped.md"
flatten "$TMP/wrapped.md" "$TMP/wrapped.flat"
if ! grep -qF 'only on a clean worktree' "$TMP/wrapped.md" &&
  grep -qF 'only on a clean worktree' "$TMP/wrapped.flat"; then
  ok_test "a phrase wrapped across a line break is found"
else
  nok "the flat copy missed a phrase wrapped across a line break"
fi
if ! grep -qF 'only on a dirty worktree' "$TMP/wrapped.flat"; then
  ok_test "a phrase the prose does not say is still missing"
else
  nok "the flat copy matched a phrase the prose does not say"
fi
if ! grep -qiF 'second gate' "$TMP/wrapped.md" && grep -qiF 'second gate' "$TMP/wrapped.flat"; then
  ok_test "a banned phrase wrapped across a line break is caught"
else
  nok "a banned phrase wrapped across a line break went unseen"
fi

SKILLS=""
for dir in "$BUNDLE"/*/; do
  [[ -f "$dir/SKILL.md" ]] && SKILLS="${SKILLS:+$SKILLS }$(basename "$dir")"
done
if [[ "$SKILLS" == "t-architect t-code t-epic t-review t-ship t-spec" ]]; then
  ok_test "the bundle holds the six t-* skills"
else
  nok "unexpected skills: $SKILLS"
fi

for name in $SKILLS; do
  skill="$BUNDLE/$name/SKILL.md"
  if [[ "$(sed -n 1,2p "$skill")" == "$(printf -- '---\nname: %s' "$name")" ]]; then
    ok_test "$name frontmatter names its directory"
  else
    nok "$name frontmatter does not start with name: $name"
  fi
  if grep -q '^description: .' "$skill"; then ok_test "$name has a description"; else nok "$name has no description"; fi
  if grep -q '](EPIC-CONTRACT.md)' "$skill"; then ok_test "$name links the contract"; else nok "$name does not link the contract"; fi
  contract="$BUNDLE/$name/EPIC-CONTRACT.md"
  if [[ -L "$contract" && "$(readlink "$contract")" == "../EPIC-CONTRACT.md" ]]; then
    ok_test "$name reaches the shared contract through its own directory"
  else
    nok "$name/EPIC-CONTRACT.md is not a link to the shared contract"
  fi
done

if grep -q 'one question at a time' "$PROSE/EPIC-CONTRACT.md" &&
  grep -q 'selectable answers' "$PROSE/EPIC-CONTRACT.md"; then
  ok_test "the contract asks one question at a time through a question tool"
else
  nok "the contract no longer asks one question at a time through a question tool"
fi

# t-epic keeps the builder out of its own session, briefs fresh reviewers with
# nothing a builder wrote, gates delegation on the human's approval, proposes
# only fix or defer at triage, and bounds code rounds instead of re-reviewing.
E="$PROSE/t-epic/SKILL.md"
missing=""
for phrase in 't-architect or t-code in this session' 'never as a fork or copy of this conversation' \
  'never pass a subagent' 'Every review' 'spec.approved.md' 'Delegate' 'nothing while `cmp` finds' \
  'Propose only' 'fix or defer' 'allow two code rounds in all' \
  'only when the spec moved since the last one, never to settle' \
  'git -C <main> status --porcelain --untracked-files=all' 'After every review round, confirm' \
  'repair check of the repaired findings'; do
  grep -qF -- "$phrase" "$E" || missing="$missing [t-epic: $phrase]"
done
for phrase in 'cannot reach the human' 'never messages another agent' 'does not inherit another'; do
  grep -qF -- "$phrase" "$PROSE/EPIC-CONTRACT.md" || missing="$missing [contract: $phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "t-epic keeps its gates, reviewer briefs and round budget"
else
  nok "t-epic drifted:$missing"
fi

# The spec is the human's gate: t-epic asks its open questions and waits for
# approval. After approval it takes its own recommendation, triage included,
# and stops for the human only when no option is favoured, the spec would
# change, a blocker or major would go unfixed, the code rounds are spent, or a
# safety check fails. Its report keeps those decisions apart from the human's.
missing=""
for phrase in 'Spec, the human'"'"'s gate' 'each with your recommendation, and wait for the answer' \
  'settle at spec are theirs to decide' 'never approve it' \
  'take your recommended answer to each' 'log it, and resume that subagent with the answers, saying whose each is' \
  'when no option is favoured, at a stop this skill names' 'would change `spec.md`' \
  'settle its questions as you do a subagent' \
  'Apply the proposal without asking' 'write each deferral as an `Accepted:` line by t-epic'"'"'s proposal' \
  'never accepts, defers or rejects a blocker or major: stop for the human' \
  'When they are spent, ask the human' 'never answer on your own recommendation' \
  'when the main checkout'"'"'s state' 'moved the change key' \
  '`spec.md` no longer matches the approved copy' 'Otherwise the round is void; tell the human' \
  'repair attempts or on a red baseline also goes to the human' \
  'listed apart from them, every' 'decision taken on your recommendation or proposal'; do
  grep -qF -- "$phrase" "$E" || missing="$missing [t-epic: $phrase]"
done
description="$(grep '^description: ' "$BUNDLE/t-epic/SKILL.md")"
[[ "$description" == *'wait for their approval'* && "$description" == *'own recommendations'* &&
  "$description" == *'only at escalations'* ]] || missing="$missing [t-epic description]"
for phrase in 'which takes that answer or asks the human' 'Only a minor finding can' \
  'the phase records the answer in its own handover'; do
  grep -qF -- "$phrase" "$PROSE/EPIC-CONTRACT.md" || missing="$missing [contract: $phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "t-epic waits for spec approval, then decides on its recommendations"
else
  nok "t-epic's decision gates drifted:$missing"
fi

# Stop case: nothing still describes triage as the human's gate or a stop.
stale=""
for file in "$TMP/prose/README.md" "$TMP/prose/AGENTS.md" "$PROSE/README.md" "$PROSE/EPIC-CONTRACT.md" \
  "$PROSE"/t-*/SKILL.md; do
  for phrase in 'second gate' 'human'"'"'s triage' 'and review triage' 'review triage and' \
    'Ask one question: apply the proposal' 'spec approval and triage' 'you triage the findings'; do
    grep -qiF -- "$phrase" "$file" && stale="$stale [${file#"$TMP/prose/"}: $phrase]"
  done
done
if [[ -z "$stale" ]]; then
  ok_test "no file still has the human triage the findings"
else
  nok "stale human triage wording:$stale"
fi

# The design summary is the section code.md opens with, which the triage
# screen shows; a delegated coder writes code.md itself, so it returns no
# summary for t-epic to save.
missing=""
for phrase in 'Open `code.md` with a section headed `## Summary`' 'at most one page on the design as built' \
  'any deviation from `architecture.md` when one exists' 'Leave out file-by-file detail' \
  'Update it when a repair changes any of these'; do
  grep -qF -- "$phrase" "$PROSE/t-code/SKILL.md" || missing="$missing [t-code: $phrase]"
done
for phrase in '`code.md` must open with its `## Summary`' 'verification result, `code.md`'"'"'s summary'; do
  grep -qF -- "$phrase" "$E" || missing="$missing [t-epic: $phrase]"
done
grep -qF '| `code.md` | code: a `## Summary` of the design as built first' "$BUNDLE/EPIC-CONTRACT.md" ||
  missing="$missing [contract: code.md row]"
if [[ -z "$missing" ]]; then
  ok_test "code.md opens with the design summary the triage screen shows"
else
  nok "the summary in code.md drifted:$missing"
fi

# Stop case: no file mentions the removed summary.md, and nothing has a coder
# return its summary for t-epic to save.
stale=""
for file in "$ROOT/README.md" "$ROOT/AGENTS.md" "$ROOT/CLAUDE.md" "$BUNDLE"/*.md "$BUNDLE"/t-*/SKILL.md; do
  grep -qF 'summary.md' "$file" && stale="$stale [${file#"$ROOT/"}]"
done
for file in "$TMP/prose/README.md" "$TMP/prose/AGENTS.md" "$PROSE"/*.md "$PROSE"/t-*/SKILL.md; do
  for phrase in 'returns its summary' 'returns the summary' 'saves it unchanged' 'saving the coder' \
    'refuse a file a subagent writes'; do
    grep -qiF -- "$phrase" "$file" && stale="$stale [${file#"$TMP/prose/"}: $phrase]"
  done
done
if [[ -z "$stale" ]]; then
  ok_test "no file mentions summary.md or a summary the coder returns"
else
  nok "the removed summary.md came back:$stale"
fi

# A repair answers the findings selected to fix: the coder fixes each or
# disputes it with evidence, a disputed blocker or major goes to the human at
# once, and only a minor can be deferred on t-epic's proposal.
missing=""
for phrase in 'leave the code unchanged and dispute it with evidence, citing `file:line` or a test' \
  'Record each change or dispute in `code.md` and discuss each dispute with the human' \
  'return each dispute as a question'; do
  grep -qF -- "$phrase" "$PROSE/t-code/SKILL.md" || missing="$missing [t-code: $phrase]"
done
for phrase in 'A blocker or major it disputes goes to the human at once' \
  'the reviewer'"'"'s claim and the coder'"'"'s evidence side by side: they say fix or reject' \
  'Record their words, a reject as their `Accepted:` line; a fix resumes the coder within the same code round' \
  'You may defer a disputed minor on your proposal, as an acceptance' \
  'repair check from the last round'"'"'s change key with the IDs the repair changed'; do
  grep -qF -- "$phrase" "$E" || missing="$missing [t-epic: $phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "a repair fixes or disputes each finding, and a disputed blocker or major goes to the human"
else
  nok "the repair's disputes drifted:$missing"
fi

# Stop case: no skill keeps a reply-to-review mode or a reply step, and the
# triage screen no longer shows a coder's reply.
stale=""
for file in "$TMP/prose/README.md" "$TMP/prose/AGENTS.md" "$PROSE"/*.md "$PROSE"/t-*/SKILL.md; do
  for phrase in 'reply to a review' 'reply to the review' 'Asked to reply' 'replies to findings' \
    'replies to each finding' 'the coder'"'"'s reply' 'replying coder' 'answer each open finding with agree'; do
    grep -qiF -- "$phrase" "$file" && stale="$stale [${file#"$TMP/prose/"}: $phrase]"
  done
  grep -qE '[0-9]\. Reply\.' "$file" && stale="$stale [${file#"$TMP/prose/"}: reply step]"
done
if [[ -z "$stale" ]]; then
  ok_test "no skill has a reply-to-review mode or step"
else
  nok "a reply to the review came back:$stale"
fi

# t-epic owns an append-only log of its decisions, guards, triages, code rounds
# and stops; subagents record t-epic's answers in their own handovers, resume
# and the report start from the log, and a reviewer never reads it.
missing=""
for phrase in 'You own `.epics/<title>/epic-log.md`: only ever append to it, and never edit or remove a line' \
  'every decision, each triage, each code round, each stop for the human, and the guard before and after each delegated phase' \
  '`change none` before the first change since the empty hash is never a change key' \
  'start from `epic-log.md` and check it against the handovers' 'read off the log' \
  'never pass a subagent'"'"'s report, `code.md`, `epic-log.md`'; do
  grep -qF -- "$phrase" "$E" || missing="$missing [t-epic: $phrase]"
done
grep -qF '| `epic-log.md` | t-epic: an append-only log' "$BUNDLE/EPIC-CONTRACT.md" || missing="$missing [contract: log row]"
grep -qE 'Do not read([^.]|\.[^ ])*`epic-log\.md`' "$PROSE/t-review/SKILL.md" || missing="$missing [t-review reads the log]"
grep -qF -- '`epic-log.md`' "$TMP/prose/README.md" || missing="$missing [README: log]"
for phrase in 'record the answers you take in' 'in the owning handover' 'records the outcome in the owning'; do
  grep -qF -- "$phrase" "$E" "$PROSE/EPIC-CONTRACT.md" && missing="$missing [stale: $phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "t-epic keeps an append-only log that resume, the report and no reviewer read"
else
  nok "t-epic's log drifted:$missing"
fi

# Delegation is stated: a brief says it is delegated by t-epic, and the
# contract's delegated phase rests on that statement.
missing=""
grep -qF 'Its brief names the skill to invoke, that it is delegated by t-epic,' "$E" || missing="$missing [t-epic brief]"
for phrase in 'A phase is delegated only when its brief says it is delegated by t-epic' \
  'and under t-epic that it is delegated by t-epic, never a builder'"'"'s account'; do
  grep -qF -- "$phrase" "$PROSE/EPIC-CONTRACT.md" || missing="$missing [contract: $phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "every brief states that it is delegated by t-epic"
else
  nok "delegation is no longer stated:$missing"
fi

# Each phase skill gathers what applies only under t-epic into one closing
# paragraph that says so first; no earlier paragraph switches mode. Paragraphs
# are blank-line separated, so awk's paragraph mode prints one per line.
paragraphs() { awk 'BEGIN { RS = "" } { gsub(/[[:space:]]+/, " "); print }' "$1"; }
MODE='Delegated by|delegated by t-epic|under t-epic|within t-epic'
# Pass and stop cases on samples: a closing paragraph passes, an interleaved
# switch is caught.
printf 'Do the work.\n\nDelegated by t-epic, return\nquestions.\n' >"$TMP/closing.md"
printf 'Do the work; under t-epic,\nreturn questions.\n\nStop.\n' >"$TMP/interleaved.md"
closing_ok() { # file, first words of its closing paragraph
  [[ "$(paragraphs "$1" | tail -n 1)" == "$2"* ]] && ! paragraphs "$1" | sed '$d' | grep -qE "$MODE"
}
if closing_ok "$TMP/closing.md" 'Delegated by t-epic,' && ! closing_ok "$TMP/interleaved.md" 'Delegated by t-epic,'; then
  ok_test "the closing-paragraph check passes a closing paragraph and catches an interleaved one"
else
  nok "the closing-paragraph check misjudged its samples"
fi
for pair in 't-architect:Delegated by t-epic,' 't-code:Delegated by t-epic,' \
  't-spec:Run within t-epic'"'"'s session,' 't-ship:Run within t-epic'"'"'s session,'; do
  name="${pair%%:*}" first="${pair#*:}"
  if closing_ok "$BUNDLE/$name/SKILL.md" "$first"; then
    ok_test "$name keeps what applies under t-epic in its closing paragraph"
  else
    nok "$name interleaves what applies under t-epic, or its closing paragraph does not start '$first'"
  fi
done
if ! paragraphs "$BUNDLE/t-review/SKILL.md" | grep -qE "$MODE"; then
  ok_test "t-review has no mode that applies only under t-epic"
else
  nok "t-review switches mode under t-epic"
fi

for file in "$BUNDLE/EPIC-CONTRACT.md" "$BUNDLE"/t-*/SKILL.md; do
  if grep -qi -e codex -e claude "$file"; then
    nok "${file#"$ROOT/"} names a specific harness"
  else
    ok_test "${file#"$ROOT/"} is harness-neutral"
  fi
done

if [[ $FAIL -eq 0 ]]; then
  printf '%d assertions passed\n' "$PASS"
  exit 0
fi
printf '%d of %d assertions failed\n' "$FAIL" "$((PASS + FAIL))"
exit 1
