# Optional adapters

Adapters mirror rendered core files into external manager tools (for example magpie).
The core install/sync flow never requires them; deleting this folder is safe.

## Contract

`install.sh --adapters=<name> --adapter-agents=<agent,agent>` runs `scripts/adapters/<name>.sh` once after native sync.

Environment passed to the adapter:

| Variable | Meaning |
| --- | --- |
| `OMA_REPO_ROOT` | Repository root |
| `OMA_RENDERED_AGENTS_MD` | Path to rendered `AGENTS.md` with chat language filled |
| `OMA_AGENTS_LIST` | Comma-separated agents delegated to this adapter |
| `DRY_RUN` | `true` to print actions only |

Rules:

- Single ownership: an agent listed in `OMA_AGENTS_LIST` must not also be a native target in the same install.
- An adapter owns its own state and must be idempotent.
- Files written by native sync (MCP JSON/TOML, AGENTS.md, skills) are not the adapter's responsibility.
- Support `--check` for a read-only verification when useful.
