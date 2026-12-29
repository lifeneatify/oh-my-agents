# oh-my-agents

Shared coding-agent setup for **Cursor**, **OpenCode**, **Claude Code**, **Codex**, and **Grok Build** (opt-in). File-based sync writes each agent's native config; no external manager is required. Magpie can be mirrored later through the optional adapter.

## Quick start

```sh
git clone git@github.com:lifeneatify/oh-my-agents.git ~/.config/oh-my-agents
sh ~/.config/oh-my-agents/scripts/install.sh
sh ~/.config/oh-my-agents/scripts/validate.sh
```

Restart agents after install so MCP and instructions reload.

## Commands

```sh
sh scripts/install.sh
sh scripts/install.sh --dry-run
sh scripts/install.sh --targets=cursor,opencode
sh scripts/install.sh --targets=grok
sh scripts/install.sh --overlay=~/.config/oh-my-agents-overlay
sh scripts/install.sh --no-vendor
sh scripts/install.sh --brew
sh scripts/install.sh --adapters=magpie --adapter-agents=gemini
sh scripts/brew.sh
sh scripts/brew.sh --dry-run
sh scripts/prune-legacy.sh --dry-run
sh scripts/prune-legacy.sh --yes
sh scripts/sync.sh cursor,opencode,claude,codex
sh scripts/validate.sh
sh scripts/uninstall.sh
sh scripts/uninstall.sh --restore-backup
```

## Targets

| Target | Config files |
| --- | --- |
| `cursor` | `~/.cursor/mcp.json`, `~/.cursor/skills`, `~/.cursor/AGENTS.md`, `~/.cursor/hooks.json` |
| `opencode` | `~/.config/opencode/opencode.json(c)`, `~/.config/opencode/skills`, `~/.config/opencode/AGENTS.md` |
| `claude` | `~/.claude.json`, `~/.claude/skills`, `~/.claude/CLAUDE.md`, `~/.claude/settings.json`, `~/.claude/hooks/` |
| `codex` | `~/.codex/config.toml`, `~/.codex/skills`, `~/.codex/AGENTS.md` |
| `grok` | `~/.grok/config.toml`, `~/.grok/skills`, `~/.grok/AGENTS.md` |

Default targets: `cursor,opencode,claude,codex`. Add `grok` with `--targets` or `OH_MY_AGENTS_TARGETS`. New agents can be added by creating `targets/<name>.env` and an MCP fragment in `mcp/`.

Shared skills are symlinked into `~/.agents/skills` and each target's skills directory.

## Guardrails (not a sandbox)

The hook and deny lists below reduce accidental unsafe commands. They are
pattern-based guardrails, **not a security boundary**: other tools, encodings,
or shell syntax can bypass them, and host agents still run with your user's
filesystem and network access.

- Claude Code: `hooks/block-pipe-to-shell.sh` blocks pipe-to-shell and inline remote Python via a `PreToolUse` Bash hook.
- OpenCode: `permission.bash` denies `curl`, `wget`, inline `python -c`, and related downloaders. It does not deny `sh`/`bash` so local scripts still run.
- All agents: `AGENTS.md` includes shared pipe-to-shell, inline Python, official-source, and sandbox-boundary rules.
- Cursor CLI: `~/.cursor/cli-config.json` `permissions.deny` denies `curl`, `wget`, inline `python -c`, and related downloaders (merged with existing policy).
- Codex: `~/.codex/config.toml` includes the same deny patterns under `[permission]`.

For untrusted repositories, PRs, install scripts, or auto-approved unattended
runs, use an isolated VM/container with default-deny egress and no host mounts
(`docker.sock`, home directory, SSH agent, keychain). Keep provider keys and
other credentials out of the sandbox environment.

## Overlay (company / machine)

See `overlays/office.example/`. Copy it outside the public repo and pass `--overlay=DIR`.

| Path | Effect |
| --- | --- |
| `AGENTS.md` | Replaces base instructions |
| `AGENTS.append.md` | Appended after rendered base AGENTS |
| `mcp/<file>` | Replaces matching MCP fragment |
| `skills/<name>/SKILL.md` | Adds or overrides a first-party skill |
| `vendor-skills.txt` | Extra vendor skills installed after defaults |

Backups go to `~/.local/share/oh-my-agents/backups/<stamp>/` and only when a file actually changes.

## Optional adapters

`scripts/adapters/` holds optional external mirrors. Core install never requires them. See `scripts/adapters/README.md` for the contract; a magpie adapter is included at `scripts/adapters/magpie.sh`.

An agent may be owned by either native sync or an adapter in one run, never both.

## Layout

| Path | Purpose |
| --- | --- |
| `AGENTS.md` | Shared rules (`{{OH_MY_AGENTS_LANG}}`) |
| `Brewfile` | Homebrew casks (Orca, Rex) |
| `mcp/` | Per-style CodeGraph MCP fragments |
| `skills/` | Shared skills (CodeGraph, RTK, find-skills) |
| `hooks/` | Claude guardrail hook |
| `targets/` | Per-agent destination paths and style |
| `overlays/office.example/` | Overlay template |
| `scripts/install.sh` | Entry point |
| `scripts/sync.sh` | Native file sync |
| `scripts/brew.sh` | Homebrew cask install (opt-in with `--brew`, skips installed) |
| `scripts/vendor.sh` | Public skill install (skips existing; prunes removed) |
| `scripts/prune-legacy.sh` | Remove retired vendor skills from older installs |
| `scripts/validate.sh` | Symlink, MCP, AGENTS and hook checks |
| `scripts/uninstall.sh` | Remove owned skill links; optional backup restore |
| `scripts/adapters/` | Optional adapters (magpie) |
| `vendor-skills.txt` | Public skill manifest |

## Language

```sh
OH_MY_AGENTS_LANG=zh-Hant sh scripts/install.sh
```

Default uses macOS `AppleLanguages` first entry, then `$LC_ALL`, `$LANG`, `en_US`.

## Requirements

- `jq` (MCP merge and validation)
- Homebrew on macOS (optional; installs `Brewfile` casks only with `--brew`)
- `npx` + Node.js 22.20+ (vendor skills only)
- `codegraph` on `PATH` for MCP
- `rtk` on `PATH` for Cursor/Claude RTK hooks (optional)
- `magpie` only when using the optional adapter

## Uninstall

`uninstall.sh` removes skill symlinks owned by this repo. MCP, AGENTS, and hooks stay unless you pass `--restore-backup` to restore the newest backup snapshot.
