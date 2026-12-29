# Office overlay example

Copy this folder somewhere outside the public repo (or keep a private clone),
fill in real values, then:

```sh
sh scripts/install.sh --overlay=/path/to/your-office-overlay
```

## Layout

| Path | Effect |
| --- | --- |
| `core/mcp/codegraph.cursor.json` | Replaces repo MCP snippet for Cursor when present |
| `core/mcp/codegraph.opencode.json` | Same for OpenCode |
| `core/AGENTS.md` | Replaces base instructions |
| `AGENTS.append.md` | Appended after the rendered base AGENTS |
| `core/skills/<name>/SKILL.md` | Extra or overriding skills |
| `vendor-skills.txt` | Extra vendor skills installed after the defaults |

Do not commit employer URLs, tokens, or internal hostnames to the public oh-my-agents repo.
