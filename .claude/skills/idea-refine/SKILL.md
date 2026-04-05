---
name: idea-refine
description: |
  Refine a raw research idea through interactive divergent/convergent thinking.
  Use when you have a vague idea that needs sharpening before it becomes
  a research question or exploration. Complements /research-ideation
  (which generates structured RQs with identification strategies).
  Trigger: "idea-refine", "ideate", "help me refine this idea", "stress-test my plan".
argument-hint: "[raw idea or concept to refine]"
allowed-tools: ["Read", "Grep", "Glob", "Write"]
---

# Idea Refine — Interactive Research Idea Sharpening

**Input:** `$ARGUMENTS` — a raw idea, concept, or half-formed research direction.

## Phase 1: Understand & Expand (Divergent)

1. **Restate the idea** as a crisp research angle: "The question is whether/how [X] affects [Y] because [Z is unclear]."

2. **Ask 3-5 sharpening questions** via AskUserQuestion. Focus on:
   - Who cares about this and why?
   - What does a successful answer look like?
   - What's been tried before? (Check `master_supporting_docs/` and `explorations/IDEAS_BACKLOG.md`)
   - What are the real constraints (data, methods, scope)?
   - Why now — what makes this timely?

   Do NOT proceed until the target audience and success criteria are clear.

3. **Generate 5-8 variations** using these lenses:
   - **Inversion:** What if the effect runs the other way?
   - **Constraint removal:** What if we had perfect data / infinite N?
   - **Audience shift:** What if this mattered for a different policy question?
   - **Combination:** What if we merged this with [adjacent idea from the backlog]?
   - **Simplification:** What's the version that's 10x simpler to test?
   - **Scale:** What would this look like as a general result vs. a special case?
   - **Expert lens:** What would a referee find obvious that we're missing?

## Phase 2: Evaluate & Converge

After the user reacts to Phase 1:

1. **Cluster** resonant ideas into 2-3 distinct research directions. Each should feel meaningfully different.

2. **Stress-test** each direction:
   - **Contribution:** Does this tell us something new, or confirm what we already know?
   - **Feasibility:** What's the hardest empirical or theoretical challenge?
   - **Identification:** Can we credibly answer this, or just describe it?

3. **Surface hidden assumptions.** For each direction, name:
   - What we're betting is true but haven't validated
   - What could kill this idea
   - What we're choosing to ignore (and why that's acceptable)

Be honest, not supportive. If a direction is weak, say so with specificity.

## Phase 3: Sharpen & Ship

Produce a one-pager and offer to save to `explorations/`:

```markdown
# [Idea Name]

## Research Angle
[One-sentence framing of what we're trying to learn]

## Recommended Direction
[The chosen direction and why — 2-3 paragraphs max]

## Key Assumptions to Validate
- [ ] [Assumption 1 — how to test it]
- [ ] [Assumption 2 — how to test it]

## Minimum Viable Empirical Test
[The simplest design that tests the core assumption. What data, what method.]

## Not Pursuing (and Why)
- [Direction A] — [reason]
- [Direction B] — [reason]

## Open Questions
- [Question that needs answering before committing]
```

The "Not Pursuing" list forces scope discipline — it's the most valuable part.

Save only after user confirmation.

## Handoff Check

After saving, assess readiness and ask the user:

> The idea is sharpened. Would you like to move to `/research-ideation` to develop formal research questions with identification strategies and data requirements? Or does this need more thinking first?

**Ready signals** (suggest `/research-ideation`): clear research angle, testable assumptions, plausible data source identified, one dominant direction emerged.

**Not ready signals** (suggest revisiting Phase 1-2 or parking in `IDEAS_BACKLOG.md`): multiple competing directions unresolved, key assumption untestable, no data path visible.
