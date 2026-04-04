---
name: review-derivation
description: |
  Constructive review of a mathematical/econometric derivation in a .tex file.
  Places red \textcolor{red}{...} annotations inline and writes a structured
  issue list to a companion .md file. Cross-references against literature in
  master_supporting_docs/supporting_papers/. Use when: reviewing a proof,
  asymptotic argument, or formal derivation before graduating it to the paper.
author: Claude Code Academic Workflow
version: 1.0.0
argument-hint: "[path to .tex derivation file]"
allowed-tools: ["Read", "Grep", "Glob", "Edit", "Write", "Agent", "Bash"]
---

# Review Derivation

Produce a constructive, literature-informed review of a mathematical derivation
in a .tex file. Output is dual: (1) inline red annotations in the .tex,
(2) structured issue list in the companion .md file.

**Input:** `$ARGUMENTS` — path to a .tex file containing the derivation.

---

## Principles

- **Constructive, not picky.** Every issue comes with a remedy or honest "loose end" flag.
- **Be sure about the math.** Only flag issues you are confident about. If uncertain, say so explicitly.
- **Confirm what's correct.** Positive findings build trust and save future re-review.
- **Cross-reference literature.** Don't review in a vacuum — check against published proofs.

---

## Workflow

### Phase 1: Literature Cross-Reference

1. **Identify the derivation's topic** from a quick read of the .tex abstract/introduction.
2. **Scan supporting papers** in `master_supporting_docs/supporting_papers/` for relevant results:
   - Broad scan: read first 1-3 pages of candidate papers (abstract + intro). Rate as HIGH / MEDIUM / LOW relevance.
   - Deep scan: for the top 10-15 HIGH papers, read the relevant proof sections in full.
3. **Extract key results** from the literature:
   - Exact assumptions used
   - Proof technique (IF linearization? empirical process? bootstrap?)
   - Convergence rates
   - How nuisance parameters (density estimation, generated regressors) are handled
4. **Save literature notes** to a companion file (e.g., `literature_notes_[topic].md` in the same exploration folder).

### Phase 2: Full Derivation Read

Read the entire .tex file. For each major step, check:

- **Assumptions:** Sufficient? Too strong? Missing conditions?
- **Algebra:** Correct intermediate steps? Correct final result?
- **Proof technique:** Standard or novel? If novel, is it rigorous?
- **Connections to literature:** Does the argument match or deviate from published proofs?
- **Gaps:** Any steps that skip too much? "It follows that..." without justification?

### Phase 3: Write Annotations

Place annotations directly in the .tex file using `\textcolor{red}{...}` blocks.
Use `\Edit` to insert annotations **after** the relevant passage (never replace content).

**Three annotation types:**

#### Issues (need fixing)
```latex
\textcolor{red}{\textbf{REVIEW ISSUE [N] — [SEVERITY]:} [Title].
[Description of the problem].
\textbf{Remedy:} [Suggested fix, or "Open question — needs further investigation"].
\textbf{References:} [Relevant papers].}
```

Severity levels:
- **MAJOR** — Affects correctness of the main result. Must fix before graduating.
- **MEDIUM** — Affects completeness or rigor but not the headline result. Should fix.
- **MINOR** — Stylistic, conventional, or edge-case concern. Fix if convenient.

#### Positive Confirmations
```latex
\textcolor{red}{\textbf{REVIEW NOTE [+]:} [What was checked and confirmed correct].
\textbf{Cross-ref:} [Literature confirming the result].}
```

#### Suggestions (optional improvements)
```latex
\textcolor{red}{\textbf{REVIEW SUGGESTION:} [What could be improved and why].}
```

### Phase 4: Structured Issue List

Write a structured review section into the companion .md file (the exploration's primary document).

Format:

```markdown
## Review: Literature-Informed Assessment (YYYY-MM-DD)

### Issues

| # | Severity | Location | Summary |
|---|----------|----------|---------|
| 1 | **MAJOR** | [Section/Step] | [One-line summary] |
| 2 | **MEDIUM** | [Section/Step] | [One-line summary] |

### Remedies for Issue N (if critical path)

[Detailed remedy options with trade-offs]

### Positive Findings

| Location | Finding |
|----------|---------|
| [Section] | **Correct.** [What was verified and against what reference.] |

### Literature Comparison

| Paper | Key Result | Relevance to This Derivation |
|-------|-----------|------------------------------|
| [Author (Year)] | [Result] | [How it relates] |
```

### Phase 5: Update Exploration Status

- Update the exploration's status in `explorations/VERSION_DESCR.md` (e.g., "First thoughts" -> "Thought through")
- Update the paper backlog (`paper/PAPER_PLAN.md`) with specific sub-tasks derived from the review findings

---

## Verification

After completing the review:
- [ ] All .tex annotations use `\textcolor{red}{...}` and are placed after (not replacing) the relevant passage
- [ ] Every ISSUE has a remedy or explicit "open question" flag
- [ ] Every MAJOR issue has detailed remedy options
- [ ] Positive findings confirm what's correct (not just flag problems)
- [ ] Structured issue list is in the companion .md file
- [ ] Literature notes are saved
- [ ] Exploration status is updated

---

## Example

From the Exploration 001 review (2026-04-04):

**Issue 1 (MAJOR):** Step 3b Slutsky argument for density division incorrect when gamma != 0.
FFL (2009 Supplement, Thm 3) shows ratio converges at sqrt(Nh), not sqrt(n).
Three remedies offered: R1 test-inversion (recommended), R2 FFL sqrt(Nh) route, R3 bootstrap primary.

**Positive finding:** Steps 2a-2g (IF decomposition) confirmed correct against FFL (2009),
Firpo & Pinto (2016), Cattaneo (2010).

---

## When NOT to Use This Skill

- For reviewing a **paper manuscript** (use `/review-paper` instead)
- For **proofreading** grammar/typos (use `/proofread` instead)
- For **slide content** review (use `/pedagogy-review` or `/visual-audit`)
- If the derivation is short enough that inline comments suffice (just use the Edit tool directly)
