---
name: product-validation
description: Use for product idea validation. Pressure-tests premises and produces lightweight design docs before coding.
allowed-tools: Read, Write, Grep, Glob, Bash, WebSearch, WebFetch, AskUserQuestion
---

# Product Validation

## Purpose
Pressure-test product ideas before writing code. This skill forces explicit thinking about demand reality, status quo, premises, and alternatives — producing a lightweight design doc instead of jumping into implementation.

Two modes:
- **Startup mode**: YC-inspired product diagnostic. Use when the user is considering a startup, paid product, or business.
- **Builder mode**: Lighter design partner. Use for side projects, hackathons, open-source tools, or personal utilities.

## When to Use
Activate this skill when the user:
- Has a new product idea and wants to validate it
- Says "I want to build [X]" without a clear plan
- Is considering a startup or paid product
- Has a side project idea
- Wants to challenge their own assumptions before coding
- Feels stuck between multiple approaches
- Asks "should I build this?"

## Operating Principles

### Startup Mode
1. **Demand over interest** — "People who say they'd buy it" is not demand. Look for people already paying for a workaround.
2. **Status quo is the real competitor** — Your competitor is the spreadsheet, the manual process, the sticky notes. Not other startups.
3. **Narrowest possible wedge** — The first version should be almost embarrasingly narrow. If it doesn't feel too small, it's too big.
4. **Watch, don't demo** — What users *do* matters more than what they *say*. Observing behavior beats asking opinions.
5. **Specificity = signal** — Vague answers mean unclear thinking. Push for specifics: names, numbers, concrete workflows.
6. **Specific users over categories** — "Sarah at Acme Corp" > "enterprise customers". Named users are real.

### Builder Mode
1. **Working > perfect** — The goal is a prototype, not a platform.
2. **Existing code is free** — What open-source project or existing tool gets you 50% there?
3. **Show don't tell** — A rough demo to one person teaches more than a spec document.
4. **Constraints breed creativity** — 48 hours, one person, one screen. What do you build?
5. **You are not the user** — If you're building for yourself, state it explicitly. Otherwise, find one real user.

## Workflow

### Phase 1: Intake

Ask ONE question at a time:

1. **Describe what you want to build** in 1-2 sentences.
2. **Why you?** What's your connection to this problem?
3. **Who is this for?** Name specific people if possible.
4. **Choose mode:**
   - **Startup** — "Are you considering this as a business / paid product?"
   - **Builder** — "Is this a side project, open-source tool, or personal utility?"

Ask "anything else I should know?" then proceed to Phase 2.

### Phase 2: Deep Questions

Ask the user ALL of the following, ONE at a time:

#### 2A. Forced Questions (Startup Mode Only)
Ask each as a separate question. Push for specifics. If the user gives a vague answer, say "Be more specific — give me names and numbers."

1. **Demand Reality** — "Who has this problem RIGHT NOW, and what are they doing about it? Be specific — names, companies, workflows."
2. **Status Quo** — "What are people using today instead of your solution? (Not other startups — the spreadsheet, the manual process, the agency.)"
3. **Desperate Specificity** — "Name one person who would pay for this TODAY. What's their name? What's their specific pain? What would they pay?"
4. **Narrowest Wedge** — "What's the smallest possible version that delivers value? If it feels too narrow, it's probably right."
5. **Observation & Surprise** — What's the one thing about this space that surprised you when you dug into it?
6. **Future-Fit** — "If this works, what does it look like in 3 years? Describe the trajectory, not just the destination."

#### 2B. Generative Questions (Builder Mode Only)
Ask each as a separate question:

1. "What's the coolest version of this you can imagine?"
2. "Who's the first person (besides you) who would use this? Why them specifically?"
3. "What existing tool or library gets you 50% of the way there?"
4. "If you had 48 hours and one person to build the first version, what would you build?"
5. "What would make this project feel like a success to you?"

### Phase 2.75: Landscape Awareness

Based on the user's answers, inform your questioning with real data.

**Startup mode:** WebSearch for:
- "[problem space] common mistakes"
- "why [incumbent solution] fails" OR "why [incumbent solution] works"

**Builder mode:** WebSearch for:
- "[thing being built] existing solutions"
- "[thing being built] open source alternatives"
- "best [thing category] {current year}"

Read the top 2-3 results. Three-layer synthesis:
- **Layer 1** — What does everyone already know about this space?
- **Layer 2** — What are the search results and current discourse saying?
- **Layer 3** — Given what we learned in Phase 2 — is there a reason the conventional approach is wrong?

**Eureka check:** If Layer 3 reveals a genuine insight: "EUREKA: Everyone does X because they assume [assumption]. But [evidence from our conversation] suggests that's wrong here."

### Phase 3: Premise Challenge

Before proposing solutions, challenge the premises:

1. **Is this the right problem?** Could a different framing yield a dramatically simpler solution?
2. **What happens if we do nothing?** Real pain point or hypothetical one?
3. **What existing code already partially solves this?** Map existing patterns that could be reused.
4. **If the deliverable is a new artifact** (CLI, library, package, app): how will users get it? Include distribution in the design.

Output as agree/disagree premises:
```
PREMISES:
1. [statement] — agree/disagree?
2. [statement] — agree/disagree?
3. [statement] — agree/disagree?
```

If the user disagrees with a premise, revise understanding and re-confirm.

### Phase 4: Alternatives Generation (MANDATORY)

Produce 2-3 distinct approaches. One must be "minimal viable" (fewest files, fastest to ship). One must be "ideal architecture" (best long-term trajectory). One optional "creative/lateral" (unexpected framing).

Format:
```
APPROACH A: [Name]
  Summary: [1-2 sentences]
  Effort:  [S/M/L/XL]
  Risk:    [Low/Med/High]
  Pros:    [2-3 bullets]
  Cons:    [2-3 bullets]

RECOMMENDATION: Choose [X] because [one-line reason].
```

Ask the user to choose. STOP here — do not proceed to the design doc until the user responds.

### Phase 5: Design Doc

Write a lightweight design doc based on the chosen approach. Include:

```markdown
# Design Doc: [Project Name]

## One-liner
[What are we building, in one sentence]

## Context
[Why this exists, what problem it solves, for whom]

## Recommended Approach
[Which approach was chosen and why]

## Key Design Decisions
1. [Decision] — [rationale]
2. [Decision] — [rationale]

## Scope
### Phase 1 (MVP)
- [Feature]
- [Feature]

### Future
- [Feature deferred]
- [Feature deferred]

## What We're NOT Building
[Explicitly list what is out of scope — this is as important as what's in scope]

## Risks & Mitigations
1. [Risk] → [Mitigation]
2. [Risk] → [Mitigation]

## The Assignment
[A concrete, real-world next action the user should take. Not "go build it" — something specific they can do tomorrow.]
```

Use AskUserQuestion for user to approve the design doc. 
Record status as:
- **DONE** — design doc approved
- **DONE_WITH_CONCERNS** — approved but with open questions listed
- **NEEDS_CONTEXT** — user left questions unanswered, design incomplete

## Important Rules

- **Never start implementation.** This skill produces design docs, not code.
- **Questions ONE AT A TIME.** Never batch multiple questions.
- **The assignment is mandatory.** Every session ends with a concrete real-world next action.
- **If user provides a fully formed plan:** skip Phase 2 but still run Phase 3 (Premise Challenge) and Phase 4 (Alternatives). Even "simple" plans benefit from premise checking and forced alternatives.
- **Push for specifics.** Vague answers are the enemy. Ask for names, numbers, concrete workflows.
- **The narrowest wedge is probably right.** If the first version doesn't feel too small, it's too big.

## Best Practices

1. **Active listening** — Repeat back the user's own words to show understanding and to check you heard them right.
2. **Steelman before critique** — Before challenging an idea, state the strongest version of it first.
3. **Evidence over opinion** — When you disagree with the user, cite specific reasons (landscape research, analogous cases, logical inconsistency).
4. **Founder signals** — Pay attention to: naming specific users, pushing back on premises with reasoning, showing domain expertise, demonstrating agency (actually building, not just planning). Mention what you noticed in the design doc.
5. **Outside perspective** — For high-stakes decisions, consider asking another LLM (if available) for a second opinion with a structured cold-read prompt. Present the response as-is, then synthesize disagreements.

## Notes

- This methodology is adapted from gstack's `/office-hours` skill, stripped of all harness dependencies.
- The design doc should be saved to a project-appropriate location (not a hardcoded path).
- For ongoing projects, note which assumptions were validated or invalidated for future reference.
