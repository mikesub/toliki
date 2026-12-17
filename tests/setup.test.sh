#!/usr/bin/env bash
set -euo pipefail

# Runs setup.sh from a throwaway Git copy of this checkout against throwaway
# homes, so commits, uncommitted edits and removed skills can be exercised.
# The lead agent is released the same way, as one marked file for Claude Code
# and one generated TOML file for Codex, and no agent file setup did not
# install is overwritten or removed. Fake claude, codex and agy sit first on
# PATH and record any call, since setup never needs any of the CLIs.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0
ok_test() { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
nok() { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; }
assert_absent() {
  if [[ ! -e "$2" && ! -L "$2" ]]; then ok_test "$1"; else nok "$1 ($2 remains)"; fi
}
assert_exists() {
  if [[ -e "$2" || -L "$2" ]]; then ok_test "$1"; else nok "$1 ($2 is missing)"; fi
}
assert_regular() {
  if [[ -f "$2" && ! -L "$2" ]]; then ok_test "$1"; else nok "$1 ($2 is not a regular file)"; fi
}
assert_contains() {
  if [[ "$2" == *"$3"* ]]; then ok_test "$1"; else nok "$1 (missing: $3)"; fi
}
assert_not_contains() {
  if [[ "$2" != *"$3"* ]]; then ok_test "$1"; else nok "$1 (unexpected: $3)"; fi
}
assert_eq() {
  if [[ "$2" == "$3" ]]; then ok_test "$1"; else nok "$1 (wanted $3, got $2)"; fi
}

mkdir -p "$TMP/bin"
for cli in claude codex agy; do
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s/cli-calls"\nexit 99\n' "$TMP" > "$TMP/bin/$cli"
  chmod +x "$TMP/bin/$cli"
done
export PATH="$TMP/bin:$PATH"
# A caller's Git environment (a hook's GIT_DIR) must not reach the fixture repository.
unset $(git rev-parse --local-env-vars) XDG_CONFIG_HOME
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=Fixture GIT_AUTHOR_EMAIL=fixture@example.invalid
export GIT_COMMITTER_NAME=Fixture GIT_COMMITTER_EMAIL=fixture@example.invalid

# A Git copy of this checkout's setup, skills and agents, links included.
REPO="$TMP/repo"
mkdir -p "$REPO"
cp "$ROOT/setup.sh" "$REPO/"
cp -R "$ROOT/skills" "$ROOT/agents" "$REPO/"
git -C "$REPO" init -q -b main
git -C "$REPO" add -A
git -C "$REPO" commit -q -m "Fixture release"
commit() { git -C "$REPO" add -A && git -C "$REPO" commit -q -m "$1"; }

SKILLS="t-architect t-code t-epic t-live t-review t-ship t-spec"
OUT=""
RC=0
setup() { # home, args...
  local home="$1"
  shift
  RC=0
  OUT="$(HOME="$home" bash "$REPO/setup.sh" "$@" 2>&1)" || RC=$?
}
assert_installed() { # skill dir, label
  local name
  for name in $SKILLS; do
    if [[ -d "$1/$name" && ! -L "$1/$name" ]] && diff -r -x .toliki-install "$REPO/skills/epic/$name" "$1/$name" >/dev/null; then
      ok_test "$2 $name is a copy of the release"
    else
      nok "$2 $name is not a copy of the release"
    fi
  done
}

printf '\nfresh home: self-contained copies for every harness\n'
H="$TMP/fresh"
setup "$H"
assert_eq "exits zero" "$RC" 0
assert_installed "$H/.claude/skills" "Claude"
assert_installed "$H/.agents/skills" "Codex"
assert_installed "$H/.gemini/config/skills" "Antigravity"
assert_regular "the shared contract is copied, not linked" "$H/.claude/skills/t-spec/EPIC-CONTRACT.md"
assert_regular "each skill carries its own contract" "$H/.agents/skills/t-ship/EPIC-CONTRACT.md"
assert_regular "the Antigravity copy carries its own contract" "$H/.gemini/config/skills/t-epic/EPIC-CONTRACT.md"
assert_contains "the Antigravity marker names the released commit" "$(cat "$H/.gemini/config/skills/t-epic/.toliki-install")" "commit=$(git -C "$REPO" rev-parse HEAD)"
assert_contains "the marker names the released commit" "$(cat "$H/.claude/skills/t-spec/.toliki-install")" "commit=$(git -C "$REPO" rev-parse HEAD)"
assert_absent "installs no Antigravity agent" "$H/.gemini/config/agents"
# The Claude Code agent is the released file plus its marker line, and the
# Codex agent is a TOML file with the same name, description and instructions.
without_marker() { sed '$d' "$1"; }
LEAD="$H/.claude/agents/lead.md" LEAD_TOML="$H/.codex/agents/lead.toml"
assert_regular "the Claude agent is installed" "$LEAD"
assert_regular "the Codex agent is installed" "$LEAD_TOML"
assert_eq "the Claude agent is the released file" "$(without_marker "$LEAD")" "$(cat "$REPO/agents/lead.md")"
assert_eq "the Claude agent ends with the marker naming the released commit" "$(tail -n 1 "$LEAD")" \
  "<!-- .toliki-install source=$REPO commit=$(git -C "$REPO" rev-parse HEAD) -->"
assert_eq "the Codex agent ends with the marker naming the released commit" "$(tail -n 1 "$LEAD_TOML")" \
  "# .toliki-install source=$REPO commit=$(git -C "$REPO" rev-parse HEAD)"
assert_eq "the Codex agent names itself first" "$(sed -n 1p "$LEAD_TOML")" 'name = "lead"'
assert_eq "the Codex agent carries the description" "$(sed -n 2p "$LEAD_TOML")" \
  "description = \"$(sed -n 's/^description: //p' "$REPO/agents/lead.md")\""
assert_eq "the Codex agent's instructions open on line 3" "$(sed -n 3p "$LEAD_TOML")" 'developer_instructions = """'
# The instructions are the body, with backslashes and quotes escaped for a
# TOML basic string; undoing the escapes gives the body back.
toml_body() { sed -e '1,3d' "$1" | sed -e '$d' | sed -e '$d' | sed -e 's/\\"/"/g' -e 's/\\\\/\\/g'; }
md_body() { awk 'NR > 1 && $0 == "---" && !done { done = 1; getline; next } done { print }' "$1"; }
assert_eq "the Codex agent's instructions are the released body" "$(toml_body "$LEAD_TOML")" "$(md_body "$REPO/agents/lead.md")"
assert_eq "and close before the marker" "$(without_marker "$LEAD_TOML" | tail -n 1)" '"""'
assert_not_contains "the Codex agent carries no frontmatter" "$(cat "$LEAD_TOML")" "name: lead"
setup "$H"
assert_eq "second run exits zero" "$RC" 0
assert_contains "second run changes nothing" "$OUT" "nothing changed"
assert_contains "second run finds the Claude agent current" "$OUT" "~/.claude/agents up to date: lead.md"
assert_contains "second run finds the Codex agent current" "$OUT" "~/.codex/agents up to date: lead.toml"

printf '\nonly committed changes are released\n'
printf '\nWork in progress.\n' >> "$REPO/skills/epic/t-spec/SKILL.md"
setup "$H"
assert_eq "an uncommitted edit does not block" "$RC" 0
assert_contains "warns that the edit is not installed" "$OUT" "uncommitted changes under skills/epic are not installed"
assert_not_contains "the installed copy keeps the release" "$(cat "$H/.claude/skills/t-spec/SKILL.md")" "Work in progress."
commit "Refine t-spec"
setup "$H"
assert_eq "the release exits zero" "$RC" 0
assert_contains "reports the update" "$OUT" "updated ~/.claude/skills/t-spec"
assert_contains "the installed Claude copy is updated" "$(cat "$H/.claude/skills/t-spec/SKILL.md")" "Work in progress."
assert_contains "the installed Codex copy is updated" "$(cat "$H/.agents/skills/t-spec/SKILL.md")" "Work in progress."
assert_contains "the installed Antigravity copy is updated" "$(cat "$H/.gemini/config/skills/t-spec/SKILL.md")" "Work in progress."
assert_not_contains "unchanged skills are not rewritten" "$OUT" "updated ~/.claude/skills/t-code"
printf 'Shared rule.\n' >> "$REPO/skills/epic/EPIC-CONTRACT.md"
commit "Extend the contract"
setup "$H"
assert_contains "a shared contract change updates every skill" "$(cat "$H/.agents/skills/t-review/EPIC-CONTRACT.md")" "Shared rule."
assert_contains "the marker follows the new release" "$(cat "$H/.agents/skills/t-review/.toliki-install")" "commit=$(git -C "$REPO" rev-parse HEAD)"

printf '\nonly committed agent changes are released, and quotes and backslashes are escaped for Codex\n'
printf '\nSay "done" and print a\\b.\n' >> "$REPO/agents/lead.md"
setup "$H"
assert_eq "an uncommitted agent edit does not block" "$RC" 0
assert_contains "warns that the agent edit is not installed" "$OUT" "uncommitted changes under agents are not installed"
assert_not_contains "the installed agent keeps the release" "$(cat "$LEAD")" 'Say "done"'
commit "Refine the lead agent"
setup "$H"
assert_eq "the agent release exits zero" "$RC" 0
assert_contains "reports the Claude agent update" "$OUT" "updated ~/.claude/agents/lead.md"
assert_contains "reports the Codex agent update" "$OUT" "updated ~/.codex/agents/lead.toml"
assert_contains "the installed Claude agent is updated" "$(cat "$LEAD")" 'Say "done" and print a\b.'
assert_contains "the Codex agent escapes quotes and backslashes" "$(cat "$LEAD_TOML")" 'Say \"done\" and print a\\b.'
assert_eq "the escaped instructions are still the released body" "$(toml_body "$LEAD_TOML")" "$(md_body "$REPO/agents/lead.md")"
assert_contains "the agent marker follows the new release" "$(tail -n 1 "$LEAD")" "commit=$(git -C "$REPO" rev-parse HEAD)"
assert_not_contains "unchanged skills are not rewritten by an agent release" "$OUT" "updated ~/.claude/skills"

printf '\nagents removed from the release are removed; other agents stay\n'
printf -- '---\nname: mine\n---\nMine.\n' > "$H/.claude/agents/mine.md"
printf 'name = "mine"\n' > "$H/.codex/agents/mine.toml"
git -C "$REPO" rm -rq agents
commit "Retire the lead agent"
setup "$H"
assert_eq "exits zero" "$RC" 0
assert_absent "removes the retired Claude agent" "$LEAD"
assert_absent "removes the retired Codex agent" "$LEAD_TOML"
assert_eq "preserves a user's Claude agent" "$(cat "$H/.claude/agents/mine.md")" "$(printf -- '---\nname: mine\n---\nMine.')"
assert_eq "preserves a user's Codex agent" "$(cat "$H/.codex/agents/mine.toml")" 'name = "mine"'
assert_exists "keeps the skills when no agent is released" "$H/.claude/skills/t-code/SKILL.md"
git -C "$REPO" revert --no-edit HEAD >/dev/null
setup "$H"
assert_regular "a restored agent is installed again" "$LEAD"

printf '\nan agent whose frontmatter does not name its file is not released\n'
H="$TMP/bad-agent"
sed 's/^name: lead$/name: other/' "$REPO/agents/lead.md" > "$REPO/agents/lead.md.new" && mv "$REPO/agents/lead.md.new" "$REPO/agents/lead.md"
commit "Misname the lead agent"
setup "$H"
assert_eq "exits non-zero" "$RC" 1
assert_contains "reports the agent" "$OUT" "agents/lead.md needs frontmatter with a description and a name that matches its file name"
assert_absent "installs nothing" "$H/.claude"
git -C "$REPO" revert --no-edit HEAD >/dev/null

printf '\nskills removed from the release are removed; other content stays\n'
H="$TMP/fresh"
mkdir -p "$H/.claude/skills/mine" "$H/.gemini/config/skills/mine"
printf 'mine\n' > "$H/.claude/skills/mine/SKILL.md"
printf 'mine\n' > "$H/.gemini/config/skills/mine/SKILL.md"
git -C "$REPO" rm -rq skills/epic/t-architect
commit "Retire t-architect"
setup "$H"
assert_eq "exits zero" "$RC" 0
assert_absent "removes the retired Claude copy" "$H/.claude/skills/t-architect"
assert_absent "removes the retired Codex copy" "$H/.agents/skills/t-architect"
assert_absent "removes the retired Antigravity copy" "$H/.gemini/config/skills/t-architect"
assert_exists "preserves a user skill" "$H/.claude/skills/mine/SKILL.md"
assert_exists "preserves a user's Antigravity skill" "$H/.gemini/config/skills/mine/SKILL.md"
assert_exists "keeps the released skills" "$H/.claude/skills/t-code/SKILL.md"
git -C "$REPO" revert --no-edit HEAD >/dev/null

printf '\ncontent this setup did not install is never overwritten\n'
H="$TMP/foreign"
mkdir -p "$H/.claude/skills/t-code" "$TMP/elsewhere/t-review"
printf 'owned elsewhere\n' > "$H/.claude/skills/t-code/marker"
ln -s "$TMP/elsewhere/t-review" "$H/.claude/skills/t-review"
setup "$H"
assert_eq "exits non-zero while blocked" "$RC" 1
assert_exists "keeps the foreign directory" "$H/.claude/skills/t-code/marker"
assert_absent "adds nothing into it" "$H/.claude/skills/t-code/SKILL.md"
assert_eq "keeps the link" "$(readlink "$H/.claude/skills/t-review")" "$TMP/elsewhere/t-review"
assert_absent "writes nothing through the link" "$TMP/elsewhere/t-review/SKILL.md"
assert_contains "reports the blocker" "$OUT" "~/.claude/skills/t-code exists and wasn't installed by this setup"
assert_exists "still installs the other skills" "$H/.claude/skills/t-spec/SKILL.md"
assert_installed "$H/.agents/skills" "still installs Codex"
assert_installed "$H/.gemini/config/skills" "still installs Antigravity"

printf '\nan agent this setup did not install is never overwritten\n'
H="$TMP/foreign-agent"
mkdir -p "$H/.claude/agents" "$H/.codex/agents" "$TMP/elsewhere"
printf -- '---\nname: lead\n---\nMy own lead.\n' > "$H/.claude/agents/lead.md"
printf 'theirs\n' > "$TMP/elsewhere/lead.toml"
ln -s "$TMP/elsewhere/lead.toml" "$H/.codex/agents/lead.toml"
setup "$H"
assert_eq "exits non-zero while blocked" "$RC" 1
assert_eq "keeps the foreign Claude agent" "$(cat "$H/.claude/agents/lead.md")" "$(printf -- '---\nname: lead\n---\nMy own lead.')"
assert_eq "keeps the link" "$(readlink "$H/.codex/agents/lead.toml")" "$TMP/elsewhere/lead.toml"
assert_eq "writes nothing through the link" "$(cat "$TMP/elsewhere/lead.toml")" "theirs"
assert_contains "reports the Claude blocker" "$OUT" "~/.claude/agents/lead.md exists and wasn't installed by this setup"
assert_contains "reports the Codex blocker" "$OUT" "~/.codex/agents/lead.toml exists and wasn't installed by this setup"
assert_installed "$H/.claude/skills" "Claude skills are still installed"
# A file that only mentions the marker in its text, not as its last line, is
# not this setup's either.
H="$TMP/marker-in-text"
mkdir -p "$H/.claude/agents"
printf -- '---\nname: lead\n---\n<!-- .toliki-install source=x commit=y -->\nMy own lead.\n' > "$H/.claude/agents/lead.md"
setup "$H"
assert_eq "a marker that is not the last line blocks" "$RC" 1
assert_contains "and the file is left alone" "$(cat "$H/.claude/agents/lead.md")" "My own lead."
assert_regular "the Codex agent is still installed" "$H/.codex/agents/lead.toml"

H="$TMP/agents-file"
mkdir -p "$H/.codex"
printf 'not a directory\n' > "$H/.codex/agents"
setup "$H"
assert_eq "a non-directory agent dir blocks" "$RC" 1
assert_eq "and is left alone" "$(cat "$H/.codex/agents")" "not a directory"
assert_regular "the Claude agent is still installed" "$H/.claude/agents/lead.md"

printf '\nan Antigravity skill this setup did not install is never overwritten\n'
H="$TMP/foreign-antigravity"
mkdir -p "$H/.gemini/config/skills/t-ship"
printf 'owned elsewhere\n' > "$H/.gemini/config/skills/t-ship/SKILL.md"
printf '{"keep":true}\n' > "$H/.gemini/config/config.json"
setup "$H"
assert_eq "exits non-zero while blocked" "$RC" 1
assert_eq "keeps the foreign skill" "$(cat "$H/.gemini/config/skills/t-ship/SKILL.md")" "owned elsewhere"
assert_absent "marks nothing it does not own" "$H/.gemini/config/skills/t-ship/.toliki-install"
assert_contains "reports the blocker" "$OUT" "~/.gemini/config/skills/t-ship exists and wasn't installed by this setup"
assert_exists "still installs the other Antigravity skills" "$H/.gemini/config/skills/t-spec/SKILL.md"
assert_eq "leaves the rest of the Antigravity config alone" "$(cat "$H/.gemini/config/config.json")" '{"keep":true}'
assert_installed "$H/.claude/skills" "Claude is still installed"

H="$TMP/file"
mkdir -p "$H/.agents"
printf 'not a directory\n' > "$H/.agents/skills"
setup "$H"
assert_eq "a non-directory skill dir blocks" "$RC" 1
assert_eq "and is left alone" "$(cat "$H/.agents/skills")" "not a directory"
assert_installed "$H/.claude/skills" "Claude is still installed"

printf '\narguments\n'
setup "$TMP/args" --help
assert_eq "--help exits zero" "$RC" 0
assert_absent "--help changes nothing" "$TMP/args/.claude"
setup "$TMP/args" extra
assert_eq "an unknown argument is refused" "$RC" 1
assert_absent "a refusal changes nothing" "$TMP/args/.claude"

assert_absent "never calls an agent CLI" "$TMP/cli-calls"

if [[ $FAIL -eq 0 ]]; then
  printf '%d assertions passed\n' "$PASS"
  exit 0
fi
printf '%d of %d assertions failed\n' "$FAIL" "$((PASS + FAIL))"
exit 1
