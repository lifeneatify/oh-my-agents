#!/bin/bash
# block-pipe-to-shell.sh
# PreToolUse hook: blocks pipe-to-shell and unsafe inline execution patterns.
# Reads JSON input from stdin, inspects the command, returns deny if dangerous.
# Pure bash — no python3 -c, no jq dependency.

INPUT=$(cat)

# Extract command from PreToolUse JSON without python3 -c
# Input format: {"hookName":"...","tool_input":{"command":"cmd","args":[...]},"...":"..."}
COMMAND=$(echo "$INPUT" | sed -n 's/.*"command"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')

if [ -z "$COMMAND" ]; then
  exit 0
fi

DENY_REASON='Pipe-to-shell blocked by safety hook: use a package manager (brew/apt/npm/pip) or download and inspect the script first'

# Patterns that pipe downloaded content into a shell interpreter
PIPE_PATTERNS=(
  # Direct pipe — curl/wget
  'curl.*\|.*bash'
  'curl.*\|.*sh'
  'wget.*\|.*bash'
  'wget.*\|.*sh'
  'curl.*\|.*sudo.*bash'
  'curl.*\|.*sudo.*sh'
  'wget.*\|.*sudo.*bash'
  'wget.*\|.*sudo.*sh'
  # Direct pipe — aria2c/axel/fetch/powershell
  'aria2c.*\|.*bash'
  'aria2c.*\|.*sh'
  'axel.*\|.*bash'
  'axel.*\|.*sh'
  'fetch.*\|.*bash'
  'fetch.*\|.*sh'
  'curl.*\|.*powershell'
  'curl.*\|.*pwsh'
  'wget.*\|.*powershell'
  'wget.*\|.*pwsh'
  # AND-chaining
  'curl.*&&.*bash'
  'curl.*&&.*sh'
  'wget.*&&.*bash'
  'wget.*&&.*sh'
  # Download to file then execute
  'curl.*-o.*&&.*bash'
  'curl.*-o.*&&.*sh'
  'wget.*-O.*&&.*bash'
  'wget.*-O.*&&.*sh'
  # Semicolon chaining
  'curl.*;.*bash'
  'curl.*;.*sh'
  'wget.*;.*bash'
  'wget.*;.*sh'
  # Command substitution
  'bash.*\$\(.*curl'
  'bash.*\$\(.*wget'
  'sh.*\$\(.*curl'
  'sh.*\$\(.*wget'
  # xargs from download
  'curl.*\|.*xargs.*bash'
  'curl.*\|.*xargs.*sh'
  'wget.*\|.*xargs.*bash'
  'wget.*\|.*xargs.*sh'
  # python3 inline remote execution
  'python3 -c.*import.*urllib'
  'python3 -c.*import.*requests'
  'python3 -c.*import.*subprocess'
  'python3 -c.*exec\('
  'python3 -c.*__import__'
)

for pattern in "${PIPE_PATTERNS[@]}"; do
  if echo "$COMMAND" | grep -qiE "$pattern"; then
    printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$DENY_REASON"
    exit 0
  fi
done

exit 0
