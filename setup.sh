#!/usr/bin/env bash
set -euo pipefail

# `./setup.sh` — releases the local epic skills (skills/epic/t-*) and the
# standalone skills (skills/t-*) into Claude Code's and Codex's user skill
# directories as self-contained copies of this checkout's committed HEAD, and
# the agents (agents/*.md) into their user agent directories. Uncommitted work
# is never installed, so the repo can be developed freely and released by
# committing and re-running setup.
#
# Each installed skill directory carries a marker naming its source commit, and
# each installed agent file ends with a marker line that does. Setup overwrites
# only what carries that marker, and removes marked copies of skills and agents
# HEAD no longer has; anything else at a target path is reported as a manual
# step and left alone. Idempotent: a current machine reports no changes and
# exits 0.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MARKER=".toliki-install"

usage() {
  cat <<'EOF'
Usage: ./setup.sh

Installs the local epic skills (t-spec, t-architect, t-code, t-review, t-ship,
t-live, t-epic) and the standalone t-scan and t-audit from this checkout's
committed HEAD into ~/.claude/skills (Claude Code) and ~/.agents/skills (Codex),
as copies, and the lead agent into ~/.claude/agents (Claude Code) and
~/.codex/agents (Codex). Uncommitted changes are not installed: commit, then
re-run to release. Removes copies of skills and agents that no longer exist.

It reports what it changed and the steps only you can do; it exits non-zero
while any of those steps is left.
EOF
}

case "${1:-}" in
  "") ;;
  -h|--help) usage; exit 0 ;;
  *)
    echo "[setup] setup takes no arguments, got '$1'" >&2
    usage >&2
    exit 1
    ;;
esac

CHANGES=()
BLOCKERS=()

say()     { printf '\n[setup] %s\n' "$*"; }
ok()      { printf '  ok       %s\n' "$*"; }
warn()    { printf '  warn     %s\n' "$*"; }
changed() { printf '  CHANGED  %s\n' "$*"; CHANGES+=("$*"); }
blocked() { printf '  BLOCKED  %s\n' "$*"; BLOCKERS+=("$*"); }

STAGE="$(mktemp -d "${TMPDIR:-/tmp}/toliki-setup.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT

ours() { # dir
  [[ -d "$1" && ! -L "$1" && -f "$1/$MARKER" ]]
}
# An installed agent is one file, so its marker is its last line: a comment in
# the file's own syntax that names the source commit.
ours_file() { # file
  [[ -f "$1" && ! -L "$1" ]] && tail -n 1 "$1" | grep -q "^[^ ]* $MARKER source="
}

say "prerequisites"
for cli in claude codex; do
  if command -v "$cli" >/dev/null 2>&1; then
    ok "$cli found"
  else
    warn "$cli CLI not found on PATH — its skills are installed anyway"
  fi
done

say "release"
if ! COMMIT="$(git -C "$ROOT" rev-parse --verify -q HEAD)"; then
  blocked "$ROOT has no committed HEAD to install from"
  exit 1
fi
ok "installing from $(git -C "$ROOT" log -1 --format='%h %s' HEAD)"
if [[ -n "$(git -C "$ROOT" status --porcelain --untracked-files=all -- skills)" ]]; then
  warn "uncommitted changes under skills are not installed — commit them to release"
fi
if [[ -n "$(git -C "$ROOT" status --porcelain --untracked-files=all -- agents)" ]]; then
  warn "uncommitted changes under agents are not installed — commit them to release"
fi

# Export HEAD's skills, then resolve each skill's link to the shared contract
# into a self-contained copy carrying the marker.
mkdir -p "$STAGE/head" "$STAGE/skills"
git -C "$ROOT" archive --format=tar HEAD -- skills | tar -x -C "$STAGE/head"
PUBLISHED=" "
EPIC_SKILLS=0
for item in "$STAGE/head/skills/epic"/t-* "$STAGE/head/skills"/t-*; do
  [[ -f "$item/SKILL.md" ]] || continue
  name="$(basename "$item")"
  case "$item" in "$STAGE/head/skills/epic"/*) EPIC_SKILLS=$((EPIC_SKILLS + 1)) ;; esac
  PUBLISHED="$PUBLISHED$name "
  cp -RL "$item" "$STAGE/skills/$name"
  printf 'source=%s\ncommit=%s\n' "$ROOT" "$COMMIT" > "$STAGE/skills/$name/$MARKER"
done
if [[ $EPIC_SKILLS -eq 0 ]]; then
  blocked "HEAD has no skills/epic/t-* skills — is this a complete checkout?"
  exit 1
fi

# Export HEAD's agents. Each is a Markdown file whose frontmatter gives its
# name and description and whose body is its instructions: Claude Code reads
# that file as it is, and Codex reads the same three as a TOML file.
mkdir -p "$STAGE/agents/claude" "$STAGE/agents/codex"
if git -C "$ROOT" cat-file -e HEAD:agents 2>/dev/null; then
  git -C "$ROOT" archive --format=tar HEAD -- agents | tar -x -C "$STAGE/head"
fi
front() { # file, key: the value of a one-line frontmatter key
  awk -v key="$2" 'NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit }
    index($0, key ": ") == 1 { print substr($0, length(key) + 3); exit }' "$1"
}
body() { # file: everything after the frontmatter and the blank lines that follow it
  awk 'NR == 1 && $0 == "---" { front = 1; next } front && $0 == "---" { front = 0; skip = 1; next }
    front { next } skip && $0 == "" { next } { skip = 0; print }' "$1"
}
toml_escape() { sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; } # for a TOML basic string
for item in "$STAGE/head/agents"/*.md; do
  [[ -f "$item" ]] || continue
  name="$(front "$item" name)"
  description="$(front "$item" description)"
  if [[ -z "$name" || -z "$description" || "$name" != "$(basename "$item" .md)" ]]; then
    blocked "agents/$(basename "$item") needs frontmatter with a description and a name that matches its file name"
    exit 1
  fi
  {
    cat "$item"
    printf '<!-- %s source=%s commit=%s -->\n' "$MARKER" "$ROOT" "$COMMIT"
  } > "$STAGE/agents/claude/$name.md"
  {
    printf 'name = "%s"\n' "$(printf '%s' "$name" | toml_escape)"
    printf 'description = "%s"\n' "$(printf '%s' "$description" | toml_escape)"
    printf 'developer_instructions = """\n'
    body "$item" | toml_escape
    printf '"""\n'
    printf '# %s source=%s commit=%s\n' "$MARKER" "$ROOT" "$COMMIT"
  } > "$STAGE/agents/codex/$name.toml"
done

install_agents() { # staged dir, agent dir, label, extension
  local staged_dir="$1" agent_dir="$2" label="$3" ext="$4" staged name dest fresh=""

  if [[ ! -e "$agent_dir" ]]; then
    mkdir -p "$agent_dir"
    changed "created $label"
  elif [[ ! -d "$agent_dir" ]]; then
    blocked "$label exists and isn't a directory — resolve by hand"
    return
  fi

  for staged in "$staged_dir"/*."$ext"; do
    [[ -f "$staged" ]] || continue
    name="$(basename "$staged")"
    dest="$agent_dir/$name"
    if [[ ! -e "$dest" && ! -L "$dest" ]]; then
      cp "$staged" "$dest"
      changed "installed $label/$name"
    elif ! ours_file "$dest"; then
      blocked "$label/$name exists and wasn't installed by this setup — remove it by hand, then re-run"
    elif cmp -s <(sed '$d' "$staged") <(sed '$d' "$dest"); then
      rm -f "$dest"
      cp "$staged" "$dest"
      fresh="${fresh:+$fresh }$name"
    else
      rm -f "$dest"
      cp "$staged" "$dest"
      changed "updated $label/$name to $(git -C "$ROOT" rev-parse --short "$COMMIT")"
    fi
  done
  [[ -z "$fresh" ]] || ok "$label up to date: $fresh"

  for dest in "$agent_dir"/*."$ext"; do
    ours_file "$dest" || continue
    name="$(basename "$dest")"
    [[ ! -f "$staged_dir/$name" ]] || continue
    rm -f "$dest"
    changed "removed $label/$name, which this checkout no longer has"
  done
}

install_skills() { # skill dir, label
  local skill_dir="$1" label="$2" staged name dest fresh=""

  if [[ ! -e "$skill_dir" ]]; then
    mkdir -p "$skill_dir"
    changed "created $label"
  elif [[ ! -d "$skill_dir" ]]; then
    blocked "$label exists and isn't a directory — resolve by hand"
    return
  fi

  for staged in "$STAGE/skills"/*; do
    name="$(basename "$staged")"
    dest="$skill_dir/$name"
    if [[ ! -e "$dest" && ! -L "$dest" ]]; then
      cp -R "$staged" "$dest"
      changed "installed $label/$name"
    elif ! ours "$dest"; then
      blocked "$label/$name exists and wasn't installed by this setup — remove it by hand, then re-run"
    elif diff -r -x "$MARKER" "$staged" "$dest" >/dev/null 2>&1; then
      cp "$staged/$MARKER" "$dest/$MARKER"
      fresh="${fresh:+$fresh }$name"
    else
      rm -rf "$dest"
      cp -R "$staged" "$dest"
      changed "updated $label/$name to $(git -C "$ROOT" rev-parse --short "$COMMIT")"
    fi
  done
  [[ -z "$fresh" ]] || ok "$label up to date: $fresh"

  for dest in "$skill_dir"/*; do
    name="$(basename "$dest")"
    [[ "$PUBLISHED" != *" $name "* ]] && ours "$dest" || continue
    rm -rf "$dest"
    changed "removed $label/$name, which this checkout no longer has"
  done
}

say "Claude Code"
install_skills "$HOME/.claude/skills" "~/.claude/skills"
install_agents "$STAGE/agents/claude" "$HOME/.claude/agents" "~/.claude/agents" md

say "Codex"
install_skills "$HOME/.agents/skills" "~/.agents/skills"
install_agents "$STAGE/agents/codex" "$HOME/.codex/agents" "~/.codex/agents" toml

say "summary"
if [[ ${#CHANGES[@]} -eq 0 ]]; then
  ok "nothing changed — already up to date"
else
  printf '  %d change(s); start a fresh agent session to pick them up.\n' "${#CHANGES[@]}"
fi

if [[ ${#BLOCKERS[@]} -gt 0 ]]; then
  printf '\n  %d step(s) left, none of which this script can do for you:\n' "${#BLOCKERS[@]}"
  for b in "${BLOCKERS[@]}"; do printf '    - %s\n' "$b"; done
  printf '\n  Do those, then re-run ./setup.sh.\n'
  exit 1
fi
