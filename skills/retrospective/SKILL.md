---
name: retrospective
description: Use for retrospectives. Identifies what worked, what didn't, and actionable improvements at project milestones.
allowed-tools: Read, Grep, Glob, Bash
---

# Retrospective

## Purpose
Run structured retrospectives at project milestones to capture learnings, identify patterns, and produce actionable improvements — before the same mistakes repeat in the next cycle.

## When to Use
Activate this skill when the user:
- Reaches a project milestone or sprint end
- Asks for "retrospective" or "retro"
- Wants to learn from a completed project
- Is dealing with recurring issues
- Asks "what can we improve?"
- Wants to capture lessons learned after an incident

## Formats

Choose based on context:

### Format A: Start / Stop / Continue (default)
Simple, fast. Best for regular sprints or solo retrospectives.

**Questions:**
- **Start doing** — What practices, tools, or processes should we adopt?
- **Stop doing** — What's wasting time, causing confusion, or adding friction?
- **Continue doing** — What's working well that we should keep and protect?

### Format B: 4 Ls (Liked / Learned / Lacked / Longed For)
More depth. Best for significant milestones or multi-person projects.

**Categories:**
- **Liked** — What was genuinely good? What should we do more of?
- **Learned** — What new understanding did we gain? About the technology, the domain, the team?
- **Lacked** — What was missing? Resources, information, processes, tools?
- **Longed For** — What did we wish we had? (can be aspirational, not just gaps)

### Format C: The Five Whys (incident/setback focused)
Root cause analysis for specific failures. Best after incidents, outages, or major setbacks.

**Process:**
1. State the problem clearly
2. Ask "why did this happen?" → get an answer
3. Ask "why?" again (about the answer)
4. Repeat 5 times or until you reach a systemic cause
5. Identify the systemic issue and propose a fix

## Process

### Phase 1: Gather Data (5 min)

Collect raw material before analysis:

```bash
# Recent activity
git log --oneline --since="2 weeks ago" | head -30
git shortlog -sn --since="2 weeks ago"

# Commits by type (features, fixes, chores)
git log --oneline --since="2 weeks ago" | rg "feat:" | wc -l
git log --oneline --since="2 weeks ago" | rg "fix:" | wc -l
```

If relevant, also check:
- PRs merged in this period
- Issues closed / bugs reported
- CI/CD pipeline status and failures
- Deployments and incidents

### Phase 2: Structured Reflection (15-20 min)

Ask the user the relevant format's questions ONE at a time:

**For Format A (Start/Stop/Continue):**
1. "What should we START doing?"
2. "What should we STOP doing?"
3. "What should we CONTINUE doing?"

**For Format B (4 Ls):**
1. "What did you LIKE about this cycle?"
2. "What did you LEARN?"
3. "What did you LACK?"
4. "What did you LONG FOR?"

**For Format C (5 Whys):**
1. State the problem and ask: "Why did this happen?"
2. Follow each answer with another "why" until reaching a systemic cause

Push for specifics. "Communication was bad" → "What specific communication failed? Between whom? What was the outcome?"

### Phase 3: Pattern Detection

After collecting answers, identify themes:

- **Recurring issues**: Same problem across multiple answers? (e.g., PR review latency in both "Lacked" and "Stop")
- **Root patterns**: What underlying cause connects multiple surface issues?
- **Quick wins**: Items that can be fixed immediately vs systemic changes
- **Celebrations**: What should be reinforced and protected

### Phase 4: Action Items

Each item must be:
- **Specific** (not "improve testing" — "add CI step for integration tests")
- **Actionable** (concrete next step, not aspiration)
- **Owned** (assigned to someone — even if that someone is the same person doing the retro)
- **Timed** (when will it be done? this sprint? next? specific date?)

Format:
```markdown
| Action | Owner | Deadline | Type |
|--------|-------|----------|------|
| [specific action] | [who] | [when] | Start/Stop/Continue |
| [specific action] | [who] | [when] | Start/Stop/Continue |
```

### Phase 5: Save

Save the retrospective output:

```markdown
# Retrospective: [Project/Period]

**Date**: [YYYY-MM-DD]
**Format**: [Start/Stop/Continue / 4 Ls / 5 Whys]
**Participants**: [who]

## What We Learned
[2-3 sentence synthesis of key insights]

## Actions

| Action | Owner | Deadline | Type |
|--------|-------|----------|------|
| [action] | [who] | [when] | [type] |

## Previous Actions Check
- [ ] [Previous action] — [Done/In Progress/Pending]
- [ ] [Previous action] — [Done/In Progress/Pending]

## Metrics
- Commits: [N]
- PRs merged: [N]
- Bugs found: [N]
- Bugs fixed: [N]
- Deployments: [N]
- Incidents: [N]

## Open Questions
[Anything unresolved]
```

## Best Practices

1. **Blameless** — Assume good intent. Focus on systems and processes, not people. "Why did the test not catch this?" not "Who forgot to write the test?"
2. **Specificity over generality** — "PR 147 sat for 3 days" not "code reviews are slow"
3. **Actions, not intentions** — Each insight produces a concrete action. If it doesn't, the insight isn't sharp enough yet.
4. **Balance negative with positive** — What went well is as important as what didn't. Protect what's working.
5. **Keep previous commitments visible** — Check if last retro's action items were completed. If not, understand why.
6. **Right-size** — A weekly sprint retro should be 15-30 min, not 2 hours. Use Format A. Save deep analysis for milestone retros.
7. **Evidence-based** — Use data (commit logs, CI history, metrics) to ground discussion. Gut feel is valid but data is stronger.
8. **End with next steps** — The retro is only valuable if something changes. Produce 2-5 action items max. Overloading = doing nothing.


