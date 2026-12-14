---
name: architecture-review
description: Use for architecture review. Evaluates coupling, cohesion, dependency structure, scalability, and design trade-offs.
allowed-tools: Read, Grep, Glob, Bash, WebSearch, WebFetch
---

# Architecture Review

## Purpose
Systematically evaluate software architecture to identify structural issues, coupling patterns, and design trade-offs before they become expensive to fix.

## When to Use
Activate this skill when the user:
- Asks for "architecture review" or "architecture assessment"
- Is planning a major refactor or rewrite
- Wants to understand a codebase's structure
- Needs to evaluate a design proposal or RFC
- Is onboarding to a new codebase and wants to understand its architecture
- Is considering adopting a new pattern or library
- Asks "is this architecture sustainable?"

## Review Levels

### Level 1: System Architecture
The big picture — how the system fits together.

**Focus areas:**
- System boundaries and service decomposition
- Communication patterns (sync vs async, protocols)
- Data flow end-to-end
- Deployment architecture and infrastructure dependencies
- External integrations and coupling to them

**Questions to answer:**
- Can each service/component be deployed independently?
- What happens when each dependency is unavailable?
- Is there a clear data ownership boundary?
- Are there synchronous chains where async would be better?
- What's the blast radius of a failure in each component?

### Level 2: Module Architecture
Internal structure — how code is organized within a service or application.

**Focus areas:**
- Module boundaries and public APIs
- Dependency direction (does infrastructure depend on domain or vice versa?)
- Import/export structure
- Configuration management
- Error handling strategy

**Questions to answer:**
- Can you understand what a module does without reading its internals?
- Are dependencies pointing in the right direction (high-level → low-level)?
- Would changing a database schema require changes in the UI layer?
- Are there circular dependencies?
- Is business logic mixed with infrastructure concerns?

### Level 3: Code Architecture
Implementation patterns — how individual components are structured.

**Focus areas:**
- Component/class responsibility
- State management approach
- Error propagation patterns
- Testing strategy and testability
- Pattern consistency (does every module solve similar problems similarly?)

**Questions to answer:**
- Is each function/class responsible for one thing?
- Can each unit be tested in isolation?
- Are error paths as well-designed as happy paths?
- Would a new developer know where to make a change?

## Review Process

### Phase 1: Context Gathering

Read the following (in order of importance):
1. Project README and any existing architecture docs
2. Top-level directory structure (src/, lib/, packages/, etc.)
3. Key configuration files (package.json, tsconfig, Makefile, Dockerfile, CI config)
4. 1-2 representative implementation files from each major module

```bash
# Quick structure overview
find . -maxdepth 3 -type d | head -40

# Dependency insight (Node/TS)
rg "from ['\"]" --include="*.ts" --include="*.tsx" | rg -v "node_modules" | awk '{print $2}' | sort | uniq -c | sort -rn | head -20

# Entry points
ls -la src/index.ts src/main.ts src/app.ts 2>/dev/null || ls -la index.ts main.ts app.ts 2>/dev/null
```

### Phase 2: Pattern Detection

Analyze the codebase for architectural patterns and anti-patterns:

```bash
# Circular dependency risk — files importing each other
# Long files (potential SRP violations)
find . -type f \( -name "*.ts" -o -name "*.tsx" -o -name "*.js" \) \
  -not -path "*/node_modules/*" -not -path "*/dist/*" \
  -exec wc -l {} + | sort -rn | head -15

# God objects / large classes
rg "class \w+" --include="*.ts" --include="*.tsx" -l | head -20

# Business logic in infrastructure layers
rg "import.*db\|import.*repository\|import.*api" --include="*.ts" --include="*.tsx" | rg -v "test\|spec\|\.d\.ts" | head -30
```

### Phase 3: Architecture Documentation

If this is a new codebase, create a lightweight architecture map:

```markdown
# Architecture Map

## Module Structure
[ASCII tree or bullet list of major modules]

## Dependency Flow
[Which modules depend on which — identify direction and cycles]

## Data Flow
[End-to-end: user input → processing → storage → response]

## Key Patterns
[What patterns are consistently used across the codebase]

## Notable Deviations
[Where the code diverges from its own patterns — are these justified?]

## Risk Areas
[Architectural risks ranked by impact × likelihood]
```

### Phase 4: Trade-off Analysis

For each significant architectural decision found, describe:

| Decision | Current Approach | Trade-offs | Alternative | Recommendation |
|----------|-----------------|------------|-------------|----------------|
| [decision] | [how it is] | [pros/cons] | [what else] | [keep/change] |

Focus on decisions that are:
- Costly to change later (database, service boundaries, API contracts)
- Affecting multiple teams or systems
- Creating observable pain (slow deployments, frequent bugs in one area)
- Inconsistent with the rest of the codebase

### Phase 5: Recommendations

Prioritize by impact × effort:

| Priority | Recommendation | Impact | Effort | Notes |
|----------|---------------|--------|--------|-------|
| P0 | [must fix] | High | [S/M/L/XL] | [why] |
| P1 | [should fix] | Med | [S/M/L/XL] | [why] |
| P2 | [nice to fix] | Low | [S/M/L/XL] | [why] |

Each recommendation should include:
- **What**: concrete change
- **Why**: specific evidence from this codebase
- **How**: suggested approach (not implementation, just direction)
- **Risk**: what could go wrong with this change

## Output Format

Generate a structured report:

```markdown
# Architecture Review: [Project Name]

## Executive Summary
[2-3 sentence overview of findings]

## Architecture Overview
[Brief description of current architecture]

## Strengths
- [What the architecture does well]
- [Patterns worth preserving]

## Concerns (by severity)
### P0: Critical
- [Issue] — [Impact] → [Recommendation]

### P1: Important
- [Issue] — [Impact] → [Recommendation]

### P2: Improvement
- [Issue] — [Impact] → [Recommendation]

## Key Metrics
- Total modules: [N]
- Circular dependencies: [N]
- Files > 300 lines: [N]
- Test files ratio: [%]

## Open Questions
[What you couldn't determine and how to find out]

## Action Items
1. [ ] [Owner] [Action] — [Timeline]
```

## Best Practices

1. **Prefer questions over conclusions** — Architecture is about trade-offs. Frame findings as testable hypotheses, not judgments.
2. **Look for consistent inconsistency** — A codebase that's consistently procedural is fine. One that mixes procedural, OOP, and functional without reason is a problem.
3. **Cost of change matters most** — Architecture is good when changing one thing doesn't break three unrelated things. Measure this.
4. **Include what's working** — Architecture reviews should celebrate good patterns too, not just surface problems.
5. **Blast radius awareness** — For each component, ask: "If this breaks, what else breaks?" Chain those relationships.
6. **Context matters** — A startup's monolith is rational. An enterprise monolith serving 50 teams is technical debt. Calibrate to context.


