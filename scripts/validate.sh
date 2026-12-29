#!/bin/sh
# Validate skill symlinks, AGENTS files, MCP entries and hooks for targets.
# Usage: validate.sh [target,target...]
set -u

. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"

TARGETS=${1:-${OH_MY_AGENTS_TARGETS:-cursor,opencode,claude,codex}}
normalize_overlay

errors=0
fail() { log "FAIL  $*"; errors=$((errors + 1)); }
ok() { log "ok    $*"; }

check_skill_links() {
  name=$1
  dir=$2
  for skill_dir in "$REPO_ROOT/skills"/*/; do
    [ -f "${skill_dir}SKILL.md" ] || continue
    skill=$(basename "$skill_dir")
    link="$dir/$skill"
    if [ ! -L "$link" ] || [ ! -f "$link/SKILL.md" ]; then
      fail "$name skill missing or broken: $link"
      continue
    fi
    target=$(readlink "$link")
    case $target in
      "$REPO_ROOT/skills/$skill" | "$REPO_ROOT/skills/$skill/" | \
      "$OVERLAY/skills/$skill" | "$OVERLAY/skills/$skill/")
        ok "$name skill $skill"
        ;;
      *)
        fail "$name skill unexpected target: $link -> $target"
        ;;
    esac
  done
}

check_dangling_links() {
  name=$1
  dir=$2
  [ -d "$dir" ] || return
  for entry in "$dir"/*; do
    [ -L "$entry" ] || continue
    if [ ! -e "$entry" ]; then
      fail "$name dangling skill symlink: $entry -> $(readlink "$entry")"
    fi
  done
}

check_agents_file() {
  name=$1
  file=$2
  expected_lang=$3
  if [ ! -f "$file" ]; then
    fail "$name agents missing: $file"
    return
  fi
  if grep -q '{{OH_MY_AGENTS_LANG}}' "$file"; then
    fail "$name agents placeholder left: $file"
    return
  fi
  if ! grep -Fq "Talk to the user in $expected_lang only." "$file"; then
    fail "$name agents language mismatch (expected $expected_lang): $file"
    return
  fi
  ok "$name agents $file ($expected_lang)"
}

check_json_mcp() {
  name=$1
  file=$2
  key=$3
  [ -f "$file" ] || { fail "$name MCP missing: $file"; return; }
  if jq -e --arg k "$key" '.[$k].codegraph.command == "codegraph"' "$file" >/dev/null 2>&1; then
    ok "$name MCP codegraph in $file"
  else
    fail "$name MCP missing codegraph in $file"
  fi
}

check_opencode_mcp() {
  file=$1
  alt=$2
  if [ ! -f "$file" ] && [ -n "$alt" ] && [ -f "$alt" ]; then
    file=$alt
  fi
  [ -f "$file" ] || { fail "opencode MCP missing: $file"; return; }
  stripped=$(mktemp)
  case $file in
    *.jsonc)
      strip_jsonc "$file" > "$stripped"
      ;;
    *) cp "$file" "$stripped" ;;
  esac
  if jq -e '.mcp.codegraph.command[0] == "codegraph" or .mcp.codegraph.command == "codegraph"' "$stripped" >/dev/null 2>&1; then
    ok "opencode MCP codegraph in $file"
  else
    fail "opencode MCP missing codegraph in $file"
  fi
  rm -f "$stripped"
}

check_toml_mcp() {
  name=$1
  file=$2
  [ -f "$file" ] || { fail "$name MCP missing: $file"; return; }
  if awk '
      /^# >>> oh-my-agents/ { inblock = 1; next }
      /^# <<< oh-my-agents/ { inblock = 0; next }
      inblock && /^\[mcp_servers\.codegraph\]/ { found = 1 }
      END { exit(found ? 0 : 1) }
    ' "$file"; then
    ok "$name MCP codegraph in $file"
    return
  fi
  if awk '
      /^[[:space:]]*\[mcp_servers\.codegraph\][[:space:]]*$/ { inblock = 1; next }
      /^[[:space:]]*\[/ { inblock = 0 }
      inblock && /^[[:space:]]*command[[:space:]]*=[[:space:]]*"codegraph"[[:space:]]*$/ { found = 1 }
      END { exit(found ? 0 : 1) }
    ' "$file"; then
    ok "$name MCP codegraph in $file (user-managed)"
  else
    fail "$name MCP missing codegraph in $file"
  fi
}

check_claude_hook() {
  settings=$1
  hook="$HOME/.claude/hooks/block-pipe-to-shell.sh"
  if [ -x "$hook" ]; then
    ok "guardrail hook $hook"
  else
    fail "guardrail hook missing or not executable: $hook"
  fi
  if [ -f "$settings" ] && jq -e --arg pipe "$hook" \
      '.hooks.PreToolUse[]? | select(.matcher=="Bash") | .hooks[]? | select(.command==$pipe)' \
      "$settings" >/dev/null 2>&1; then
    ok "claude guardrail hook registered in $settings"
  else
    fail "claude guardrail hook not registered in $settings"
  fi
}

check_cursor_policy() {
  file=$1
  if [ -f "$file" ] && jq -e '.permissions.deny | index("Shell(curl)")' "$file" >/dev/null 2>&1; then
    ok "cursor deny-list in $file"
  else
    fail "cursor deny-list missing Shell(curl) in $file"
  fi
}

expected_lang=$(chat_lang)
log "validate targets=$TARGETS lang=$expected_lang"
old_ifs=$IFS
IFS=,
for t in $TARGETS; do
  IFS=$old_ifs
  t=$(printf '%s' "$t" | tr -d ' ')
  [ -n "$t" ] || continue
  envfile="$REPO_ROOT/targets/${t}.env"
  if [ ! -f "$envfile" ]; then
    fail "unknown target $t"
    continue
  fi
  TARGET_MCP_FILE=; TARGET_SKILLS_DIR=; TARGET_AGENTS_FILE=; TARGET_HOOKS_FILE=
  TARGET_MCP_STYLE=cursor; TARGET_SAFETY_HOOK=false
  TARGET_MCP_FILE_ALT=
  TARGET_CURSOR_POLICY=
  # shellcheck disable=SC1090
  . "$envfile"
  check_skill_links "$TARGET_NAME" "$TARGET_SKILLS_DIR"
  check_dangling_links "$TARGET_NAME" "$TARGET_SKILLS_DIR"
  check_skill_links "$TARGET_NAME (~/.agents)" "$AGENTS_SKILLS_DIR"
  case $TARGET_MCP_STYLE in
    opencode) check_opencode_mcp "$TARGET_MCP_FILE" "${TARGET_MCP_FILE_ALT:-}" ;;
    toml) check_toml_mcp "$TARGET_NAME" "$TARGET_MCP_FILE" ;;
    *) check_json_mcp "$TARGET_NAME" "$TARGET_MCP_FILE" mcpServers ;;
  esac
  if [ -n "${TARGET_AGENTS_FILE:-}" ]; then
    check_agents_file "$TARGET_NAME" "$TARGET_AGENTS_FILE" "$expected_lang"
  fi
  if [ "${TARGET_SAFETY_HOOK:-false}" = true ] && [ -n "${TARGET_HOOKS_FILE:-}" ]; then
    check_claude_hook "$TARGET_HOOKS_FILE"
  fi
  if [ -n "${TARGET_CURSOR_POLICY:-}" ]; then
    check_cursor_policy "$TARGET_CURSOR_POLICY"
  fi
done
IFS=$old_ifs

# ~/.agents is shared by every target, so check its links once.
check_dangling_links "shared (~/.agents)" "$AGENTS_SKILLS_DIR"

if [ "$errors" -gt 0 ]; then
  log "validate: $errors issue(s)"
  exit 1
fi
log "validate: ok"
exit 0
