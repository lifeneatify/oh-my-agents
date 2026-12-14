---
name: project-health-analyzer
description: Use for project health checks. Analyzes code quality, architecture, security, performance, and technical debt.
allowed-tools: Read, Grep, Glob, Bash
---

# Project Health Analyzer

## Purpose
Perform comprehensive project health checks covering code quality, architecture, security, performance, and technical debt assessment.

## When to Use
Activate this skill when the user:
- Asks for "project health check" or "project analysis"
- Wants to understand current project status
- Needs architecture assessment
- Requests code quality review
- Mentions "technical debt" or "code smells"
- Wants risk assessment before refactoring
- Needs a baseline before starting improvements

## Analysis Framework

### 1. Project Discovery Phase
```bash
# Identify project type and structure
- Check package.json / requirements.txt / go.mod / Cargo.toml
- Identify framework (React, Vue, Angular, Django, Flask, etc.)
- Map directory structure
- Count total files and lines of code
```

### 2. Code Quality Assessment

**Metrics to Collect**:
- Total lines of code (excluding node_modules, vendor, etc.)
- Number of files by type
- Average file size
- Largest files (potential refactoring candidates)
- Code duplication patterns
- Complexity indicators

**Tools to Use**:
```bash
# Find large files
find . -type f -name "*.ts" -o -name "*.tsx" -o -name "*.js" -o -name "*.jsx" | \
  xargs wc -l | sort -rn | head -20

# Identify potential code smells
grep -r "TODO\|FIXME\|HACK\|XXX" --include="*.ts" --include="*.tsx"
```

### 3. Architecture Analysis

**Focus Areas**:
- Component/module organization
- Dependency structure
- State management patterns
- API integration approach
- Data flow architecture

**Questions to Answer**:
- Is the architecture consistent?
- Are there circular dependencies?
- Is separation of concerns maintained?
- Are there architectural anti-patterns?

### 4. Security Assessment

**Check for Common Vulnerabilities**:
```bash
# XSS vulnerabilities
grep -r "innerHTML\|dangerouslySetInnerHTML" --include="*.tsx" --include="*.jsx"

# Hardcoded secrets
grep -r "password\|secret\|api_key\|token" --include="*.ts" --include="*.js" | \
  grep -v "node_modules"

# Unsafe dependencies
npm audit || yarn audit
```

### 5. Performance Analysis

**Areas to Examine**:
- Bundle size (check build output)
- Lazy loading implementation
- Image optimization
- Unnecessary re-renders (React)
- N+1 query problems (backend)
- Caching strategies

### 6. Technical Debt Identification

**Debt Categories**:
- **Code Debt**: Duplicated code, complex functions, magic numbers
- **Design Debt**: Architectural shortcuts, missing abstractions
- **Documentation Debt**: Missing or outdated docs
- **Test Debt**: Low coverage, missing critical tests
- **Infrastructure Debt**: Outdated dependencies, config issues

## Output Format

Generate a structured report in `claudedocs/project-health-report-YYYY-MM-DD.md`:

```markdown
# Project Health Report

**Project**: [Name]
**Date**: [YYYY-MM-DD]
**Analyzed by**: Claude + project-health-analyzer skill

## Executive Summary
[High-level overview with health score: Excellent/Good/Fair/Poor]

## 📊 Project Overview
- **Framework**: [React/Vue/etc]
- **Language**: [TypeScript/JavaScript/etc]
- **Total Files**: [count]
- **Total LOC**: [count]
- **Last Activity**: [date]

## 🎯 Health Scores

| Category | Score | Status |
|----------|-------|--------|
| Code Quality | [0-100] | [🟢/🟡/🔴] |
| Architecture | [0-100] | [🟢/🟡/🔴] |
| Security | [0-100] | [🟢/🟡/🔴] |
| Performance | [0-100] | [🟢/🟡/🔴] |
| Technical Debt | [0-100] | [🟢/🟡/🔴] |

## 🔍 Detailed Findings

### Code Quality
**Strengths**:
- [List positive findings]

**Issues**:
- [List concerns with file:line references]

**Recommendations**:
- [Actionable improvements]

### Architecture
[Repeat structure for each category]

### Security
[Security findings]

### Performance
[Performance findings]

### Technical Debt
**High Priority Debt**:
1. [Issue] - Impact: [High/Medium/Low]
2. ...

## 🚨 Critical Issues
[Issues requiring immediate attention]

## 💡 Quick Wins
[Easy improvements with high impact]

## 📋 Recommended Action Plan

**Phase 1 (1-2 weeks): Critical Fixes**
- [ ] [Action item]

**Phase 2 (2-4 weeks): High-Priority Improvements**
- [ ] [Action item]

**Phase 3 (1-2 months): Technical Debt Reduction**
- [ ] [Action item]

## 📈 Metrics Baseline
[Store metrics for future comparison]
```

## Best Practices

1. **Be Thorough But Efficient**
   - Don't read every file - sample strategically
   - Focus on patterns, not individual issues
   - Use grep/find for pattern detection

2. **Context Awareness**
   - Consider project age and size
   - Adjust standards based on project type
   - Factor in team size and resources

3. **Actionable Insights**
   - Every issue should have a recommendation
   - Prioritize findings by impact and effort
   - Provide concrete examples with file paths

4. **Positive Framing**
   - Start with strengths
   - Frame issues as opportunities
   - Balance criticism with recognition

## Notes

- Always save reports to `claudedocs/` for version control
- Include timestamp in filename for tracking
- Maintain consistent scoring methodology
- Update skill as new patterns emerge
