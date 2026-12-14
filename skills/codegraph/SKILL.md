---
name: codegraph
description: Use CodeGraph instead of grep when the repository has a .codegraph index.
---

# CodeGraph

Use this when the current repository contains a `.codegraph/` directory.

- Prefer `codegraph explore` or the `codegraph_*` MCP tools before grep or broad file reads.
- `codegraph explore "<symbol or question>"` returns the relevant source and the call path.
- If there is no `.codegraph/` directory, skip CodeGraph. Do not run `codegraph init` unless the user asks.
