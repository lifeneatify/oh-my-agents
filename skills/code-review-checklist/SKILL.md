---
name: code-review-checklist
description: Use for code review. Systematic checklist covering correctness, design, testing, security, performance, and style.
allowed-tools: Read, Grep, Glob, Bash
---

# Code Review Checklist

## Purpose
Systematic code review framework that ensures every change is evaluated across multiple dimensions. Not a replacement for human judgment — a safety net to catch what humans miss when tired or rushed.

## When to Use
Activate this skill when the user:
- Is reviewing a pull request
- Asks for "code review" or "CR"
- Wants to check if code is ready to merge
- Needs a structured review of a changeset
- Asks "does this look good to merge?"

## Review Dimensions

Review EVERY change against all applicable dimensions. Skip only dimensions clearly irrelevant to the change (e.g., security for a CSS-only change).

### 1. Correctness
*Does the code do what it's supposed to?*

- [ ] Logic matches the requirements/issue description
- [ ] Edge cases handled (empty state, null/undefined, zero, max values)
- [ ] Error paths covered (what happens when a dependency fails?)
- [ ] Concurrency handled (race conditions, deadlocks, stale data)
- [ ] State transitions are valid (can't reach invalid states)
- [ ] Boundary conditions correct (off-by-one, fencepost errors)
- [ ] Idempotency — running the same operation twice produces same result

### 2. Design & Maintainability
*Is the code easy to understand and change?*

- [ ] Follows existing patterns in the codebase (not introducing new patterns without reason)
- [ ] Single Responsibility — each function/class/module does one thing
- [ ] Good names — names reveal intent, not implementation
- [ ] Comments explain WHY, not WHAT (code already says what)
- [ ] No dead code, commented-out code, or TODO/FIXME/HACK without issue reference
- [ ] Appropriate abstraction level — not over-engineered, not under-engineered
- [ ] Dependencies point in right direction (high-level → low-level, not reverse)
- [ ] Public API is minimal — expose only what consumers need

### 3. Testing
*Is the change properly tested?*

- [ ] Tests exist for new functionality
- [ ] Tests cover the failure case, not just the happy path
- [ ] Edge cases tested (empty, error, boundary)
- [ ] Tests are deterministic (no flaky timeouts, no shared mutable state)
- [ ] Test names describe the scenario and expected outcome
- [ ] No test logic in production code (test helpers, test flags)
- [ ] If existing tests were modified: understand why (behavior changed or test was wrong)

### 4. Security
*Could this change introduce a vulnerability?*

- [ ] User input is validated, sanitized, and constrained (type, length, format, range)
- [ ] No direct concatenation of user input into queries, shell commands, or HTML
- [ ] Authentication/authorization checked on every protected operation
- [ ] Secrets, tokens, keys are not hardcoded
- [ ] File paths from user input are sanitized (path traversal prevention)
- [ ] Rate limiting / throttling considered for public endpoints
- [ ] Logging does not expose sensitive data (PII, credentials, tokens)

### 5. Performance
*Could this change cause performance issues?*

- [ ] No N+1 queries (database or API calls in loops)
- [ ] No unnecessary re-computation (memoization, caching where appropriate)
- [ ] No synchronous blocking operations in async contexts
- [ ] Bundle size impact considered (for frontend changes)
- [ ] Large data sets handled efficiently (pagination, streaming, chunking)
- [ ] No memory leaks (unbounded caches, forgotten subscriptions, detached DOM references)
- [ ] Asset loading optimized (lazy loading, code splitting, image optimization)

### 6. Consistency & Style
*Does the code fit the codebase?*

- [ ] Follows project formatting (linter passes, formatter passes)
- [ ] Naming conventions match the project (camelCase, PascalCase, kebab-case, etc.)
- [ ] Import/style ordering matches project conventions
- [ ] Error handling style consistent (same patterns, same error types)
- [ ] No unnecessary stylistic changes mixed with functional changes
- [ ] Commit messages follow project convention (if reviewing commits)
- [ ] Breaking changes are clearly communicated (API changes, schema migrations)

## Review Process

### Step 1: Understand the Change
- Read the PR description / issue the change addresses
- Check what files were changed (glob on diff)
- Identify the core change vs incidental changes

```bash
# Quick overview
git diff --stat origin/main...HEAD
git log --oneline origin/main..HEAD
```

### Step 2: Systematic Check
Run through applicable dimensions above. For each:
- Check items explicitly (don't assume — verify)
- Flag items that pass AND items that fail
- Note items that can't be verified from code alone (ask the author)

### Step 3: Depth over Breadth
- If the change is large, read the critical path deeply rather than skimming everything
- Focus on: changed logic paths, error handling, public API surfaces
- Skim: formatting, comments, trivial renames

### Step 4: Write the Review

Structure feedback in this format:

```
## Summary
[1-2 sentence overview of the change and overall assessment]

## Strengths
- [What the author did well]
- [Good pattern usage, clean code, thorough tests]

## Issues

### Blocking (must fix before merge)
- [File:line] **Issue** — [Why] → [Suggestion]

### Important (should fix before merge)
- [File:line] **Issue** — [Why] → [Suggestion]

### Minor (nice to fix, not blocking)
- [File:line] **Issue** — [Why] → [Suggestion]

## Questions
- [What you're unsure about, asking for clarification]

## Verification
- [ ] All blocking issues addressed
- [ ] All important issues addressed
- [ ] Tests pass
- [ ] No regressions introduced
```

## Review Triage

Not every review needs every dimension. Triage based on risk:

| Change Type | Must Check | Should Check | Can Skip |
|------------|-----------|-------------|----------|
| CSS/HTML only | Correctness, Consistency | Design | Security, Performance |
| Logic change | Correctness, Testing, Design | Security | Performance (if local) |
| API endpoint | Correctness, Security, Testing | Design, Performance | Style |
| Data migration | Correctness, Testing | Security, Performance | Design, Style |
| Config change | Correctness, Security | Consistency | Design, Testing |
| Refactor (no behavior change) | Correctness (no behavior change), Testing | Design, Performance | Security (unless touching security code) |

## Best Practices

1. **Be specific** — "Line 42: null check missing" not "add more validation"
2. **Explain why** — "This creates a race condition because [reason]" not "this is wrong"
3. **Suggest, don't dictate** — "Consider extracting this to a helper" not "move this to a helper"
4. **Acknowledge good code** — Positive reinforcement builds better reviews
5. **Separate opinion from correctness** — "I prefer X" vs "X will cause a bug"
6. **Limit review scope** — >400 line diffs need splitting. Review what you can, flag the rest for follow-up.
7. **Don't review tired** — Schedule reviews when you can focus. A rushed review is worse than a late one.
8. **Assume good intent** — The author probably had a reason. Ask before assuming they're wrong.


