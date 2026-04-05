# Plan: Inference Literature Review + Exploration 001 Review

**Status:** DRAFT
**Date:** 2026-04-04
**Context:** User wants to strengthen the asymptotic inference derivation in Exploration 001 by (1) scanning the ~120 supporting papers for relevant inference/asymptotic results, and (2) getting a constructive econometric/statistical review of the derivation.

---

## Context

Exploration 001 (`explorations/001_inference_derivation/tex/inference_derivation_detailed.tex`) contains a ~30-page standalone derivation of the asymptotic theory for DDiD-RIF. It covers:
- Theorem 3.1 (asymptotic normality via Bahadur + Donsker + generated regressor correction)
- Corollary 3.1 (plug-in variance estimator)
- Lemma 3.1 (cluster-robust inference with HC1 correction)
- Proposition 3.4 (approximation error bound)

The user wants to validate and strengthen this derivation against the existing literature before integrating it into the paper.

---

## Phase 1: Broad Literature Scan (~120 papers)

**Goal:** Identify which of the ~120 papers in `master_supporting_docs/supporting_papers/` are relevant to asymptotic inference for distributional/quantile DiD estimators.

**Method:** Launch 3 parallel agents, each scanning ~40 papers (first 1-3 pages: abstract + intro). Each agent produces a relevance rating (HIGH / MEDIUM / LOW) and a one-line summary of the inference content.

**Agent split:**
- Agent A: Papers a-c (abadie through cochrane, ~35 papers)
- Agent B: Papers c-k (computation_rules through knaus, ~40 papers)
- Agent C: Papers k-z (kottelenberg through vonMises, ~45 papers)

**Output:** Combined ranked list of papers by relevance to asymptotic inference.

---

## Phase 2: Deep Literature Scan (top ~10-15 papers)

**Goal:** Extract detailed inference results from the most relevant papers.

**Likely candidates (to be confirmed by Phase 1):**
1. Firpo (2009) — RIF asymptotic theory (original)
2. Firpo (2009) supplement — proofs
3. Firpo et al. (2018) — RIF regression inference
4. Firpo-Pinto (2016) — IF supplement
5. Kim & Wooldridge (2024/2025) — Quantile DiD inference
6. Callaway & Li — distributional DiD
7. Roth & Sant'Anna (2023) — parallel trends + functional form
8. Biewen et al. (2025) — distributional DiD
9. Vella et al. (2024) — distributional DiD
10. Melly & Pons (2023) / Melly & Wuethrich (2017) — quantile inference
11. hampel1974 / vonMises1947 — IF foundations
12. "Local approx fails" — approximation error
13. Galvao (2022) — UQPE
14. Oka et al. (2018) — quantile DiD

**Method:** 3 parallel agents, each deep-reading 4-5 papers. Extract:
- Exact assumptions used for asymptotic normality
- Proof technique (IF linearization? empirical process? bootstrap?)
- Whether generated regressor correction appears
- How density estimation is handled
- Cluster-robust inference approach
- Any approximation error results

**Output:** Structured comparison table + notes per paper.

---

## Phase 3: Constructive Review of Exploration 001

**Goal:** Econometrically rigorous review of the derivation. Constructive, not picky. Flag issues with remedies; flag loose ends honestly.

**Review checklist (mapped to tex sections):**

### A. Foundations (Sections 2-4)
- [ ] IF for quantile derivation: correct?
- [ ] RIF definition and tangent-line mechanism: correct?
- [ ] Bahadur representation: correct statement and proof sketch?
- [ ] Rescaling to full sample (eq 3.28-3.30): correct algebra?
- [ ] Donsker class argument: is VC index 2 correct for the function class?
- [ ] Donsker application to generated regressor (eq 5.3): correct linearization?

### B. Main Proof (Section 5: Theorem 3.1)
- [ ] Assumptions: sufficient? Any missing? Too strong?
- [ ] Step 1 (quantile IF): correct application of Bahadur?
- [ ] Step 2a-2c (infeasible OLS IF): standard result, likely correct
- [ ] Step 2d (generated regressor correction): is the Donsker linearization rigorous?
- [ ] Step 2e (computing A = E[W_i f_{Y|DT}(q)]): correct conditioning?
- [ ] Step 2f-2g (combining): algebra check
- [ ] Step 2h (CLT): correct application?
- [ ] Step 3 (Slutsky for density): is the argument that f_hat doesn't contribute to IF rigorous?
- [ ] Key question: does the Donsker argument fully account for the fact that hat{q} is random AND enters the indicator non-smoothly?

### C. Variance and Clustering (Sections 6-7)
- [ ] Corollary 3.1: is plug-in consistent? CMT application correct?
- [ ] Lemma 3.1: cluster aggregation correct?
- [ ] HC1 correction (n-1)/(n-4): convention vs. theory distinction clear?
- [ ] The n vs C divisor argument: correct?
- [ ] Two-way clustering: Cameron et al. (2011) formula correct?

### D. Approximation Error (Section 8: Proposition 3.4)
- [ ] Taylor expansion of quantile function: correct derivatives?
- [ ] Is the bound tight or conservative?
- [ ] Does it correctly use f_{Y|11} vs f_{Y^0|11} (counterfactual)?

### E. Cross-cutting Issues
- [ ] Is the iid assumption too restrictive? (Many DiD applications have panel data)
- [ ] Does the theory extend to covariates (IPW or regression-adjusted)?
- [ ] Is bandwidth choice for density estimation adequately addressed?
- [ ] Are the assumptions testable? (Proposition 3.4 mentions sensitivity but no formal test)

**Output:** Structured issue list with severity (ISSUE / LOOSE END / SUGGESTION) and proposed remedies.

---

## Output Format

Review findings will be written directly into `inference_derivation_detailed.tex` as **red annotations** adjacent to the relevant passages, using `\textcolor{red}{...}` commands. This keeps findings co-located with the derivation for easy reading.

## Verification

- Literature scan output: ranked list with paper-by-paper notes
- Review findings: red `\textcolor{red}{...}` annotations in `inference_derivation_detailed.tex` at each relevant location
- Structured issue list with severity: appended to `explorations/001_inference_derivation/inference_derivation.md`
- User reviews both files

---

## Files Involved (read-only)

- `explorations/001_inference_derivation/tex/inference_derivation_detailed.tex` — main derivation
- `explorations/001_inference_derivation/inference_derivation.md` — exploration notes
- `scripts/R/R/03_analytical_se.R` — R implementation of variance formula
- `scripts/R/R/04_bootstrap.R` — bootstrap implementation
- `master_supporting_docs/supporting_papers/*.pdf` — ~120 papers to scan
