#!/usr/bin/env bash
set -euo pipefail

# Static checks on the skill bundle: every skill is named for its directory,
# reaches the shared contract through its own directory, and names no specific
# agent harness, so one copy works in any harness that loads SKILL.md skills;
# the contract asks the human one question at a time, through the harness's
# question tool when it has one.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE="$ROOT/skills/epic"

PASS=0
FAIL=0
ok_test() { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
nok() { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; }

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

if grep -q 'one question at a time' "$BUNDLE/EPIC-CONTRACT.md" &&
  grep -q 'selectable answers' "$BUNDLE/EPIC-CONTRACT.md"; then
  ok_test "the contract asks one question at a time through a question tool"
else
  nok "the contract no longer asks one question at a time through a question tool"
fi

# t-epic keeps the builder out of its own session, briefs fresh reviewers with
# nothing a builder wrote, gates delegation on the human's approval, proposes
# only fix or defer at triage, and bounds code rounds instead of re-reviewing.
E="$BUNDLE/t-epic/SKILL.md"
missing=""
for phrase in 't-architect or t-code in this session' 'never as a fork or copy of this conversation' \
  'never pass a subagent' 'Every review' 'spec.approved.md' 'Delegate' 'nothing while `cmp` finds' \
  'Propose only' 'fix or defer' 'Confirm separately each blocker or' 'allow two code rounds in all' \
  'only when the spec moved since the last one, never to settle' \
  'git -C <main> status --porcelain --untracked-files=all' 'After every review round, confirm' \
  'Record the human'"'"'s disposition of every finding' 'repair check of the findings triaged as fix'; do
  grep -qF -- "$phrase" "$E" || missing="$missing [t-epic: $phrase]"
done
for phrase in 'cannot reach the human' 'never messages another agent' 'does not inherit another'; do
  grep -qF -- "$phrase" "$BUNDLE/EPIC-CONTRACT.md" || missing="$missing [contract: $phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "t-epic keeps its gates, reviewer briefs and round budget"
else
  nok "t-epic drifted:$missing"
fi

# A harness may refuse a subagent's report-like file, so a delegated coder
# returns its summary as text and t-epic saves it, at code and at repair.
missing=""
grep -qF 'Delegated by t-epic, do not write the file' "$BUNDLE/t-code/SKILL.md" ||
  missing="$missing [t-code: returns the summary]"
for phrase in 'save that text unchanged as `.epics/<title>/summary.md`' 'save a summary it' \
  'and saving the coder'"'"'s summary'; do
  grep -qF -- "$phrase" "$E" || missing="$missing [t-epic: $phrase]"
done
grep -qF 't-epic saves that text unchanged as `summary.md`' "$BUNDLE/EPIC-CONTRACT.md" ||
  missing="$missing [contract: t-epic saves the summary]"
if [[ -z "$missing" ]]; then
  ok_test "a delegated coder returns its summary and t-epic saves it"
else
  nok "the delegated summary drifted:$missing"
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
