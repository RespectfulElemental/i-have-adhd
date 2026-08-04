#!/usr/bin/env sh
# SessionStart hook: injects the full i-have-adhd ruleset when the user has
# opted in, either globally by creating $CLAUDE_CONFIG_DIR/.i-have-adhd-always
# (default ~/.claude) or per repo by creating .claude/.i-have-adhd-always in the
# project. A project's .claude/.i-have-adhd-never wins over both and keeps the
# mode off for that repo.
# Never blocks session start: any failure exits 0.
#
# Pure POSIX sh so it runs anywhere Claude Code runs a command hook (sh on
# macOS/Linux, Git Bash on Windows) without depending on a Node install being
# on PATH.

claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
project_dir="${CLAUDE_PROJECT_DIR:-$PWD}"

# Per-repo opt-out wins over every opt-in, so a global always-on user can keep
# one repo quiet.
[ -f "$project_dir/.claude/.i-have-adhd-never" ] && exit 0

# Only fire when the user has opted in, globally or for this repo. Both paths are
# named in the message below when both exist, since deleting one still leaves the
# other firing.
flag_path=""
[ -f "$claude_dir/.i-have-adhd-always" ] && flag_path="$claude_dir/.i-have-adhd-always"
if [ -f "$project_dir/.claude/.i-have-adhd-always" ]; then
  if [ -n "$flag_path" ]; then
    flag_path="$flag_path and $project_dir/.claude/.i-have-adhd-always"
  else
    flag_path="$project_dir/.claude/.i-have-adhd-always"
  fi
fi
[ -n "$flag_path" ] || exit 0

# $0 is the absolute script path substituted into hooks.json by Claude Code,
# so resolve SKILL.md relative to it instead of trusting an exported env var.
script_dir=$(dirname -- "$0")
skill_path="$script_dir/../skills/i-have-adhd/SKILL.md"
[ -f "$skill_path" ] || exit 0

# Strip a leading YAML frontmatter block (--- ... --- at the very top of file).
body=$(awk '
  NR == 1 && $0 ~ /^---[[:space:]]*$/ { in_fm = 1; next }
  in_fm && $0 ~ /^---[[:space:]]*$/   { in_fm = 0; next }
  !in_fm                              { print }
' "$skill_path") || exit 0

printf 'ADHD MODE ACTIVE (always-on). The ruleset below applies to every response. "stop adhd mode" turns it off for this session; delete %s to turn always-on off for good.\n\n%s\n' \
  "$flag_path" "$body"
