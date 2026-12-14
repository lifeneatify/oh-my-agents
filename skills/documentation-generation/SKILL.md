---
name: documentation-generation
description: Use for documentation. Generates README, API reference, architecture docs, and changelog from code.
allowed-tools: Read, Grep, Glob, Bash, WebSearch
---

# Documentation Generation

## Purpose
Generate accurate, maintainable project documentation by extracting information from code, configuration, and git history rather than writing from scratch or guessing.

## When to Use
Activate this skill when the user:
- Asks for "README" or "documentation"
- Wants to create docs for a new project
- Needs to update existing documentation
- Wants API documentation for a library
- Needs a changelog or release notes
- Asks for a "contributing guide"
- Wants architecture documentation
- Is publishing a package or open-source project

## Documentation Types

### Type A: README (project overview)
Generated from: project metadata, directory structure, key interfaces, quickstart

### Type B: API Reference
Generated from: function/class signatures, exports, type definitions, JSDoc

### Type C: Architecture Docs
Generated from: module structure, dependency graph, entry points, config

### Type D: Changelog
Generated from: git log, commit messages, PR titles

### Type E: Contributing Guide
Generated from: project conventions, test setup, CI config, lint rules

## Process

### Phase 1: Gather Sources

Always gather data from the codebase first. Documentation must reflect what the code actually does, not what the author intended.

```bash
# Project metadata
cat package.json 2>/dev/null || cat Cargo.toml 2>/dev/null || cat pyproject.toml 2>/dev/null

# Entry points
ls src/index.ts src/main.ts src/lib.rs src/main.py 2>/dev/null

# Key interfaces
rg "export (function|class|interface|type|const)" --include="*.ts" --include="*.tsx" \
  --glob '!node_modules' --glob '!*.test.*' --glob '!*.spec.*' | head -40

# Quickstart dependencies
rg "from ['\"]" --include="*.ts" --glob '!node_modules' | head -20

# Test setup
ls vitest.config.ts jest.config.ts pytest.ini Cargo.toml 2>/dev/null
```

### Phase 2: Structure First

Plan document structure before writing content:

**README structure:**
```markdown
# [Project Name]
> [One-line description]

## Installation
[Prerequisites, install command, verification step]

## Quick Start
[Minimal working example — copy, paste, run]

## Usage
[Core use cases with code examples. Prefer concrete examples over abstract descriptions.]

## API (if applicable)
[Public API surface — functions, classes, types, configuration]

## Configuration (if applicable)
[All config options with defaults and descriptions]

## Development
[Setup, test, build, lint commands]

## Architecture (optional)
[High-level structure for complex projects]

## Contributing (optional)
[Link to CONTRIBUTING.md or brief notes]

## License
[License name]
```

**API Reference structure:**
```markdown
# API Reference

## [Function/Class Name]
```typescript
function doThing(options: Options): Result
```

**Description**: [what it does]

**Parameters**: [table: name, type, required, description, default]

**Returns**: [type, description]

**Example**:
```typescript
// Run this and show the output
```

**Edge Cases**:
- [What happens with empty input, errors, null, etc.]
```

### Phase 3: Write from Sources

Rules for every documentation section:

1. **Derive from code, not imagination** — Every claim in the docs should be traceable to actual code, config, or behavior. If you can't find it in the code, don't claim it.
2. **Example-first** — For usage docs, write the example first, then describe it. A worked example is worth 10 paragraphs.
3. **Show, don't tell** — Instead of "the configuration supports customization", show `customOption: true` and what it does.
4. **Copy-paste confidence** — Every code example should be runnable. Verify if possible.
5. **Document the contract, not the implementation** — What it does matters more than how it does it.

### Phase 4: Cross-reference

After writing, verify:

- [ ] Are all exported functions/classes/types documented?
- [ ] Are all config options documented?
- [ ] Do code examples actually work?
- [ ] Are error cases and limitations mentioned?
- [ ] Is the install command correct for the current package version?
- [ ] Do example outputs match actual code behavior?
- [ ] Are links to other docs working?

### Phase 5: README — The Anti-Pattern Checklist

- [ ] **No "Getting Started" that assumes the reader already knows everything** — Include exact commands, expected outputs, troubleshooting for common setup issues
- [ ] **No placeholder badges** (CI status for a project without CI, coverage for an untested project)
- [ ] **No "project is in early stage" apology** — Either it's usable or it's not. If it's not, say what's missing.
- [ ] **No vague feature descriptions** — "High performance" means nothing. Show benchmarks or explain the architecture.
- [ ] **No README-only examples** — Examples in docs should be examples you run, not examples you read.
- [ ] **No out-of-date screenshots** — Screenshots rot. Use ASCII, code blocks, or skip visuals.

### Phase 6: Changelog Generation

```bash
git log --oneline --no-decorate tag/v1.0.0..HEAD
```

Format (Keep a Changelog convention):
```markdown
## [1.1.0] - YYYY-MM-DD

### Added
- [new feature] (#issue)

### Changed
- [breaking or notable change] (#pr)

### Fixed
- [bug fix] (#issue)

### Deprecated
- [will be removed in future version]

### Security
- [vulnerability fix]
```

Group commits by type:
- `feat:` → Added
- `fix:` → Fixed
- `refactor|perf:` → Changed
- `docs:` → (documentation changes usually not in changelog unless significant)

### Phase 7: Architecture Documentation

For complex projects, generate:

```markdown
# Architecture Overview

## Module Map
```
src/
  cli/          — CLI entry point and command routing
  core/         — Business logic (no I/O dependencies)
  storage/      — Data persistence (files, database)
  api/          — HTTP/REST interface
```

## Data Flow
```
User → CLI → Command → Core → Storage
                         ↕
                       API ← External
```

## Key Patterns
- **Dependency Injection**: Core modules receive dependencies via constructor
- **Repository Pattern**: Storage layer abstracted behind interfaces
- **Error Handling**: Domain errors in core/, HTTP errors in api/
```

## Best Practices

1. **Accurate over complete** — An accurate short doc is better than a comprehensive wrong one.
2. **Maintain the maintainer** — Documentation that's hard to update won't be updated. Keep it close to the code.
3. **One source of truth** — Don't repeat information. Reference it. When details change, you update one place.
4. **Document WHY, not WHAT** — Code already shows what it does. Docs should explain why it works this way.
5. **Version your docs** — Inline docs (JSDoc, docstrings) version with the code. README and guides are per-release.
6. **The user doesn't have your context** — When writing, assume the reader is a new team member or your future self 6 months from now.
7. **Examples are contracts** — If an example breaks, users lose trust. Keep examples tested or verifiable.


