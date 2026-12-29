#!/bin/sh
# Apply shared AGENTS, skills, MCP and hooks to native agent targets.
# Usage: sync.sh [--dry-run] [target,target...]
set -u

. "$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/lib.sh"

TARGETS=
for arg in "$@"; do
  case $arg in
    --dry-run) DRY_RUN=true ;;
    -*) log "unknown option: $arg" >&2; exit 1 ;;
    *) TARGETS=$arg ;;
  esac
done
TARGETS=${TARGETS:-${OH_MY_AGENTS_TARGETS:-cursor,opencode,claude,codex}}

normalize_overlay

if ! command -v jq >/dev/null 2>&1; then
  log "jq is required for MCP merge" >&2
  exit 1
fi

merge_json_mcp() {
  dest=$1
  src=$2
  if [ "$DRY_RUN" = true ]; then
    log "dry   merge mcp -> $dest"
    return 0
  fi
  if [ ! -f "$dest" ]; then
    run mkdir -p "$(dirname "$dest")"
    if [ "$DRY_RUN" = true ]; then
      log "dry   create $dest"
    else
      printf '%s\n' '{"mcpServers":{}}' > "$dest"
    fi
  fi
  tmp=$(mktemp)
  if ! jq -s '.[0] as $d | .[1] as $s |
      $d * {mcpServers: (($d.mcpServers // {}) * ($s.mcpServers // {}))}' \
      "$dest" "$src" > "$tmp"; then
    log "warn  MCP merge failed for $dest" >&2
    rm -f "$tmp"
    return 0
  fi
  install_tmp_file "$tmp" "$dest"
}

merge_opencode_mcp() {
  dest=$1
  src=$2
  alt=${3:-}
  if [ ! -f "$dest" ] && [ -n "$alt" ] && [ -f "$alt" ]; then
    dest=$alt
  fi
  if [ "$DRY_RUN" = true ]; then
    log "dry   merge mcp -> $dest"
    return 0
  fi
  if [ ! -f "$dest" ]; then
    mkdir -p "$(dirname "$dest")"
    printf '%s\n' '{"$schema":"https://opencode.ai/config.json","mcp":{}}' > "$dest"
  fi
  stripped=$(mktemp)
  tmp=$(mktemp)
  case $dest in
    *.jsonc) strip_jsonc "$dest" > "$stripped" ;;
    *) cp "$dest" "$stripped" ;;
  esac
  if ! jq -s '.[0] as $d | .[1] as $s |
      $d
      | .mcp = (($d.mcp // {}) * ($s.mcp // {}))
      | .permission = (($d.permission // {})
        | .bash = (($d.permission.bash // {}) * ($s.permission.bash // {})))' \
      "$stripped" "$src" > "$tmp"; then
    log "warn  MCP merge failed for $dest" >&2
    rm -f "$tmp" "$stripped"
    return 0
  fi
  rm -f "$stripped"
  install_tmp_file "$tmp" "$dest"
}

# Merge a TOML fragment using marker comments instead of guessing tables.
merge_toml_mcp() {
  dest=$1
  src=$2
  if [ "$DRY_RUN" = true ]; then
    log "dry   merge mcp -> $dest (toml)"
    return 0
  fi
  if [ -f "$dest" ] && ! grep -q '^# >>> oh-my-agents' "$dest" &&
     grep -q '^[[:space:]]*\[mcp_servers\.codegraph\]' "$dest"; then
    log "warn  $dest already has [mcp_servers.codegraph] without oh-my-agents markers; leaving it untouched" >&2
    return 0
  fi
  body=$(mktemp)
  {
    printf '%s\n' '# >>> oh-my-agents'
    grep -v '^[[:space:]]*#' "$src"
    printf '%s\n' '# <<< oh-my-agents'
  } > "$body"
  stripped=$(mktemp)
  if [ -f "$dest" ] && grep -q '^# >>> oh-my-agents' "$dest"; then
    awk '
      /^# >>> oh-my-agents/ { skip = 1; next }
      /^# <<< oh-my-agents/ { skip = 0; next }
      skip { next }
      { print }
    ' "$dest" > "$stripped"
  elif [ -f "$dest" ]; then
    cat "$dest" > "$stripped"
  else
    : > "$stripped"
  fi
  # Drop trailing blank lines so repeated runs produce identical bytes.
  tmp=$(mktemp)
  awk '{ lines[NR] = $0 } END { n = NR; while (n > 0 && lines[n] ~ /^[[:space:]]*$/) n--; for (i = 1; i <= n; i++) print lines[i] }' \
    "$stripped" > "$tmp"
  rm -f "$stripped"
  if [ -s "$tmp" ]; then printf '\n' >> "$tmp"; fi
  cat "$body" >> "$tmp"
  rm -f "$body"
  install_tmp_file "$tmp" "$dest"
}

ensure_cursor_rtk_hook() {
  hooks=$1
  if ! command -v rtk >/dev/null 2>&1; then
    log "skip  rtk not on PATH; Cursor hook not written"
    return 0
  fi
  if [ "$DRY_RUN" = true ]; then
    log "dry   ensure rtk hook in $hooks"
    return 0
  fi
  if [ -f "$hooks" ]; then
    if jq -e '.hooks.preToolUse[]? | select(.command=="rtk hook cursor")' "$hooks" >/dev/null 2>&1; then
      log "ok    rtk hook in $hooks"
      return 0
    fi
    tmp=$(mktemp)
    if ! jq '.hooks.preToolUse = ((.hooks.preToolUse // []) + [{"command":"rtk hook cursor","matcher":"Shell"}]) | .version = (.version // 1)' \
        "$hooks" > "$tmp"; then
      log "warn  could not merge $hooks" >&2
      rm -f "$tmp"
      return 0
    fi
    install_tmp_file "$tmp" "$hooks"
    return 0
  fi
  tmp=$(mktemp)
  cat > "$tmp" <<'EOF'
{
  "version": 1,
  "hooks": {
    "preToolUse": [
      {
        "command": "rtk hook cursor",
        "matcher": "Shell"
      }
    ]
  }
}
EOF
  install_tmp_file "$tmp" "$hooks"
}

ensure_claude_settings() {
  settings=$1
  hook_src="$REPO_ROOT/hooks/block-pipe-to-shell.sh"
  hook_dst="$HOME/.claude/hooks/block-pipe-to-shell.sh"
  if [ "$DRY_RUN" = true ]; then
    log "dry   install guardrail hook -> $hook_dst"
    log "dry   merge claude hooks -> $settings"
    return 0
  fi
  mkdir -p "$(dirname "$hook_dst")"
  if [ -f "$hook_src" ]; then
    tmp_hook=$(mktemp)
    cp "$hook_src" "$tmp_hook"
    chmod +x "$tmp_hook"
    if [ -f "$hook_dst" ] && cmp -s "$tmp_hook" "$hook_dst"; then
      chmod +x "$hook_dst"
      rm -f "$tmp_hook"
      log "ok    $hook_dst"
    else
      if [ -f "$hook_dst" ]; then backup_file "$hook_dst"; fi
      mv "$tmp_hook" "$hook_dst"
      chmod +x "$hook_dst"
      log "write $hook_dst"
    fi
  fi
  if [ ! -f "$settings" ]; then
    printf '%s\n' '{}' > "$settings"
  fi
  want_rtk=false
  if command -v rtk >/dev/null 2>&1; then want_rtk=true; fi
  tmp=$(mktemp)
  if ! jq --arg pipe "$hook_dst" --arg rtk "rtk hook claude" --argjson want_rtk "$want_rtk" '
      .hooks = (.hooks // {})
      | .hooks.PreToolUse = (.hooks.PreToolUse // [])
      | (if any(.hooks.PreToolUse[]?; .matcher == "Bash") then . else
          .hooks.PreToolUse += [{"matcher":"Bash","hooks":[]}] end)
      | .hooks.PreToolUse = [
          .hooks.PreToolUse[]
          | if .matcher == "Bash" then
              .hooks = ((.hooks // []) as $h
                | $h
                + (if any($h[]?; .command == $pipe) then [] else
                    [{"type":"command","command":$pipe,"args":[]}] end)
                + (if ($want_rtk == true and (any($h[]?; .command == $rtk) | not)) then
                    [{"type":"command","command":$rtk,"args":[]}] else [] end))
            else . end
        ]
    ' "$settings" > "$tmp"; then
    log "warn  could not merge $settings" >&2
    rm -f "$tmp"
    return 0
  fi
  install_tmp_file "$tmp" "$settings"
}

ensure_cursor_policy() {
  policy=$1
  if [ "$DRY_RUN" = true ]; then
    log "dry   merge cursor deny-list -> $policy"
    return 0
  fi
  mkdir -p "$(dirname "$policy")"
  if [ ! -f "$policy" ]; then
    printf '%s\n' '{}' > "$policy"
  fi
  tmp=$(mktemp)
  if ! jq '
      .permissions = ((.permissions // {})
        | .deny = (((.deny // []) + [
            "Shell(curl)", "Shell(wget)", "Shell(aria2c)", "Shell(axel)",
            "Shell(fetch)", "Shell(python3 -c)", "Shell(python -c)"
          ]) | unique)
        | .allow = (.allow // []))
      | .version = (.version // 1)
    ' "$policy" > "$tmp"; then
    log "warn  could not merge $policy" >&2
    rm -f "$tmp"
    return 0
  fi
  install_tmp_file "$tmp" "$policy"
}

sync_target() {
  name=$1
  envfile="$REPO_ROOT/targets/${name}.env"
  if [ ! -f "$envfile" ]; then
    log "warn  unknown target $name (missing targets/${name}.env)" >&2
    return 1
  fi
  TARGET_MCP_FILE=; TARGET_SKILLS_DIR=; TARGET_AGENTS_FILE=; TARGET_HOOKS_FILE=
  TARGET_MCP_SOURCE=; TARGET_MCP_STYLE=cursor; TARGET_RTK=false; TARGET_SAFETY_HOOK=false
  TARGET_MCP_FILE_ALT=
  TARGET_CURSOR_POLICY=
  # shellcheck disable=SC1090
  . "$envfile"
  log "── sync $TARGET_NAME ──"
  link_skills "$TARGET_SKILLS_DIR"
  src=$(core_file "$TARGET_MCP_SOURCE")
  case $TARGET_MCP_STYLE in
    opencode) merge_opencode_mcp "$TARGET_MCP_FILE" "$src" "${TARGET_MCP_FILE_ALT:-}" ;;
    toml) merge_toml_mcp "$TARGET_MCP_FILE" "$src" ;;
    *) merge_json_mcp "$TARGET_MCP_FILE" "$src" ;;
  esac
  render_agents "$TARGET_AGENTS_FILE"
  if [ "$TARGET_RTK" = true ] && [ -n "${TARGET_HOOKS_FILE:-}" ]; then
    case $TARGET_NAME in
      claude) ensure_claude_settings "$TARGET_HOOKS_FILE" ;;
      *) ensure_cursor_rtk_hook "$TARGET_HOOKS_FILE" ;;
    esac
  elif [ "${TARGET_SAFETY_HOOK:-false}" = true ] && [ -n "${TARGET_HOOKS_FILE:-}" ]; then
    ensure_claude_settings "$TARGET_HOOKS_FILE"
  fi
  if [ -n "${TARGET_CURSOR_POLICY:-}" ]; then
    ensure_cursor_policy "$TARGET_CURSOR_POLICY"
  fi
}

log "sync  targets=$TARGETS dry_run=$DRY_RUN lang=$(chat_lang)"
[ -n "$OVERLAY" ] && log "overlay $OVERLAY"

old_ifs=$IFS
IFS=,
for t in $TARGETS; do
  IFS=$old_ifs
  t=$(printf '%s' "$t" | tr -d ' ')
  [ -n "$t" ] || continue
  sync_target "$t" || exit 1
done
IFS=$old_ifs
log "done  sync"
