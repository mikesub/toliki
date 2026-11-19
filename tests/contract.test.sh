#!/usr/bin/env bash
set -euo pipefail

# Checks that the git commands the contract and t-ship prescribe do what the
# prose claims: ship's untracked-file check sees every untracked file but not
# the ignored handovers, `commit -a` commits exactly what the fingerprint
# covers, where a plain commit can leave reviewed edits behind, and the
# contract's own fingerprint command ignores diff config that would hide an
# edit or make the same change hash differently, and the landing gate's checks
# and merge refuse each way of landing the wrong thing, ship's rebase never
# stashes, and cleanup's listing and archive checks see what worktree removal
# would silently delete. The contract's verification run keeps the command's
# own exit status, which a pipe would lose. Creating an epic refuses a title an
# earlier epic's archive holds, which Git alone would reuse and ship's landed
# shortcut would take for landed, and that shortcut trusts an archived ship.md
# only once no worktree is left on the branch. Ship's own rebase, landing and
# cleanup commands are stated once, in t-ship, and not again in the contract.
# The records gates read are literal lines in code blocks of the file that owns
# them, and t-epic's main checkout guard is one hash that sees both a second
# edit and a new untracked file. A full review accounts for every numbered
# requirement in one line each, and t-epic's round check and ship's step 1
# catch a requirement it left out.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUNDLE="$ROOT/skills/epic"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/toliki-contract.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
# A caller's Git environment (a hook's GIT_DIR, a config outside $HOME) must not reach these repositories.
unset $(git rev-parse --local-env-vars) XDG_CONFIG_HOME
export HOME="$TMP/home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$TMP/home/.gitconfig"
mkdir -p "$HOME"
git config --global user.name test
git config --global user.email test@example.invalid
git config --global init.defaultBranch main
cd "$TMP"

PASS=0
FAIL=0
ok_test() { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
nok() { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; }

# Prose wraps anywhere, so wording checks grep flat copies of the bundle's
# Markdown in which every run of whitespace, newlines included, is one space:
# $PROSE mirrors $BUNDLE. Checks that need real lines read $BUNDLE.
flatten() { mkdir -p "$(dirname "$2")" && LC_ALL=C tr -s '[:space:]' ' ' <"$1" >"$2"; }
PROSE="$TMP/prose"
for file in "$BUNDLE"/*.md "$BUNDLE"/t-*/SKILL.md; do
  flatten "$file" "$PROSE/${file#"$BUNDLE/"}"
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

# A literal line a test reads, a record's template or a command, sits in a
# fenced code block of the real file: code_lines prints every code-block line,
# indentation aside, that starts with $2, and code_line insists on exactly one.
code_lines() {
  awk -v want="$2" '
    { line = $0; sub(/^[[:space:]]+/, "", line) }
    line ~ /^```/ { inside = !inside; next }
    inside && index(line, want) == 1 { print line }' "$1"
}
code_line() {
  local found
  found="$(code_lines "$1" "$2")"
  [[ -n "$found" && "$(printf '%s\n' "$found" | wc -l)" -eq 1 ]] && printf '%s\n' "$found"
}
# Pass case: a line in an indented code block is found whole. Stop cases: the
# same words in prose, or a prefix two code lines share, are not one line.
printf -- 'Commit: in prose\n\n   ```text\n   Commit: <commit>\n   Change: one\n   Change: two\n   ```\n' >"$TMP/lines.md"
if [[ "$(code_line "$TMP/lines.md" 'Commit: ')" == 'Commit: <commit>' ]] &&
  ! code_line "$TMP/lines.md" 'Commit: in' >/dev/null && ! code_line "$TMP/lines.md" 'Change: ' >/dev/null; then
  ok_test "a code-block line is read whole, and prose or a shared prefix is not one line"
else
  nok "the code-block line reader misread its sample"
fi
# fill replaces each <name> in a template with its value: fill line name=value...
fill() {
  local line="$1" pair
  shift
  for pair in "$@"; do line="${line//<${pair%%=*}>/${pair#*=}}"; done
  printf '%s\n' "$line"
}
COMMIT_LINE="$(code_line "$BUNDLE/t-ship/SKILL.md" 'Commit: ' || true)"
VERIFIED="$(code_line "$BUNDLE/EPIC-CONTRACT.md" 'Verified: ' || true)"

UNTRACKED='git -C <worktree> status --porcelain --untracked-files=all'
if grep -qF "$UNTRACKED" "$PROSE/t-ship/SKILL.md" &&
  grep -qF 'git -C <worktree> commit -a' "$PROSE/t-ship/SKILL.md"; then
  ok_test "t-ship prescribes the untracked check and commit -a"
else
  nok "t-ship no longer names the untracked check or commit -a"
fi
if grep -q 'fingerprint immediately before and after' "$PROSE/EPIC-CONTRACT.md"; then
  ok_test "the contract fingerprints verification before and after"
else
  nok "the contract no longer fingerprints verification before and after"
fi

# The fingerprint command is evaluated, so it is read as the one line of the
# contract's code block that holds it.
EMPTY=e69de29bb2d1d6434b8b29ae775ad8c2e48c5391
FINGERPRINT="$(grep -F 'diff --binary' "$BUNDLE/EPIC-CONTRACT.md" | sed 's/<worktree>/"$WT"/g')"
if [[ "$(printf '%s\n' "$FINGERPRINT" | wc -l)" -eq 1 && "$FINGERPRINT" == *'merge-base main HEAD'* ]] &&
  grep -qF "$EMPTY" "$BUNDLE/EPIC-CONTRACT.md"; then
  ok_test "the contract gives one self-contained fingerprint command and the empty hash"
else
  nok "the contract fingerprint command is missing, ambiguous or carries its base over"
fi
fingerprint() { local WT="$1"; eval "$FINGERPRINT"; }
untracked() { git -C "$1" status --porcelain --untracked-files=all | grep '^??' || true; }

new_epic() {
  local repo="$TMP/$1"
  git init -q "$repo"
  printf 'one\n' >"$repo/app.txt"
  git -C "$repo" add app.txt
  git -C "$repo" commit -qm base
  git -C "$repo" checkout -qb epic/demo
  printf '/.epics/\n' >>"$repo/$(git -C "$repo" rev-parse --git-path info/exclude)"
  mkdir -p "$repo/.epics/demo"
  printf 'spec\n' >"$repo/.epics/demo/spec.md"
  printf '%s\n' "$repo"
}

# Stop case: an untracked file is listed even when status hides untracked files.
repo="$(new_epic hidden)"
git -C "$repo" config status.showUntrackedFiles no
printf 'helper\n' >"$repo/helper.txt"
if [[ -n "$(untracked "$repo")" ]]; then
  ok_test "the untracked check lists a file that showUntrackedFiles=no hides"
else
  nok "the untracked check missed an untracked file"
fi

# Pass case: ignored handovers alone leave the check empty.
repo="$(new_epic clean)"
printf 'two\n' >"$repo/app.txt"
if [[ -z "$(untracked "$repo")" ]]; then
  ok_test "ignored handovers leave the untracked check empty"
else
  nok "the untracked check lists ignored handovers"
fi

# A reviewed edit left unstaged: commit -a lands it, a plain commit does not.
for mode in plain all; do
  repo="$(new_epic "commit-$mode")"
  printf 'helper\n' >"$repo/helper.txt"
  git -C "$repo" add helper.txt
  printf 'two\n' >"$repo/app.txt"
  reviewed="$(fingerprint "$repo")"
  if [[ "$mode" == all ]]; then
    git -C "$repo" commit -qam epic
  else
    git -C "$repo" commit -qm epic
  fi
  committed="$(git -C "$repo" diff --binary main HEAD | git hash-object --stdin)"
  if [[ "$mode" == all && "$committed" == "$reviewed" && "$(fingerprint "$repo")" == "$reviewed" ]]; then
    ok_test "commit -a commits exactly the fingerprinted change"
  elif [[ "$mode" == plain && "$committed" != "$reviewed" && "$(fingerprint "$repo")" == "$reviewed" ]]; then
    ok_test "a plain commit can miss an edit the worktree fingerprint still shows"
  else
    nok "commit mode $mode: committed $committed, reviewed $reviewed"
  fi
done

# A verify step that rewrites a tracked file changes the fingerprint.
repo="$(new_epic rewrite)"
printf 'two\n' >"$repo/app.txt"
before="$(fingerprint "$repo")"
printf 'formatted\n' >"$repo/app.txt"
if [[ "$(fingerprint "$repo")" != "$before" ]]; then
  ok_test "a verification run that rewrites a tracked file is not green"
else
  nok "a rewritten tracked file kept the fingerprint"
fi

# Lost base: everything staged, so a diff whose base went missing is empty.
repo="$(new_epic lost-base)"
printf 'two\n' >"$repo/app.txt"
git -C "$repo" add app.txt
BASE=""
lost="$(git -C "$repo" diff --binary $BASE | git hash-object --stdin)"
if [[ "$lost" == "$EMPTY" && "$(fingerprint "$repo")" != "$EMPTY" ]]; then
  ok_test "a lost base hashes as empty input while the contract command does not"
else
  nok "lost base $lost, contract command $(fingerprint "$repo")"
fi

# Hostile diff config: an external differ and a textconv that both hide content,
# colour, and mnemonic prefixes, which differ between worktree and commit diffs.
repo="$(new_epic hostile)"
printf '\000\002' >"$repo/blob.bin"
git -C "$repo" add blob.bin
git -C "$repo" commit -qm 'add blob'
git -C "$repo" branch -qf main HEAD
printf '\000\003' >"$repo/blob.bin"
printf 'two\n' >"$repo/app.txt"
clean="$(fingerprint "$repo")"
cat >"$TMP/hide-diff" <<'SH'
#!/bin/sh
echo "$1 changed"
SH
chmod +x "$TMP/hide-diff"
printf '* diff=hide\n' >"$repo/$(git -C "$repo" rev-parse --git-path info/attributes)"
git -C "$repo" config diff.external "$TMP/hide-diff"
git -C "$repo" config diff.hide.textconv 'sh -c "echo same" --'
git -C "$repo" config diff.mnemonicPrefix true
git -C "$repo" config color.diff always
configured="$(fingerprint "$repo")"
if [[ "$configured" == "$clean" ]]; then
  ok_test "diff config does not change the fingerprint"
else
  nok "diff config changed the fingerprint"
fi
printf '\000\004' >"$repo/blob.bin"
if [[ "$(fingerprint "$repo")" != "$configured" ]]; then
  ok_test "a binary edit changes the fingerprint despite a hiding differ"
else
  nok "a hiding differ kept the fingerprint after a binary edit"
fi
printf '\000\003' >"$repo/blob.bin"
git -C "$repo" commit -qam epic
if [[ "$(fingerprint "$repo")" == "$configured" ]]; then
  ok_test "committing keeps the fingerprint under diff config"
else
  nok "committing changed the fingerprint under diff config"
fi

# Landing gate: t-ship names the checks and the exact merge command.
MERGE='git -C <main> merge --ff-only --no-autostash --no-overwrite-ignore'
if grep -qF 'rev-list --count' "$PROSE/t-ship/SKILL.md" &&
  grep -qF 'git -C <main> branch --show-current' "$PROSE/t-ship/SKILL.md" &&
  grep -qF "$MERGE" "$PROSE/t-ship/SKILL.md"; then
  ok_test "t-ship names the landing checks and merge command"
else
  nok "t-ship lost a landing check or the merge command"
fi

# A main checkout with one epic commit in a worktree beside it.
new_landing() {
  local main="$TMP/$1/main"
  git init -q "$main"
  printf 'one\n' >"$main/app.txt"
  git -C "$main" add app.txt
  git -C "$main" commit -qm base
  git -C "$main" worktree add -q -b epic/demo "$TMP/$1/wt" main
  printf 'epic\n' >"$TMP/$1/wt/app.txt"
  git -C "$TMP/$1/wt" commit -qam epic
}
land() { git -C "$1" merge -q --ff-only --no-autostash --no-overwrite-ignore "$2" >/dev/null 2>&1; }

# Pass case: one commit above main, main checked out, and the merge lands it.
new_landing pass
main="$TMP/pass/main" wt="$TMP/pass/wt"
commit="$(git -C "$wt" rev-parse HEAD)"
if [[ "$(git -C "$wt" rev-list --count main..HEAD)" == 1 &&
  "$(git -C "$main" branch --show-current)" == main ]] &&
  land "$main" "$commit" && [[ "$(git -C "$main" rev-parse main)" == "$commit" ]]; then
  ok_test "the landing gate passes and fast-forwards one epic commit"
else
  nok "the landing gate did not land a single epic commit"
fi

# Stop case: skipping the conflicting epic commit leaves nothing above main.
new_landing skip
main="$TMP/skip/main" wt="$TMP/skip/wt"
printf 'main\n' >"$main/app.txt"
git -C "$main" commit -qam 'main moves'
git -C "$wt" rebase --no-autostash main >/dev/null 2>&1 || git -C "$wt" rebase --skip >/dev/null 2>&1
if [[ "$(git -C "$wt" rev-list --count main..HEAD)" == 0 ]]; then
  ok_test "the commit count catches a rebase --skip that dropped the epic"
else
  nok "rebase --skip left $(git -C "$wt" rev-list --count main..HEAD) commits above main"
fi

# Stop case: the main checkout is on another branch.
new_landing branch
git -C "$TMP/branch/main" checkout -qb elsewhere
if [[ "$(git -C "$TMP/branch/main" branch --show-current)" != main ]]; then
  ok_test "the branch check catches a main checkout on another branch"
else
  nok "the branch check missed a main checkout on another branch"
fi

# Stop case: the merge never overwrites ignored user data in the main checkout.
new_landing ignored
main="$TMP/ignored/main" wt="$TMP/ignored/wt"
printf 'generated\n' >"$wt/local.txt"
git -C "$wt" add local.txt
git -C "$wt" commit -q --amend --no-edit
printf 'local.txt\n' >>"$main/$(git -C "$main" rev-parse --git-path info/exclude)"
printf 'user data\n' >"$main/local.txt"
if ! land "$main" "$(git -C "$wt" rev-parse HEAD)" && [[ "$(cat "$main/local.txt")" == 'user data' ]]; then
  ok_test "the merge refuses to overwrite an ignored file in main"
else
  nok "the merge overwrote an ignored file in main"
fi

# Stop case: the merge never autostashes edits in the main checkout.
new_landing stash
main="$TMP/stash/main" wt="$TMP/stash/wt"
git -C "$main" config merge.autoStash true
printf 'dirty\n' >"$main/app.txt"
if ! land "$main" "$(git -C "$wt" rev-parse HEAD)" && [[ -z "$(git -C "$main" stash list)" ]] &&
  [[ "$(cat "$main/app.txt")" == dirty ]]; then
  ok_test "the merge refuses instead of autostashing edits in main"
else
  nok "the merge autostashed or lost edits in main"
fi

# Rebase: the contract gives ship the ownership of an interrupted rebase, and
# t-ship names the one rebase command and the ban on --skip.
if grep -qF 'git -C <worktree> rebase --no-autostash main' "$PROSE/t-ship/SKILL.md" &&
  grep -qF 'never `git rebase --skip`' "$PROSE/t-ship/SKILL.md" &&
  grep -q 'only ship' "$PROSE/EPIC-CONTRACT.md" &&
  ! grep -q 'Finish an interrupted rebase' "$PROSE/EPIC-CONTRACT.md"; then
  ok_test "the contract gives ship the rebase, and t-ship gives its command and the --skip ban"
else
  nok "the contract lost the rebase's owner, or t-ship the rebase command or the --skip ban"
fi

# A conflicting rebase is in progress: status reports it to every phase.
new_landing paused
main="$TMP/paused/main" wt="$TMP/paused/wt"
printf 'main\n' >"$main/app.txt"
git -C "$main" commit -qam 'main moves'
if ! git -C "$wt" rebase --no-autostash main >/dev/null 2>&1 &&
  git -C "$wt" status | grep -q 'rebase in progress'; then
  ok_test "status reports an interrupted rebase in the worktree"
else
  nok "status did not report the interrupted rebase"
fi

# Stop and pass cases under rebase.autoStash=true: an uncommitted edit makes
# the rebase refuse without stashing; once it is committed the rebase runs.
new_landing autostash
main="$TMP/autostash/main" wt="$TMP/autostash/wt"
printf 'other\n' >"$main/other.txt"
git -C "$main" add other.txt
git -C "$main" commit -qm 'main moves'
git -C "$wt" config rebase.autoStash true
printf 'wip\n' >>"$wt/app.txt"
if ! git -C "$wt" rebase --no-autostash main >/dev/null 2>&1 &&
  [[ -z "$(git -C "$wt" stash list)" && "$(tail -n 1 "$wt/app.txt")" == wip ]]; then
  ok_test "rebase --no-autostash refuses an uncommitted edit without stashing it"
else
  nok "rebase stashed or lost an uncommitted edit"
fi
git -C "$wt" commit -qa --amend --no-edit
if git -C "$wt" rebase --no-autostash main >/dev/null 2>&1 &&
  [[ "$(git -C "$wt" rev-list --count main..HEAD)" == 1 ]]; then
  ok_test "rebase --no-autostash runs on a clean worktree"
else
  nok "rebase --no-autostash failed on a clean worktree"
fi

# Findings: only a recorded acceptance clears a finding, and the landing gate
# checks findings, unmet requirements and open decisions alike. t-epic's triage
# proposal can accept only a minor finding; every other acceptance, a blocker's
# or major's included, is the human's.
if grep -qF '`code.md` dispositions' "$PROSE/t-ship/SKILL.md" &&
  grep -qF 'never clear a finding' "$PROSE/t-ship/SKILL.md" &&
  ! grep -qi -e 'silently clear' -e 'Resolve outstanding human' "$PROSE/t-ship/SKILL.md" &&
  grep -qF 'human'"'"'s explicit acceptance, or for a minor finding t-epic'"'"'s deferral on' "$PROSE/t-ship/SKILL.md" &&
  grep -qF 'Only a minor finding can be accepted on t-epic'"'"'s triage proposal; every other acceptance is the human'"'"'s' "$PROSE/EPIC-CONTRACT.md" &&
  grep -qF 'open finding, unmet requirement and open decision has a recorded acceptance' "$PROSE/t-ship/SKILL.md"; then
  ok_test "only a recorded acceptance clears findings, and t-epic's proposal accepts only minors"
else
  nok "ship can clear findings without a recorded acceptance, or t-epic's proposal can accept a blocker or major"
fi

# Review independence: a builder session never writes the review, the reviewer
# skips commit messages, and the recorded key is the one computed before reading.
R="$PROSE/t-review/SKILL.md"
if grep -qF 'stop without writing `review.md`' "$R" &&
  grep -qF 'was not launched by' "$R" && grep -qF 'was not launched by one' "$PROSE/EPIC-CONTRACT.md" &&
  grep -qF 'epic commit messages' "$R" &&
  grep -qF 'change key you computed before' "$R" && grep -qF 'never replace the recorded key' "$R" &&
  ! grep -qi 'self-review as independent' "$R"; then
  ok_test "t-review refuses builder sessions and records the key from before reading"
else
  nok "t-review lets a builder session review or records a moving key"
fi

# Verification command: one command, settled in the spec when the project
# names none, and no phase discovers its own.
if grep -qF 'Every full verification run uses' "$PROSE/EPIC-CONTRACT.md" &&
  grep -qF 'not name exactly one full verification' "$PROSE/t-spec/SKILL.md" &&
  ! grep -qi 'discover the' "$PROSE/EPIC-CONTRACT.md" "$PROSE/t-code/SKILL.md"; then
  ok_test "every phase runs the one verification command the spec can settle"
else
  nok "a phase still discovers its own verification command"
fi

# Verification status: only the command's own exit status counts. Without
# pipefail a pipe takes its last command's status, so a failing run trimmed
# through tail exits 0. The contract's redirected run exits with the command's
# own status, and with a failed cd's or a killed run's, where echoing the
# status afterwards would leave the shell's status 0. Its log lies in the
# ignored handover directory, so the worktree stays clean and the fingerprint
# unchanged, where a log beside the code is untracked and would stop ship.
C="$PROSE/EPIC-CONTRACT.md"
if grep -qF 'Only the command'"'"'s own exit status counts, so a run whose status came from anything else is not green' "$C" &&
  grep -qF '`<command> | tail` exits 0 when the command fails' "$C" &&
  grep -qF 'redirect it rather than pipe it' "$C" && grep -qF 'afterwards in a separate command' "$C" &&
  grep -qF '| `verification.log` | code and ship:' "$C"; then
  ok_test "the contract counts only the command's own exit status and redirects long output"
else
  nok "the contract lost the rule that only the command's own exit status counts"
fi
# The run is evaluated, so it is read as the one line of the contract's code
# block that holds it. A fresh sh, without pipefail, plays the agent's shell,
# and stand-ins play the verification command; one that kills itself plays a
# run a timeout kills.
run_line="$(grep -E '^cd <worktree> && <command> ' "$BUNDLE/EPIC-CONTRACT.md" || true)"
RUN="$(printf '%s\n' "$run_line" | sed -e 's|<worktree>|"$1"|g' -e 's|<title>|demo|g' -e 's|<command>|"$2"|g')"
status_of() { local rc=0; sh -c "$1" sh "$2" "$3" >"$TMP/run.out" 2>&1 || rc=$?; echo "$rc"; }
stand_in="$TMP/stand-in"
mkdir -p "$stand_in"
printf '#!/bin/sh\necho out\necho err >&2\nexit 3\n' >"$stand_in/fail"
printf '#!/bin/sh\necho out\necho err >&2\n' >"$stand_in/pass"
printf '#!/bin/sh\nkill -TERM $$\n' >"$stand_in/killed"
chmod +x "$stand_in/fail" "$stand_in/pass" "$stand_in/killed"
repo="$(new_epic verify)"
printf 'two\n' >"$repo/app.txt"
log="$repo/.epics/demo/verification.log"

piped="$(status_of 'cd "$1" && "$2" 2>&1 | tail -n 40' "$repo" "$stand_in/fail")"
if [[ "$piped" == 0 ]] && grep -qx err "$TMP/run.out"; then
  ok_test "a failing run trimmed through a pipe exits 0"
else
  nok "a failing command behind a pipe exited $piped, so the rule's reason is untested"
fi

# Stop case: a failing command.
failed="$(status_of "$RUN" "$repo" "$stand_in/fail")"
if [[ "$(printf '%s\n' "$RUN" | wc -l)" -eq 1 && "$RUN" == *'"$1"/.epics/demo/'* &&
  "$failed" == 3 && ! -s "$TMP/run.out" ]] && grep -qx out "$log" && grep -qx err "$log"; then
  ok_test "the contract's redirected run exits with a failing command's own status"
else
  nok "the contract's verification run is missing or ambiguous, or exited $failed for a command's 3"
fi

# Pass case: a passing command, whose log leaves the clean check empty and the
# fingerprint unchanged, where a log beside the code is untracked.
rm -f "$log"
before="$(fingerprint "$repo")"
passed="$(status_of "$RUN" "$repo" "$stand_in/pass")"
clean="$(untracked "$repo")"
beside="$(status_of 'cd "$1" && "$2" > verification.log 2>&1' "$repo" "$stand_in/pass")"
if [[ "$passed" == 0 && "$(fingerprint "$repo")" == "$before" && -z "$clean" ]] && grep -qx out "$log" &&
  [[ "$beside" == 0 && "$(untracked "$repo")" == '?? verification.log' ]]; then
  ok_test "a passing redirected run exits 0 and its log keeps the worktree clean"
else
  nok "a passing redirected run exited $passed, or its log changed the fingerprint or the clean check"
fi

# Stop cases: a failed cd and a killed run; an echoed status hides the kill.
no_cd="$(status_of "$RUN" "$TMP/no-worktree" "$stand_in/pass")"
killed="$(status_of "$RUN" "$repo" "$stand_in/killed")"
echoed="$(status_of "$RUN"'; echo "exit $?"' "$repo" "$stand_in/killed")"
if [[ "$no_cd" != 0 && "$killed" != 0 && "$echoed" == 0 ]] && grep -q '^exit [1-9]' "$TMP/run.out"; then
  ok_test "a failed cd or a killed run is not green, where an echoed status exits 0"
else
  nok "a failed cd exited $no_cd, a killed run $killed, an echoed killed run $echoed"
fi

# Resume after landing: ship.md is written just before the fast-forward, and a
# recorded commit already on main means only archive and clean up.
S="$PROSE/t-ship/SKILL.md"
if grep -qF 'the epic has' "$S" && grep -qF 'nothing to ship' "$S" &&
  ! grep -qi -e 'cleanup-only' -e 'the archive location' "$S" &&
  ! grep -qF 'cleanup outcome' "$PROSE/EPIC-CONTRACT.md"; then
  ok_test "t-ship detects a landed epic and ship.md claims nothing before it happens"
else
  nok "t-ship still writes ship.md early or misreads a landed epic"
fi

# A landed epic has an empty change, so only the recorded commit identifies it.
new_landing landed
main="$TMP/landed/main" wt="$TMP/landed/wt"
commit="$(git -C "$wt" rev-parse HEAD)"
land "$main" "$commit"
if [[ "$(fingerprint "$wt")" == "$EMPTY" ]] && git -C "$main" merge-base --is-ancestor "$commit" main; then
  ok_test "after landing the change is empty and main contains the recorded commit"
else
  nok "a landed epic did not show an empty change and a contained commit"
fi

# Title reuse: Git refuses only an existing branch or path, and ship removes
# both, so only the archive in the main checkout marks a title an earlier epic
# shipped under. The creation command is evaluated, so it is read as the one
# line of the contract's code block that holds it.
create_line="$(grep -F 'git -C <main> worktree add ' "$BUNDLE/EPIC-CONTRACT.md" || true)"
CREATE="$(printf '%s\n' "$create_line" | sed -e 's|<main>|"$1"|g' -e 's|<title>|"$2"|g' -e 's|<repo>|"$3"|g')"
create() { sh -c "$CREATE" sh "$1" "$2" "$(basename "$1")" >/dev/null 2>&1; }
has_branch() { git -C "$1" rev-parse -q --verify "refs/heads/epic/$2" >/dev/null; }
# A main checkout app whose epics live in worktrees/app beside it.
new_main() {
  local main="$TMP/$1/app"
  git init -q "$main"
  printf 'one\n' >"$main/app.txt"
  git -C "$main" add app.txt
  git -C "$main" commit -qm base
  printf '/.epics/\n' >>"$main/$(git -C "$main" rev-parse --git-path info/exclude)"
  printf '%s\n' "$main"
}
# Epic demo is created as the contract describes, and lands and is archived as
# t-ship describes; cleanup then stops before removing the worktree (archived),
# before deleting the branch (removed), or not at all (done). Prints the landed
# commit.
ship_demo() {
  local main="$1" wt commit
  wt="$(dirname "$main")/worktrees/app/demo"
  create "$main" demo || return 1
  mkdir -p "$wt/.epics/demo"
  printf 'first spec\n' >"$wt/.epics/demo/spec.md"
  printf 'first\n' >>"$wt/app.txt"
  git -C "$wt" commit -qam first || return 1
  commit="$(git -C "$wt" rev-parse HEAD)"
  {
    fill "$VERIFIED" status=0 fingerprint="$(fingerprint "$wt")" spec-hash="$(git -C "$wt" hash-object .epics/demo/spec.md)" command=true
    fill "$COMMIT_LINE" commit="$commit"
  } >"$wt/.epics/demo/ship.md"
  land "$main" "$commit" || return 1
  mkdir -p "$main/.epics/demo/releases/$commit"
  cp -R "$wt/.epics/demo/." "$main/.epics/demo/releases/$commit"
  diff -r "$wt/.epics/demo" "$main/.epics/demo/releases/$commit" >/dev/null || return 1
  if [[ "$2" != archived ]]; then git -C "$main" worktree remove "$wt" || return 1; fi
  if [[ "$2" == done ]]; then git -C "$main" branch -qd epic/demo || return 1; fi
  printf '%s\n' "$commit"
}
# Ship's landed check as t-ship states it: while Git lists a worktree on the
# epic's branch, only that worktree's own ship.md decides; an archived one
# decides only when no worktree is left. Prints the commit of a Commit: line
# that main contains.
landed_check() { # main, title
  local main="$1" wt ship commit
  wt="$(git -C "$main" worktree list --porcelain |
    awk -v branch="branch refs/heads/epic/$2" '/^worktree / { path = substr($0, 10) } $0 == branch { print path }')"
  if [[ -n "$wt" ]]; then
    set -- "$wt/.epics/$2/ship.md"
  else
    set -- "$main/.epics/$2/releases/"*/ship.md
  fi
  for ship in "$@"; do
    [[ -n "$COMMIT_LINE" && -f "$ship" ]] || continue
    commit="$(sed -n "s/^${COMMIT_LINE%<commit>}//p" "$ship" | tail -n 1)"
    if [[ -n "$commit" ]] && git -C "$main" merge-base --is-ancestor "$commit" main 2>/dev/null; then
      printf '%s\n' "$commit"
      return 0
    fi
  done
  return 1
}

# Stop case: epic demo shipped and was cleaned up, so creating demo again
# creates nothing.
main="$(new_main reuse)"
old="$(ship_demo "$main" done)" || old=""
wt="$TMP/reuse/worktrees/app/demo"
if [[ "$(printf '%s\n' "$create_line" | wc -l)" -eq 1 && -n "$old" && -f "$main/.epics/demo/releases/$old/ship.md" ]] &&
  ! has_branch "$main" demo && [[ ! -e "$wt" ]] &&
  ! create "$main" demo && ! has_branch "$main" demo && [[ ! -e "$wt" ]]; then
  ok_test "the creation command refuses a title an earlier epic archived, before creating anything"
else
  nok "the creation command is missing or ambiguous, or created an epic under an archived title"
fi

# Why: Git alone creates the epic again, and the new epic's real change sits
# beside an archived ship.md whose commit main contains, so an archived
# ship.md alone cannot tell the two epics apart.
if [[ -n "$old" ]] && git -C "$main" worktree add -q -b epic/demo "$wt" main 2>/dev/null &&
  printf 'second\n' >>"$wt/app.txt" && [[ "$(fingerprint "$wt")" != "$EMPTY" ]] &&
  grep -qF "$old" "$main/.epics/demo/releases/$old/ship.md" && git -C "$main" merge-base --is-ancestor "$old" main; then
  ok_test "Git alone reuses the title, and its archived commit on main looks landed beside a real change"
else
  nok "Git refused the reused title, or the archived commit did not look landed, so the stop case's reason is untested"
fi

# Stop case: that second epic is in flight in its own worktree, so only its own
# ship.md decides, and with no Commit: line main contains it has not landed,
# though the archived ship.md's commit is on main. Nor has it once its own
# ship.md names a commit main does not contain yet.
in_flight=0
landed_check "$main" demo >/dev/null || in_flight=$((in_flight + 1))
mkdir -p "$wt/.epics/demo"
git -C "$wt" commit -qam second
fill "$COMMIT_LINE" commit="$(git -C "$wt" rev-parse HEAD)" >"$wt/.epics/demo/ship.md"
landed_check "$main" demo >/dev/null || in_flight=$((in_flight + 1))
if [[ -n "$old" && "$in_flight" == 2 ]] && git -C "$main" merge-base --is-ancestor "$old" main; then
  ok_test "a second epic in flight under a used title is not taken as landed"
else
  nok "ship's landed check took an earlier epic's archived ship.md for an epic in flight"
fi

# Pass cases: a fresh title gets its worktree on its branch, and a spec the
# human keeps under a title in the main checkout is no archive.
mkdir -p "$main/.epics/drafted"
printf 'brought spec\n' >"$main/.epics/drafted/spec.md"
if create "$main" other && [[ "$(git -C "$TMP/reuse/worktrees/app/other" branch --show-current)" == epic/other ]] &&
  create "$main" drafted && [[ "$(git -C "$TMP/reuse/worktrees/app/drafted" branch --show-current)" == epic/drafted ]] &&
  [[ "$(cat "$main/.epics/drafted/spec.md")" == 'brought spec' ]]; then
  ok_test "a fresh title, or one with only a brought spec in main, gets its worktree"
else
  nok "the creation command refused a fresh title or a title with only a brought spec"
fi

# Stop case: cleanup preserves ignored files before it archives the handovers,
# so preserved files alone also mark a shipped title.
mkdir -p "$main/.epics/kept/preserved/c1"
printf 'TOKEN=kept\n' >"$main/.epics/kept/preserved/c1/.env"
if ! create "$main" kept && ! has_branch "$main" kept && [[ ! -e "$TMP/reuse/worktrees/app/kept" ]]; then
  ok_test "preserved files alone also refuse the title"
else
  nok "the creation command reused a title whose earlier epic left only preserved files"
fi

# Interrupted cleanup: a landed, archived epic keeps its worktree, or after the
# worktree's removal its branch. Creating creates and removes nothing, the
# branch or worktree marks an existing epic to resume rather than a used title,
# and ship's landed check still finds the commit: in the worktree's own ship.md
# while the worktree is left, in the archive once it is gone, when only the
# branch deletion remains.
main="$(new_main interrupted)"
landed="$(ship_demo "$main" archived)" || landed=""
wt="$TMP/interrupted/worktrees/app/demo"
worktrees="$(git -C "$main" worktree list --porcelain)"
if [[ -n "$landed" && "$worktrees" == *'branch refs/heads/epic/demo'* ]] && ! create "$main" demo &&
  [[ "$(landed_check "$main" demo)" == "$landed" ]] &&
  git -C "$main" worktree remove "$wt" && git -C "$main" branch -qd epic/demo; then
  ok_test "a landed epic whose cleanup stopped before worktree removal resumes and finishes"
else
  nok "a landed epic with its worktree left could not resume its cleanup"
fi
main="$(new_main removed)"
landed="$(ship_demo "$main" removed)" || landed=""
if [[ -n "$landed" ]] && has_branch "$main" demo && ! create "$main" demo && has_branch "$main" demo &&
  [[ ! -e "$TMP/removed/worktrees/app/demo" && "$(landed_check "$main" demo)" == "$landed" ]] &&
  git -C "$main" branch -qd epic/demo; then
  ok_test "a landed epic whose cleanup stopped before branch deletion resumes and finishes"
else
  nok "a landed epic with its branch left could not resume its cleanup"
fi

# Wording: the landed check reads the Commit: line of the worktree's own
# ship.md while a worktree is left, and an archived one only after.
missing=""
for phrase in 'While `git -C <main> worktree list --porcelain` lists a worktree on branch `epic/<title>`, only that worktree'"'"'s own `ship.md` decides' \
  'decides only when no worktree is left, and then all that remains is the branch deletion in step 5' \
  'If the `Commit:` line of the `ship.md` that decides names a commit main already contains'; do
  grep -qF -- "$phrase" "$PROSE/t-ship/SKILL.md" || missing="$missing [$phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "t-ship trusts an archived ship.md only when no worktree is left"
else
  nok "the landed check wording drifted:$missing"
fi

# Wording: a branch or path still means an existing epic; only with neither
# does an archive make a used title, which goes to the human.
missing=""
for phrase in 'If the branch or path already exists, do not create or remove anything: it is an existing epic to resume' \
  'With neither, an archive under the title means an earlier epic shipped under it' \
  'create nothing, leave the archive, and have the human choose another title'; do
  grep -qF -- "$phrase" "$PROSE/EPIC-CONTRACT.md" || missing="$missing [$phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "a used title goes to the human only when no branch or worktree is left"
else
  nok "title reuse wording drifted:$missing"
fi

# Several epic commits: the consented squash keeps the change and its
# fingerprint, uncommitted edits included, and leaves one commit above main.
S="$PROSE/t-ship/SKILL.md"
if grep -qF 'reset --soft "$(git -C <worktree>' "$S" &&
  grep -qF "The only reset is ship's \`reset --soft\` squash" "$PROSE/EPIC-CONTRACT.md"; then
  ok_test "t-ship squashes with reset --soft to a freshly computed base"
else
  nok "t-ship has no squash method, or the contract still bans every reset"
fi
new_landing squash
wt="$TMP/squash/wt"
printf 'more\n' >>"$wt/app.txt"
git -C "$wt" commit -qam second
printf 'wip\n' >>"$wt/app.txt"
before="$(fingerprint "$wt")"
git -C "$wt" reset -q --soft "$(git -C "$wt" merge-base main HEAD)"
git -C "$wt" commit -qam squashed
if [[ "$(git -C "$wt" rev-list --count main..HEAD)" == 1 && "$(fingerprint "$wt")" == "$before" &&
  -z "$(git -C "$wt" status --porcelain --untracked-files=all)" ]]; then
  ok_test "the squash leaves one commit with the fingerprint unchanged"
else
  nok "the squash changed the fingerprint or left more than one commit"
fi

# Wording that phases rely on: one definition of the change, design-time spec
# changes, baseline failures that block, and no restated or undefined rules.
C="$PROSE/EPIC-CONTRACT.md"
missing=""
for phrase in 'each new file when you create it' 'If design or implementation exposes' \
  'A failure that already exists on main still' \
  'Whichever phase is invoked first with a spec but' '`<repo>` is the main checkout'; do
  grep -qF -- "$phrase" "$C" || missing="$missing [$phrase]"
done
grep -qF '`spec.md` changes the human explicitly approves' "$PROSE/t-architect/SKILL.md" || missing="$missing [architect spec]"
grep -qF 'unstaged edits plus staged new files' "$PROSE/t-review/SKILL.md" || missing="$missing [review change]"
grep -qF 't-spec creates the worktree' "$PROSE/README.md" || missing="$missing [README creates]"
for stale in 'relying on that baseline' 'prewritten spec' 'release' 'Installing' 'existing local spec' 'Ignored files never block'; do
  if grep -qwF -- "$stale" "$PROSE"/t-*/SKILL.md; then missing="$missing [stale: $stale]"; fi
done
if [[ -z "$missing" ]]; then
  ok_test "the change, baselines and phase rules are each stated once and defined"
else
  nok "wording drifted:$missing"
fi

# t-ship's steps: resume a rebase in step 3, find a landed epic's ship.md in
# the archive before needing the worktree, and report preserved files; the
# reviewer's focused tests never count as the full verification.
missing=""
S="$PROSE/t-ship/SKILL.md"
for phrase in 'If a rebase is in progress,' 'Finish a rebase in progress' \
  'under `<main>/.epics/<title>/releases/`' 'archive and preserved paths'; do
  grep -qF -- "$phrase" "$S" || missing="$missing [t-ship: $phrase]"
done
grep -qF -- '--abort` when a conflict' "$S" || missing="$missing [t-ship abort]"
grep -qF 'never make the change green' "$PROSE/t-review/SKILL.md" || missing="$missing [review tests]"
grep -qF 'full verification command yourself' "$PROSE/t-review/SKILL.md" && missing="$missing [review full run]"
grep -qF 'owned files' "$PROSE/t-architect/SKILL.md" && missing="$missing [architect units]"
if [[ -z "$missing" ]]; then
  ok_test "t-ship's steps, review's focused tests and the trimmed design hold"
else
  nok "restructure drifted:$missing"
fi

# Aborting a conflicting rebase restores the epic commit with nothing paused.
new_landing abort
main="$TMP/abort/main" wt="$TMP/abort/wt"
commit="$(git -C "$wt" rev-parse HEAD)"
printf 'main\n' >"$main/app.txt"
git -C "$main" commit -qam 'main moves'
git -C "$wt" rebase --no-autostash main >/dev/null 2>&1 || git -C "$wt" rebase --abort
if [[ "$(git -C "$wt" rev-parse HEAD)" == "$commit" ]] && ! git -C "$wt" status | grep -q 'rebase in progress'; then
  ok_test "rebase --abort restores the epic commit and leaves no rebase paused"
else
  nok "rebase --abort did not restore the epic commit"
fi

# Mid-rebase, HEAD already descends from main, so the ancestry check alone
# would skip finishing the rebase; t-ship checks for a rebase in progress first.
new_landing midrebase
main="$TMP/midrebase/main" wt="$TMP/midrebase/wt"
printf 'main\n' >"$main/app.txt"
git -C "$main" commit -qam 'main moves'
git -C "$wt" rebase --no-autostash main >/dev/null 2>&1 || true
if git -C "$wt" status | grep -q 'rebase in progress' && git -C "$wt" merge-base --is-ancestor main HEAD; then
  ok_test "mid-rebase the ancestry check passes, so a rebase in progress needs its own check"
else
  nok "mid-rebase ancestry did not behave as t-ship step 3 assumes"
fi
git -C "$wt" rebase --abort

# Follow-up fixes: the landed check needs no worktree, the baseline's empty hash
# is not a change key, cleanup proposes collapsed paths and runs from main, and
# the design row no longer names units.
missing=""
S="$PROSE/t-ship/SKILL.md" C="$PROSE/EPIC-CONTRACT.md"
# The text before the first 'locate the worktree' holds 'the epic has landed'.
t_ship="$(cat "$S")"
before_locate="${t_ship%%"locate the worktree"*}"
[[ "$before_locate" != "$t_ship" && "$before_locate" == *'the epic has landed'* ]] || missing="$missing [landed before locate]"
grep -qF 'only a baseline run before the first change' "$C" || missing="$missing [contract baseline]"
grep -qF 'baseline (its' "$PROSE/t-code/SKILL.md" || missing="$missing [t-code baseline]"
grep -qF -- '--exclude-standard --directory`' "$S" || missing="$missing [collapsed proposal]"
grep -qF 'running from `<main>`' "$S" || missing="$missing [cleanup cwd]"
# A table row is one line, so the design row is read from the real contract.
grep -F '`architecture.md`' "$BUNDLE/EPIC-CONTRACT.md" | grep -qw units && missing="$missing [architecture units]"
if [[ -z "$missing" ]]; then
  ok_test "resume, baseline and cleanup follow-ups hold"
else
  nok "follow-up drifted:$missing"
fi

# Cleanup: t-ship lists ignored files uncollapsed, neither it nor the contract
# collapses them, and t-ship no longer claims that ignored files block worktree
# removal.
IGNORED='ls-files --others --ignored'
if grep -qF "git -C <worktree> $IGNORED" "$PROSE/t-ship/SKILL.md" &&
  ! grep -qF 'status --ignored --short' "$PROSE/t-ship/SKILL.md" "$PROSE/EPIC-CONTRACT.md" &&
  ! grep -q 'block cleanup' "$PROSE/t-ship/SKILL.md"; then
  ok_test "t-ship lists every ignored file and drops the blocking claim"
else
  nok "cleanup prose still collapses ignored directories or expects them to block"
fi

new_landing cleanup
main="$TMP/cleanup/main" wt="$TMP/cleanup/wt"
printf '/.epics/\n.vscode/\n' >>"$main/$(git -C "$main" rev-parse --git-path info/exclude)"
mkdir -p "$wt/.vscode" "$wt/.epics/demo/notes"
printf 'private\n' >"$wt/.vscode/notes.md"
printf 'spec\n' >"$wt/.epics/demo/spec.md"
printf 'hidden\n' >"$wt/.epics/demo/.draft"
printf 'nested\n' >"$wt/.epics/demo/notes/a.md"
listed="$(git -C "$wt" ls-files --others --ignored --exclude-standard)"
collapsed="$(git -C "$wt" ls-files --others --ignored --exclude-standard --directory)"
if [[ "$(git -C "$wt" status --ignored --short)" != *notes.md* && "$listed" == *.vscode/notes.md* ]]; then
  ok_test "the ignored listing names a file that status --ignored hides"
else
  nok "the ignored listing missed .vscode/notes.md"
fi
if [[ "$collapsed" == *'.vscode/'* && "$collapsed" != *notes.md* ]]; then
  ok_test "the --directory listing proposes .vscode/ as one path to decide on"
else
  nok "the --directory listing did not collapse .vscode/"
fi

archive="$main/.epics/demo/releases/c1"
mkdir -p "$archive"
cp -R "$wt/.epics/demo/." "$archive"
if diff -r "$wt/.epics/demo" "$archive" >/dev/null; then
  ok_test "the handover archive copies hidden and nested files"
else
  nok "the handover archive is incomplete"
fi
rm "$archive/notes/a.md"
if ! diff -r "$wt/.epics/demo" "$archive" >/dev/null; then
  ok_test "the archive check catches a missing handover file"
else
  nok "the archive check missed a missing handover file"
fi

printf 'stray\n' >"$wt/stray.txt"
if ! git -C "$main" worktree remove "$wt" >/dev/null 2>&1; then
  ok_test "worktree remove refuses an untracked file"
else
  nok "worktree remove deleted an untracked file"
fi
rm "$wt/stray.txt"
preserved="$main/.epics/demo/preserved/c1"
mkdir -p "$preserved/.vscode"
cp "$wt/.vscode/notes.md" "$preserved/.vscode/notes.md"
cmp -s "$wt/.vscode/notes.md" "$preserved/.vscode/notes.md" && copied=1 || copied=0
if git -C "$main" worktree remove "$wt" && [[ ! -e "$wt" && "$copied" == 1 ]] &&
  [[ "$(cat "$preserved/.vscode/notes.md")" == private ]]; then
  ok_test "worktree remove deletes ignored files, and only the preserved copy survives"
else
  nok "worktree removal or preservation did not behave as t-ship assumes"
fi

# Cleanup decides ignored paths itself: it leaves out only what a command or
# tool recreates, or what matches main's copy, and preserves anything else. A
# .env copied from main matches by cmp and diff -r, while one edited in the
# worktree no longer does and must be preserved. The rule lives in t-ship, and
# neither file keeps the stale wording.
S="$PROSE/t-ship/SKILL.md" C="$PROSE/EPIC-CONTRACT.md"
missing=""
for phrase in 'decide each yourself, without asking' 'identical to the same path in `<main>`' \
  'preserve it: a needless copy' 'each path left uncopied and why'; do
  grep -qF -- "$phrase" "$S" || missing="$missing [$phrase]"
done
for stale in 'human confirm them' 'reproducible.md' 'confirmed reproducible'; do
  grep -qF -- "$stale" "$S" "$C" && missing="$missing [stale: $stale]"
done
new_landing envmatch
main="$TMP/envmatch/main" wt="$TMP/envmatch/wt"
mkdir -p "$main/conf" "$wt/conf"
printf 'TOKEN=main\n' >"$main/.env"
printf 'a=1\n' >"$main/conf/local.ini"
cp "$main/.env" "$wt/.env"
cp "$main/conf/local.ini" "$wt/conf/local.ini"
cmp -s "$wt/.env" "$main/.env" && diff -r "$wt/conf" "$main/conf" >/dev/null && same=1 || same=0
printf 'TOKEN=edited in worktree\n' >"$wt/.env"
cmp -s "$wt/.env" "$main/.env" && edited=same || edited=differs
if [[ -z "$missing" && "$same" == 1 && "$edited" == differs ]]; then
  ok_test "cleanup decides ignored paths itself and keeps what differs from main"
else
  nok "cleanup rule drifted:$missing (copied match $same, edited $edited)"
fi

# Stated once: the rebase, landing and cleanup commands only ship runs live in
# t-ship, each exactly once, and nowhere in the contract, so the two files
# cannot drift into two versions of them.
S="$PROSE/t-ship/SKILL.md" C="$PROSE/EPIC-CONTRACT.md"
drift=""
for stated in 'git -C <worktree> rebase --no-autostash main' 'git -C <worktree> rebase --continue' \
  'git -C <worktree> rebase --abort' 'never `git rebase --skip`' 'The worktree is clean when' \
  'git -C <worktree> rev-list --count main..HEAD' 'git -C <main> branch --show-current' "$MERGE" \
  "git -C <worktree> $IGNORED --exclude-standard --directory" 'confirming each copy with `cmp`' \
  'mkdir -p <main>/.epics/<title>/releases/<commit>' \
  'cp -R <worktree>/.epics/<title>/. <main>/.epics/<title>/releases/<commit>' \
  'diff -r <worktree>/.epics/<title> <main>/.epics/<title>/releases/<commit>' \
  'git -C <main> worktree remove <worktree>' 'git -C <main> branch -d epic/<title>'; do
  grep -qF -- "$stated" "$C" && drift="$drift [contract: $stated]"
  count="$( { grep -oF -- "$stated" "$S" || true; } | wc -l | tr -d ' ')"
  [[ "$count" == 1 ]] || drift="$drift [t-ship has $count: $stated]"
done
if [[ -z "$drift" ]]; then
  ok_test "ship's rebase, landing and cleanup commands are stated once, in t-ship"
else
  nok "ship's commands drifted between t-ship and the contract:$drift"
fi

# Ship's safety rules, each a sentence a deletion sweep of t-ship showed no
# other check would miss: ship stays local and launches no one, the landed
# check skips to cleanup, the review, untracked-file and landing checks run
# where they belong and restart after any change, a failed verification keeps
# everything, cleanup proves the commit landed and saves what Git would delete,
# and no forced removal or rollback happens when Git refuses.
S="$PROSE/t-ship/SKILL.md"
missing=""
for phrase in 'Never publish or deploy, and do not launch reviewers or coders' \
  'the epic has landed: go to step 5' \
  'Check that `review.md` holds a current review of the current change key, as the contract defines one, and handle a missing or stale review as the contract requires' \
  'lists untracked files, stop and ask the human to stage, move or ignore them' \
  'Preserve both sides'"'"' intent in conflicts' \
  'reinstall them in the worktree as the project documents before verifying a rebase' \
  'running the full verification on the clean worktree, even on resume' \
  'Immediately before advancing main, confirm for `<commit>`' \
  'If verification fails, keep everything and report it for t-code' \
  'if the change key no longer matches, return to step 1' \
  'Any rebase, amendment, interruption or failed check restarts these checks; never infer green from ancestry' \
  'After main contains the commit (`git -C <main> merge-base --is-ancestor <commit> main`), save everything the worktree holds outside Git before removing anything' \
  'refuses untracked files but deletes ignored ones without asking' \
  'Every other ignored path is preserved' \
  'Never pass `--force` or `-D`; when Git refuses, report why and leave the resources' \
  'If cleanup stops, main keeps the commit; report which resources remain' \
  'With several, show `git -C <worktree> log --oneline main..HEAD`; stop if a commit holds unrelated work, otherwise ask to squash and, with consent, run' \
  'the worktree was clean before and after its green full verification' \
  '<commit>`; if Git refuses, report why and stop'; do
  grep -qF -- "$phrase" "$S" || missing="$missing [$phrase]"
done
if [[ -z "$missing" ]]; then
  ok_test "t-ship keeps its safety rules"
else
  nok "t-ship lost a safety rule:$missing"
fi

# Saved review diffs: tee inside the contract's fingerprint command saves the
# exact hashed bytes, hash-object --no-filters reproduces the key where
# line-ending conversion makes a plain hash-object disagree, an edited copy no
# longer matches, and a no-index diff of two saved diffs shows only the repair.
C="$PROSE/EPIC-CONTRACT.md"
if grep -qF '| tee <worktree>/.epics/<title>/reviewed.diff' "$C" &&
  grep -qF 'hash-object --no-filters' "$C" && grep -qF 'reviewed-<fingerprint>.diff' "$C" &&
  grep -qF 'git diff --no-index <older> <newer>' "$C"; then
  ok_test "the contract saves each reviewed diff and checks it with --no-filters"
else
  nok "the contract lost the saved review diff, its check or the delta command"
fi
save_fingerprint() { local WT="$1" OUT="$2"; eval "${FINGERPRINT%| git*}| tee \"\$OUT\" | git -C \"\$WT\" hash-object --stdin"; }

repo="$(new_epic saved)"
printf 'one\r\ntwo\r\n' >"$repo/app.txt"
git -C "$repo" -c core.autocrlf=false add app.txt
git -C "$repo" config core.autocrlf true
saved="$repo/.epics/demo/reviewed.diff"
key="$(save_fingerprint "$repo" "$saved")"
if [[ "$key" != "$EMPTY" && "$key" == "$(fingerprint "$repo")" &&
  "$(git -C "$repo" hash-object --no-filters "$saved")" == "$key" ]]; then
  ok_test "a saved review diff hashes to its key with --no-filters"
else
  nok "a saved review diff does not hash to its key with --no-filters"
fi
if [[ "$(git -C "$repo" hash-object "$saved" 2>/dev/null)" != "$key" ]]; then
  ok_test "line-ending conversion changes a plain hash-object of the saved diff"
else
  nok "a plain hash-object matched, so the --no-filters case is untested"
fi
cp "$saved" "$TMP/edited.diff"
printf ' \n' >>"$TMP/edited.diff"
if [[ "$(git -C "$repo" hash-object --no-filters "$TMP/edited.diff")" != "$key" ]]; then
  ok_test "an edited saved diff no longer matches its key"
else
  nok "an edited saved diff still matched its key"
fi

repo="$(new_epic delta)"
printf 'other\n' >"$repo/other.txt"
git -C "$repo" add other.txt
git -C "$repo" commit -qm 'add other'
git -C "$repo" branch -qf main HEAD
printf 'two\n' >"$repo/app.txt"
printf 'untouched by repair\n' >"$repo/other.txt"
first="$repo/.epics/demo/first.diff" second="$repo/.epics/demo/second.diff"
save_fingerprint "$repo" "$first" >/dev/null
printf 'repaired\n' >"$repo/app.txt"
save_fingerprint "$repo" "$second" >/dev/null
rc=0
delta="$(git -C "$repo" diff --no-index "$first" "$second")" || rc=$?
changed="$(printf '%s\n' "$delta" | grep -E '^[-+]' | grep -vE '^(---|\+\+\+) ' || true)"
if [[ "$rc" == 1 && "$changed" == *repaired* && "$changed" != *untouched* ]]; then
  ok_test "the delta of two saved diffs shows the repair and not the untouched file"
else
  nok "the saved-diff delta exited $rc or showed the wrong lines: $changed"
fi

# Stop case: a missing saved diff makes the delta exit 1 with nothing on
# stdout, exactly like a real difference, so only checking the file first
# keeps a check from judging an empty delta.
rc=0
missing_delta="$(git -C "$repo" diff --no-index "$repo/.epics/demo/gone.diff" "$second" 2>/dev/null)" || rc=$?
if [[ "$rc" == 1 && -z "$missing_delta" ]] &&
  ! git -C "$repo" hash-object --no-filters "$repo/.epics/demo/gone.diff" >/dev/null 2>&1 &&
  grep -qF 'a missing file' "$C" && grep -qF 'round in that chain has a saved diff that hashes' "$C" &&
  grep -qF 'both that round'"'"'s' "$PROSE/t-review/SKILL.md"; then
  ok_test "a missing saved diff looks like an empty delta, so the file check comes first"
else
  nok "the missing saved diff case is unguarded or behaves differently (rc $rc)"
fi

# Rebase check: after a clean rebase in which main edited an epic file, the key
# moves, and the diff from the old round's base to main over the change's
# files shows main's edit there but not main's unrelated edits.
main="$TMP/rebasecheck/main" wt="$TMP/rebasecheck/wt"
git init -q "$main"
printf '1\n2\n3\n4\n5\n6\n' >"$main/app.txt"
printf 'u\n' >"$main/unrelated.txt"
git -C "$main" add .
git -C "$main" commit -qm base
git -C "$main" worktree add -q -b epic/demo "$wt" main
printf '1\n2\n3\n4\n5\nepic\n' >"$wt/app.txt"
git -C "$wt" commit -qam epic
old_base="$(git -C "$wt" merge-base main HEAD)"
before="$(fingerprint "$wt")"
printf 'main edit\n2\n3\n4\n5\n6\n' >"$main/app.txt"
printf 'unrelated edit\n' >"$main/unrelated.txt"
git -C "$main" commit -qam 'main moves'
git -C "$wt" rebase -q --no-autostash main >/dev/null 2>&1
files="$(git -C "$wt" diff --name-only "$(git -C "$wt" merge-base main HEAD)")"
main_side="$(git -C "$wt" diff "$old_base" main -- $files)"
if [[ "$(fingerprint "$wt")" != "$before" && "$files" == app.txt &&
  "$main_side" == *'main edit'* && "$main_side" != *unrelated* ]] &&
  grep -qF 'diff <that base>' "$PROSE/t-review/SKILL.md" && grep -qF '`Base:`' "$PROSE/t-review/SKILL.md"; then
  ok_test "a rebase check sees main's edits to the change's files since the old base"
else
  nok "the rebase check command missed main's edit or showed unrelated files"
fi

# Main checkout guard: t-epic logs one hash of status and of the diff against
# HEAD. Status alone misses a second edit to an already modified file, and the
# diff alone misses a new untracked file; the one hash moves on both and holds
# when nothing changes. The command is evaluated, so it is read as the one line
# of t-epic's code blocks that holds it.
guard_line="$(code_line "$BUNDLE/t-epic/SKILL.md" '{ git -C <main> status --porcelain' || true)"
GUARD="$(printf '%s\n' "$guard_line" | sed 's|<main>|"$1"|g')"
guard() { sh -c "$GUARD" sh "$1"; }
state() { git -C "$1" status --porcelain --untracked-files=all; }
diff_hash() { git -C "$1" diff --binary --no-ext-diff --no-textconv HEAD | git -C "$1" hash-object --stdin; }
main="$TMP/guard"
git init -q "$main"
printf 'a\n' >"$main/f.txt"
git -C "$main" add f.txt
git -C "$main" commit -qm base
printf 'b\n' >"$main/f.txt"
before="$(guard "$main")" status_before="$(state "$main")"
if [[ "$guard_line" == *'| git -C <main> hash-object --stdin' && "$before" =~ ^[0-9a-f]{40}$ &&
  "$before" != "$EMPTY" && "$(guard "$main")" == "$before" ]]; then
  ok_test "t-epic's guard is one hash that holds when nothing changes"
else
  nok "t-epic's guard command is missing or ambiguous, or moved when nothing changed"
fi
printf 'c\n' >"$main/f.txt"
second="$(guard "$main")"
if [[ "$(state "$main")" == "$status_before" && "$second" != "$before" ]]; then
  ok_test "the guard moves on a second edit to a modified file, which status misses"
else
  nok "the guard missed a second edit to a modified file"
fi
diff_before="$(diff_hash "$main")"
printf 'new\n' >"$main/new.txt"
if [[ "$(diff_hash "$main")" == "$diff_before" && "$(guard "$main")" != "$second" ]]; then
  ok_test "the guard moves on a new untracked file, which the diff misses"
else
  nok "the guard missed a new untracked file"
fi

# Review chain: a check covers only its delta, so it is current only when its
# From key continues the previous round back to a full review, and carried
# acceptances follow it. Review writes the contract's round lines, and never
# reads code.md, which carries the builder's summary, or t-epic's log.
missing=""
R="$PROSE/t-review/SKILL.md"
for phrase in 'back to a full review' 'only that unbroken chain' 'lists it as carried' \
  'cd <worktree> && <command>' '`cd <worktree> &&`'; do
  grep -qF -- "$phrase" "$C" || missing="$missing [contract: $phrase]"
done
for phrase in 'must be the change key of the last round' 'Open the round with the contract'"'"'s round lines' \
  'for a check the `From:` key from your brief' \
  'Do not widen the check' 'never from your memory' 'list every other open finding as carried'; do
  grep -qiF -- "$phrase" "$R" || missing="$missing [t-review: $phrase]"
done
# The sentence that starts 'Do not read' names `code.md` and `epic-log.md`
# before its full stop.
grep -qE 'Do not read([^.]|\.[^ ])*`code\.md`' "$R" || missing="$missing [t-review reads code.md]"
grep -qE 'Do not read([^.]|\.[^ ])*`epic-log\.md`' "$R" || missing="$missing [t-review reads the log]"
grep -qF 'at most one page' "$PROSE/t-code/SKILL.md" || missing="$missing [t-code summary]"
grep -qF 'do not ask again' "$PROSE/t-ship/SKILL.md" || missing="$missing [t-ship triage]"
if [[ -z "$missing" ]]; then
  ok_test "checks chain to a full review, and review never reads code.md or the log"
else
  nok "review chain drifted:$missing"
fi

# Recorded lines: each record a gate reads is a literal line in a code block of
# the file that owns it, the contract for what several phases write or read,
# t-ship and t-epic for their own, and no other file restates it there. A record
# with two forms, such as the walk-through, is those two lines and no other.
drift=""
owns() { # owner under $BUNDLE, its literal line or lines, which share a prefix
  local owner="$1" prefix="${2%%:*}:" want file
  shift
  want="$(printf '%s\n' "$@")"
  [[ "$(code_lines "$BUNDLE/$owner" "$prefix")" == "$want" ]] || drift="$drift [$owner: $want]"
  for file in "$BUNDLE/EPIC-CONTRACT.md" "$BUNDLE"/t-*/SKILL.md; do
    [[ "$file" == "$BUNDLE/$owner" || -z "$(code_lines "$file" "$prefix")" ]] ||
      drift="$drift [${file#"$BUNDLE/"} restates $prefix]"
  done
}
owns EPIC-CONTRACT.md 'Verified: exit <status>; change <fingerprint> spec <spec-hash>; command <command>'
owns EPIC-CONTRACT.md 'Accepted: <finding ID, unmet requirement, open decision, or unreviewed change>; change <fingerprint> spec <spec-hash>; by <the human | t-epic'"'"'s proposal>; <their words, or the reason>'
owns EPIC-CONTRACT.md '## Round <n>: <full review | repair check | rebase check>'
owns EPIC-CONTRACT.md 'From: change <fingerprint> spec <spec-hash>'
owns EPIC-CONTRACT.md 'Base: <commit>'
owns EPIC-CONTRACT.md 'Change key: change <fingerprint> spec <spec-hash>'
owns EPIC-CONTRACT.md '<ID> <blocker | major | minor> <open | resolved | carried>: <file:line> <claim in one line>'
owns EPIC-CONTRACT.md 'Requirement <n>: <met | unmet | unproven>; <the test, file:line or walk-through that shows it, or the finding ID>'
owns EPIC-CONTRACT.md 'Walk-through: <how to start the app and where to look>' 'Walk-through: none'
owns t-ship/SKILL.md 'Commit: <commit>'
owns t-ship/SKILL.md 'Left uncopied: <path>; <the command that recreates it, or its match in <main>>'
owns t-epic/SKILL.md 'Decision: <what was asked> -> <the answer>; by <the human | recommendation>'
owns t-epic/SKILL.md 'Guard: <before | after> <skill and mode>; change <fingerprint> spec <spec-hash>; main <guard hash>'
owns t-epic/SKILL.md 'Triage: round <n>; fix <IDs>; defer <IDs>'
owns t-epic/SKILL.md 'Code round: <k>'
owns t-epic/SKILL.md 'Stop: <why you stopped for the human>'
grep -qF 'append `Approved for t-epic on <date>` to `spec.md`' "$PROSE/t-epic/SKILL.md" ||
  drift="$drift [t-epic: approval line]"
if [[ -z "$drift" ]]; then
  ok_test "every record a gate reads is one literal line in its owner's code block"
else
  nok "recorded lines drifted:$drift"
fi

# Each gate names the line it reads, and the rules about the records hold.
missing=""
for phrase in '`code.md` must open with its `## Summary`, and its last `Verified:` line must show `exit 0` and the change key you compute' \
  'confirm from its round lines its mode, a check'"'"'s `From:` key, a `Change key:` equal to the one you computed before launching it' \
  'and in a full review a `Requirement` line for every numbered requirement in `spec.md`. Otherwise the round is void' \
  'and the `Walk-through:` line. Ask the human to approve the spec and wait' \
  'write each deferral as an `Accepted:` line by t-epic'"'"'s proposal'; do
  grep -qF -- "$phrase" "$PROSE/t-epic/SKILL.md" || missing="$missing [t-epic: $phrase]"
done
for phrase in 'List the last round'"'"'s finding lines marked `open` or `carried`, unmet requirements included' \
  'each numbered requirement in `spec.md` with no `Requirement` line in the last full review, which counts as unmet' \
  'each needs an `Accepted:` line in `ship.md` that still applies' \
  'an `Accepted:` line for the unreviewed change' \
  'Write the green run'"'"'s `Verified:` line in `ship.md`, and with it the line the landed check reads' \
  'each path left uncopied and why, as this line'; do
  grep -qF -- "$phrase" "$PROSE/t-ship/SKILL.md" || missing="$missing [t-ship: $phrase]"
done
for phrase in 'Gates read these lines, so write each record as one line in exactly its form' \
  'Code writes a `Verified:` line in `code.md` after every full verification run but the baseline, and ship one in `ship.md` for the run that lands; a run whose fingerprint moved is not green and gets none' \
  'the `From:` line only in a check' 'has the current change key on its `Change key:` line' \
  '`From:` line holds the previous round'"'"'s change key with the same spec hash' \
  'Record every acceptance in `ship.md` as an `Accepted:` line with the change key it covers, for a finding that of the last round' \
  'An acceptance never applies to another key' \
  'Spec records in `spec.md` how the change can be seen working as the first line, or the second when there is nothing to exercise in a UI' \
  'A full review ends with one line per numbered requirement in `spec.md`, one marked withdrawn aside; checks do not repeat them' \
  '`unmet` always has a blocker finding and `unproven` a major one'; do
  grep -qF -- "$phrase" "$PROSE/EPIC-CONTRACT.md" || missing="$missing [contract: $phrase]"
done
grep -qF 'the contract'"'"'s `Verified:` line for each full verification run but the baseline' "$PROSE/t-code/SKILL.md" ||
  missing="$missing [t-code: Verified line]"
grep -qF 'Follow each finding line with the triggering condition' "$PROSE/t-review/SKILL.md" ||
  missing="$missing [t-review: finding line]"
grep -qF 'End a full review with the contract'"'"'s `Requirement` line for each numbered requirement' "$PROSE/t-review/SKILL.md" ||
  missing="$missing [t-review: Requirement lines]"
grep -qF 'record it as the contract'"'"'s `Walk-through:` line' "$PROSE/t-spec/SKILL.md" ||
  missing="$missing [t-spec: Walk-through line]"
if [[ -z "$missing" ]]; then
  ok_test "each gate names the recorded line it reads"
else
  nok "a gate no longer names its recorded line:$missing"
fi

ROUND="$(code_line "$BUNDLE/EPIC-CONTRACT.md" '## Round ' || true)"
FROM="$(code_line "$BUNDLE/EPIC-CONTRACT.md" 'From: ' || true)"
BASE_LINE="$(code_line "$BUNDLE/EPIC-CONTRACT.md" 'Base: ' || true)"
CHANGE_KEY="$(code_line "$BUNDLE/EPIC-CONTRACT.md" 'Change key: ' || true)"
FINDING="$(code_line "$BUNDLE/EPIC-CONTRACT.md" '<ID> ' || true)"
ACCEPTED="$(code_line "$BUNDLE/EPIC-CONTRACT.md" 'Accepted: ' || true)"

# t-epic's pre-review gate reads code.md's last Verified: line, which must be
# green and carry the change key it computes. Pass case: the last run was green
# for the current key. Stop cases: a baseline alone writes no line, and a later
# failing run or an edit after the green run fails the gate though a green line
# remains.
pre_review() { # code.md, worktree, spec hash
  local last want
  last="$(grep '^Verified: ' "$1" | tail -n 1)"
  want="$(fill "${VERIFIED%%; command*}" status=0 fingerprint="$(fingerprint "$2")" spec-hash="$3")"
  [[ -n "$VERIFIED" && "$last" == "$want; command "* ]]
}
repo="$(new_epic verified)"
spec="$(git -C "$repo" hash-object .epics/demo/spec.md)"
code="$repo/.epics/demo/code.md"
printf '## Summary\n\nThe design as built.\n' >"$code"
gate=""
pre_review "$code" "$repo" "$spec" && gate="$gate baseline"
printf 'two\n' >"$repo/app.txt"
fill "$VERIFIED" status=0 fingerprint="$(fingerprint "$repo")" spec-hash="$spec" command=verify >>"$code"
pre_review "$code" "$repo" "$spec" || gate="$gate green"
fill "$VERIFIED" status=3 fingerprint="$(fingerprint "$repo")" spec-hash="$spec" command=verify >>"$code"
pre_review "$code" "$repo" "$spec" && gate="$gate later-failure"
fill "$VERIFIED" status=0 fingerprint="$(fingerprint "$repo")" spec-hash="$spec" command=verify >>"$code"
printf 'three\n' >"$repo/app.txt"
pre_review "$code" "$repo" "$spec" && gate="$gate edited"
if [[ -z "$gate" ]]; then
  ok_test "the pre-review gate passes only a green last Verified: line for the current key"
else
  nok "the pre-review gate misjudged:$gate"
fi

# Rounds are written from the contract's round and finding lines. t-epic's
# round check reads the last round's lines; ship's step 1 lists its findings
# marked open or carried and looks for an Accepted: line naming each.
round() { # n, mode, from key or -, base, key
  fill "$ROUND" n="$1" "full review | repair check | rebase check=$2"
  if [[ "$3" != - ]]; then printf '%s\n' "${FROM%%change*}$3"; fi
  fill "$BASE_LINE" commit="$4"
  printf '%s\n' "${CHANGE_KEY%%change*}$5"
}
finding() { # ID, severity, status
  fill "$FINDING" ID="$1" "blocker | major | minor=$2" "open | resolved | carried=$3" file:line=app.txt:1 'claim in one line=a claim'
  printf 'Detail.\n'
}
last_round() { awk -v head="${ROUND%%<n>*}" 'index($0, head) == 1 { buf = "" } { buf = buf $0 "\n" } END { printf "%s", buf }' "$1"; }
round_is() { # review.md, mode, from key or -, key
  local last
  last="$(last_round "$1")"
  [[ "$(printf '%s\n' "$last" | sed -n 1p)" == "${ROUND%%<n>*}"*": $2" &&
    "$(printf '%s\n' "$last" | grep "^${CHANGE_KEY%%change*}")" == "${CHANGE_KEY%%change*}$4" ]] || return 1
  [[ "$3" == - ]] || [[ "$(printf '%s\n' "$last" | grep "^${FROM%%change*}")" == "${FROM%%change*}$3" ]]
}
unaccepted() { # review.md, ship.md
  local id
  for id in $(last_round "$1" | awk '$2 ~ /^(blocker|major|minor)$/ && $3 ~ /^(open|carried):$/ { print $1 }'); do
    sed -n "s/^${ACCEPTED%%<*}\([^;]*\);.*/\1/p" "$2" | grep -qxF "$id" || printf '%s ' "$id"
  done
}
K1="change 1111111111111111111111111111111111111111 spec $spec"
K2="change 2222222222222222222222222222222222222222 spec $spec"
review="$TMP/review.md" ship="$TMP/ship.md"
{
  round 1 'full review' - base1 "$K1"
  finding R1 major open
  finding R2 minor open
  finding R3 major open
  round 2 'repair check' "$K1" base1 "$K2"
  finding R1 major resolved
  finding R2 minor open
  finding R3 major carried
} >"$review"
: >"$ship"
before_acceptance="$(unaccepted "$review" "$ship")"
{
  fill "$ACCEPTED" 'finding ID, unmet requirement, open decision, or unreviewed change=R3' fingerprint=1111111111111111111111111111111111111111 \
    spec-hash="$spec" "the human | t-epic's proposal=the human" "their words, or the reason=keep it as is"
  fill "$ACCEPTED" 'finding ID, unmet requirement, open decision, or unreviewed change=R2' fingerprint=2222222222222222222222222222222222222222 \
    spec-hash="$spec" "the human | t-epic's proposal=t-epic's proposal" "their words, or the reason=unlikely path"
} >"$ship"
if round_is "$review" 'repair check' "$K1" "$K2" && ! round_is "$review" 'full review' - "$K2" &&
  ! round_is "$review" 'repair check' "$K1" "$K1" && ! round_is "$review" 'repair check' "$K2" "$K2"; then
  ok_test "t-epic's round check passes the round it asked for and voids a wrong mode, key or From"
else
  nok "t-epic's round check misread the round lines"
fi
if [[ "$before_acceptance" == 'R2 R3 ' && -z "$(unaccepted "$review" "$ship")" ]] && grep -q '^R1 major resolved: ' "$review"; then
  ok_test "ship needs an Accepted: line for each open or carried finding, and none for a resolved one"
else
  nok "ship's step 1 misread the finding or Accepted: lines (before: $before_acceptance)"
fi

# Requirement lines: a full review ends with one per numbered requirement of
# spec.md, a withdrawn one aside, and checks do not repeat them. t-epic voids a
# full review round that leaves one out, and ship's step 1 takes a requirement
# the last full review leaves out for unmet, needing an acceptance. The specs
# here number their requirements as a list and mark a withdrawn one in its
# words; a spec written before numbering has no numbers, so its review, whose
# lines cite the requirements' words, neither fails nor needs them.
REQUIREMENT="$(code_line "$BUNDLE/EPIC-CONTRACT.md" 'Requirement ' || true)"
requirement() { # n, status, evidence
  fill "$REQUIREMENT" n="$1" "met | unmet | unproven=$2" "the test, file:line or walk-through that shows it, or the finding ID=$3"
}
numbered() { grep -E '^[0-9]+\. ' "$1" | grep -vi withdrawn | sed -E 's/^([0-9]+)\..*/\1/' || true; }
last_full() { # review.md: the last round whose mode is full review
  awk -v head="${ROUND%%<n>*}" -v mode=': full review' '
    index($0, head) == 1 { full = (substr($0, length($0) - length(mode) + 1) == mode); if (full) buf = "" }
    full { buf = buf $0 "\n" } END { printf "%s", buf }' "$1"
}
unlisted() { # spec.md, review.md: the numbered requirements the last full review has no line for
  local full n
  full="$(last_full "$2")"
  for n in $(numbered "$1"); do
    grep -q "^${REQUIREMENT%%<n>*}$n: " <<<"$full" || printf '%s ' "$n"
  done
}
full_round_ok() { round_is "$1" 'full review' - "$3" && [[ -z "$(unlisted "$2" "$1")" ]]; } # review.md, spec.md, key
unaccepted_requirements() { # spec.md, review.md, ship.md
  local n
  for n in $(unlisted "$1" "$2"); do
    sed -n "s/^${ACCEPTED%%<*}\([^;]*\);.*/\1/p" "$3" | grep -qxF "${REQUIREMENT%% <n>*} $n" || printf '%s ' "$n"
  done
}
reqs="$TMP/requirements"
mkdir -p "$reqs"
printf '# Saved searches\n\n1. A search can be saved under a name.\n2. Saved searches survive a restart.\n3. Withdrawn: a saved search can be exported.\n4. A saved search can be deleted.\n' >"$reqs/spec.md"
printf '# Saved searches\n\nA search can be saved under a name and survives a restart.\n' >"$reqs/legacy.md"
{
  round 1 'full review' - base1 "$K1"
  finding R1 blocker open
  finding R2 major open
  requirement 1 met 'tests/save.test.js:12'
  requirement 2 unmet R1
  requirement 4 unproven R2
} >"$reqs/complete.md"
cp "$reqs/complete.md" "$reqs/checked.md"
{
  round 2 'repair check' "$K1" base1 "$K2"
  finding R1 blocker resolved
  finding R2 major open
} >>"$reqs/checked.md"
{
  round 1 'full review' - base1 "$K1"
  finding R1 blocker open
  requirement 1 met 'tests/save.test.js:12'
  requirement 2 unmet R1
} >"$reqs/short.md"
cp "$reqs/short.md" "$reqs/short-checked.md"
{
  round 2 'repair check' "$K1" base1 "$K2"
  finding R1 blocker resolved
  requirement 4 met 'walked through /searches'
} >>"$reqs/short-checked.md"
{
  round 1 'full review' - base1 "$K1"
  requirement 'A search can be saved under a name' met 'tests/save.test.js:12'
  requirement 'it survives a restart' met 'tests/restart.test.js:8'
} >"$reqs/legacy-review.md"

# Pass cases: a full review with a line for each numbered requirement, the
# withdrawn one aside, passes t-epic's round check, and still covers the change
# for ship after a check that repeats none; so does a pre-numbering spec's.
if [[ -n "$REQUIREMENT" ]] && full_round_ok "$reqs/complete.md" "$reqs/spec.md" "$K1" &&
  [[ -z "$(unlisted "$reqs/spec.md" "$reqs/checked.md")" ]] &&
  full_round_ok "$reqs/legacy-review.md" "$reqs/legacy.md" "$K1"; then
  ok_test "a full review with a line per numbered requirement passes, a withdrawn one aside"
else
  nok "t-epic's round check or ship's step 1 refused a full review that lists every requirement"
fi
# Stop cases: t-epic voids a full review that leaves out requirement 4, and a
# later check that lists it does not fill the gap, since a check judges only
# its delta.
if ! full_round_ok "$reqs/short.md" "$reqs/spec.md" "$K1" && [[ "$(unlisted "$reqs/spec.md" "$reqs/short.md")" == '4 ' &&
  "$(unlisted "$reqs/spec.md" "$reqs/short-checked.md")" == '4 ' ]]; then
  ok_test "t-epic voids a full review that leaves out a numbered requirement, and a check cannot fill it"
else
  nok "a full review that left out a numbered requirement passed (unlisted: $(unlisted "$reqs/spec.md" "$reqs/short.md"))"
fi
# Stop and pass case: ship needs an acceptance for the left-out requirement, as
# for an unmet one, and the human's Accepted: line clears it.
: >"$reqs/ship.md"
before_acceptance="$(unaccepted_requirements "$reqs/spec.md" "$reqs/short-checked.md" "$reqs/ship.md")"
fill "$ACCEPTED" 'finding ID, unmet requirement, open decision, or unreviewed change=Requirement 4' fingerprint=2222222222222222222222222222222222222222 \
  spec-hash="$spec" "the human | t-epic's proposal=the human" "their words, or the reason=checked it myself" >"$reqs/ship.md"
if [[ "$before_acceptance" == '4 ' && -z "$(unaccepted_requirements "$reqs/spec.md" "$reqs/short-checked.md" "$reqs/ship.md")" ]]; then
  ok_test "ship takes a requirement the full review left out for unmet until it is accepted"
else
  nok "ship's step 1 missed a requirement the full review left out (before: $before_acceptance)"
fi

if [[ $FAIL -eq 0 ]]; then
  printf '%d assertions passed\n' "$PASS"
  exit 0
fi
printf '%d of %d assertions failed\n' "$FAIL" "$((PASS + FAIL))"
exit 1
