# Plan: Exploration 003 — DDiD-RIF vs. Kim & Wooldridge (2025)

**Status:** DRAFT
**Date:** 2026-04-04
**Linked ideas:** IDEA-B (IDEAS_BACKLOG.md); paper tasks P-01, P-02

---

## Context

Marian's paper contributes DDiD-RIF and QDiD-RIF as corrected estimators for QTTs in a DiD setting. Kim & Wooldridge (2025) pursue a closely related goal: they also target QTTs under a distributional parallel trends (DDID) assumption, and they handle covariates via propensity-score IPW reweighting. The two approaches share the same identifying assumption but differ substantially in estimation strategy, computational burden, approximation accuracy, and inferential framework.

Exploration 003 documents this comparison rigorously: it should clarify whether DDiD-RIF can be viewed as a computationally lighter first-order approximation to Kim & Wooldridge's fully nonparametric estimator, identify regimes where the approximation is precise vs. costly, and produce replication evidence using their own DGP.

This exploration feeds directly into the paper's Introduction and Related Literature (P-01, P-02), and possibly the formal appendix once Exploration 001's open issues are resolved.

---

## What I Found

### Identifying Assumptions — Almost Identical

Both approaches invoke the **distributional parallel trends** (DDID) condition:

- **Kim & Wooldridge (Assumption 1):** For all y and x:
  `F_{Y|x,1,1}(y) − F_{Y|x,1,0}(y) = F_{Y|x,0,1}(y) − F_{Y|x,0,0}(y)`

- **DDiD-RIF (paper eq. 3.4):** The same CDF-level common trend assumption is invoked; the RIF regression is a first-order approximation to the implied quantile shift.

**Distinction:** Kim & Wooldridge work directly with CDFs throughout (nonparametric, CDF-by-CDF); DDiD-RIF linearises the quantile map via the RIF transform, reducing the problem to a single OLS regression.

### Estimation Strategy — Major Divergence

| Aspect | Kim & Wooldridge | DDiD-RIF |
|--------|-----------------|---------|
| Estimator type | 2-stage: sieve propensity scores → IPW moment condition → CDF inversion | Single OLS on RIF-transformed outcome |
| Computation | Quantile-by-quantile CDF estimation + numerical left-inversion | One regression delivers all quantiles simultaneously |
| Approximation | Exact (nonparametric) | First-order RIF linearisation; error is O(Δ²) |
| Covariates | Multinomial propensity score reweighting | IPW reweighting (easily added; mentioned in v4 paper) |

### Asymptotics

- **Kim & Wooldridge:** Full Gaussian process weak convergence; semiparametrically efficient (Theorem 4). Influence function derivation for IPW moment condition (Appendix C.5–C.6).
- **DDiD-RIF:** OLS asymptotic normality under DDID; efficiency not claimed. Exploration 001 derived the influence function and variance (Corollary 1).

### Critique of Roth/Sant'Anna

Kim & Wooldridge (Section 2.3, Proposition 2) argue Roth & Sant'Anna (2023) show that distributional DID holds "essentially only if" populations partition into random-assignment subgroups — which is very strong. Kim & Wooldridge show their DDID condition is testable and weaker. Marian's paper cites Roth & Sant'Anna but currently does not engage with this critique. This needs to be addressed.

### Simulation in Kim & Wooldridge (Section 4.2)

- **DGP:** Histogram densities over three bins [0,1), [1,2), [2,3); treatment probability P(d=1|x) = 0.5 + 0.1x with x ∼ U[0,1]; n ∈ {250, 500, 1000}.
- **Two designs:** Design 1 (DDID satisfied), Design 2 (DDID violated).
- **Results:** Table 2 reports bias, RMSE, 95% coverage for QTT at several quantiles.
- **This DGP can be implemented in R** to run DDiD-RIF side-by-side.

### Existing backlog specification

IDEAS_BACKLOG.md already contains IDEA-B with five concrete research questions — this plan maps directly to those.

---

## Exploration 003 Structure

### Folder layout

```
explorations/003_kim_wooldridge_comparison/
├── README.md                        # Exploration overview and status
├── comparison_notes.md              # Main analytical writeup (tex-quality prose)
├── tex/
│   └── comparison_detailed.tex      # Standalone LaTeX document (mirrors 001 format)
├── R/
│   └── sim_kim_wooldridge_dgp.R     # Replicate their DGP; run DDiD-RIF side by side
└── literature_notes_kw.md           # Structured notes on Kim & Wooldridge paper
```

### Part 1 — Analytical Comparison (comparison_notes.md + tex/)

Structured around the five IDEA-B questions:

1. **Identifying assumption:** Verify formally that both papers invoke the same DDID assumption. Show where DDiD-RIF's assumption appears in the paper (eq. 3.4) vs. Kim & Wooldridge (Assumption 1). Confirm they are equivalent.

2. **Full QTT vs. RIF approximation:** Derive the sense in which DDiD-RIF is a first-order approximation to Kim & Wooldridge's nonparametric estimator. The quantile functional F⁻(τ) is Hadamard differentiable with derivative 1/f(q_τ); the RIF is precisely this derivative applied to 1{Y ≤ q_τ}. So E[RIF(Y; q_τ)] = q_τ and the RIF-DiD coefficient is the linearized QTT — exact if the CDF shift is small, approximation error O(Δ²) otherwise.

3. **DGP critique:** Work out Kim & Wooldridge's Proposition 2 critique of Roth/Sant'Anna in detail. Relate this to the DGPs used in Marian's paper (DGPs 1–4 in scripts/R/01_dgp.R): which of Marian's DGPs satisfy DDID? Which would be flagged by Roth/Sant'Anna as too restrictive? This creates a three-way comparison: Roth/Sant'Anna conditions → Kim/Wooldridge DDID → Marian's DGPs.

4. **First-order approximation quality:** Analytically characterize the regime where DDiD-RIF is nearly exact (small shifts, smooth densities) vs. where the approximation degrades (large shifts, mass points). This justifies why DDiD-RIF is useful as a complement, not a replacement.

5. **Positioning and covariates:** Show explicitly that DDiD-RIF accommodates IPW reweighting for covariates (already noted in v4 paper) in the same spirit as Kim & Wooldridge's propensity score stage.

### Part 2 — Simulation on Kim & Wooldridge DGP (R/sim_kim_wooldridge_dgp.R)

Replicate Kim & Wooldridge's DGP and run the **IPW-DDiD-RIF** estimator from v4 Appendix B (`A2_reweighting_appendix.tex`). Do NOT implement K&W's two-stage nonparametric estimator.

**What IPW-DDiD-RIF is (from v4 `A2_reweighting_appendix.tex`):**
- First stage: Estimate multinomial logit propensity scores p_j(x) for all four (D,T) cells
- Compute reweighting factors ω_j(x) = [p_0(x)/p_j(x)] · [p_j/p_0]
- Second stage: Run WLS version of the DDiD-RIF regression with weights ω_j(x); kernel density denominator f_{Y|11}(q_τ|11) is unaffected (treated post-period group, no reweighting needed)

**DGP implementation:**
- Histogram densities over [0,1) ∪ [1,2) ∪ [2,3) (3 bins, as in K&W Section 4.2)
- Treatment probability: P(d=1|x) = 0.5 + 0.1x, x ∼ U[0,1]
- Design 1: DDID assumption satisfied
- Design 2: DDID assumption violated
- n ∈ {250, 500, 1000}; B = 1000 Monte Carlo reps

**Estimators to run:**
- IPW-DDiD-RIF (from v4 Appendix B, using `02_estimators.R` as base, adapted for WLS + multinomial logit weights)
- Basic DDiD-RIF (no reweighting, for comparison — what happens if we ignore covariates?)
- QDiD-RIF with reweighting (for completeness)

**Why K&W's estimator is NOT implemented:** Their two-stage sieve IPW estimator is a separate, large-scale implementation project. The goal here is to assess IPW-DDiD-RIF performance on a DGP designed for a closely related estimator — a meaningful diagnostic without replicating their entire codebase.

**Outputs:**
- Bias, RMSE, coverage table for τ ∈ {0.25, 0.50, 0.75} mirroring K&W Table 2 format
- Figure: QTT estimates vs. truth across quantiles for n=500, Design 1

### Part 3 — Literature Notes (literature_notes_kw.md)

Structured notes on:
- Kim & Wooldridge (2025) main paper
- Kim & Wooldridge supplemental appendix (proofs, additional simulations)
- Roth & Sant'Anna (2023) — the paper being critiqued (already partially in 001 notes)
- Summary of how these fit into the existing 001 literature notes

---

## File Creation Steps

1. **Create `explorations/003_kim_wooldridge_comparison/README.md`** — exploration overview, status, linked ideas, cross-reference to Exploration 001
2. **Create `explorations/003_kim_wooldridge_comparison/literature_notes_kw.md`** — structured notes on Kim & Wooldridge (2025) main paper + SA, and Roth (2023) Econometrica
3. **Create `explorations/003_kim_wooldridge_comparison/comparison_notes.md`** — analytical writeup (Parts 1–3)
4. **Create `explorations/003_kim_wooldridge_comparison/tex/comparison_detailed.tex`** — full ~30-page standalone LaTeX document (mirrors `001/.../inference_derivation_detailed.tex` format)
5. **Create `explorations/003_kim_wooldridge_comparison/R/sim_kim_wooldridge_dgp.R`** — simulation script using IPW-DDiD-RIF on K&W DGP
6. **Update `explorations/VERSION_DESCR.md`** — add Exploration 003 entry
7. **Update `explorations/IDEAS_BACKLOG.md`** — mark IDEA-B as "In Progress: Exploration 003"
8. **Update `explorations/001_inference_derivation/inference_derivation.md`** — append Issue 6 (IPW first-stage correction) to open issues list
9. **Update `explorations/001_inference_derivation/tex/inference_derivation_detailed.tex`** — add Issue 6 as a red-boxed open flag in the appropriate section (after Corollary 3.1 / variance estimation), with forward reference to Exploration 003

---

## Key Files to Read Before Implementing

- `explorations/001_inference_derivation/literature_notes_inference.md` — existing notes on Roth/Sant'Anna and Callaway/Li; avoid duplication
- `explorations/001_inference_derivation/tex/inference_derivation_detailed.tex` — format to mirror for tex document; also target file for adding Issue 6
- `explorations/001_inference_derivation/inference_derivation.md` — target file for adding Issue 6 open flag
- `paper/ARCHIVE_v4/sections/A2_reweighting_appendix.tex` — IPW-DDiD-RIF estimator derivation (WLS + multinomial logit weights); basis for Part 2 simulation
- `scripts/R/01_dgp.R` — Marian's existing DGPs 1–4 for Part 1 DGP comparison
- `scripts/R/02_estimators.R` — DDiD-RIF and QDiD-RIF implementations to adapt for IPW-DDiD-RIF simulation

### Part 4 — Cross-Exploration Link: New Open Issue for Exploration 001

The IPW-DDiD-RIF estimator (v4 Appendix B) has no asymptotic theory. Exploration 001 derived asymptotics only for the **unweighted** DDiD-RIF. The reweighting introduces a first-stage propensity score estimation step whose influence on the limiting distribution is not yet accounted for.

This is structurally analogous to how Kim & Wooldridge (2025, Appendix C.5–C.6) derive influence-function corrections for their propensity-score-adjusted moment conditions (citing Newey 1994).

**Action: Add Issue 6 to Exploration 001** — both to `explorations/001_inference_derivation/inference_derivation.md` and inline into `tex/inference_derivation_detailed.tex`:

> **Issue 6 [MAJOR — IPW First-Stage Correction]**
> The asymptotic theory in Section 5 (Theorem 3.1 / Corollary 3.1) covers unweighted DDiD-RIF only. When propensity scores ω_j(x) are estimated (via multinomial logit) and used as WLS weights, an additional first-stage correction term enters the influence function — analogous to the Newey (1994) generated-regressor correction already applied in Steps 2a–2g. Kim & Wooldridge (2025, Appendix C.5–C.6) derive this correction for their IPW estimator; the same argument applies here. Until this is resolved, confidence intervals for IPW-DDiD-RIF lack formal asymptotic justification. Bootstrap inference (already implemented in `04_bootstrap.R`) remains valid as a fallback. Linked to Exploration 003.

---

## Scope / What This Exploration Does NOT Do

- Does not implement Kim & Wooldridge's full two-stage sieve IPW estimator
- Does not modify the working paper (that is P-01/P-02, downstream of this exploration)
- Does not resolve the five existing open issues from Exploration 001 (only adds Issue 6)

---

## Verification

- `comparison_notes.md` is self-consistent with equations from both papers
- `tex/comparison_detailed.tex` compiles cleanly with XeLaTeX
- `R/sim_kim_wooldridge_dgp.R` runs without errors for n=250, B=100 (quick test)
- Table matches Kim & Wooldridge's Table 2 directionally (bias/RMSE ordering)
- `explorations/VERSION_DESCR.md` and `IDEAS_BACKLOG.md` updated

Quality threshold: **60/100** (exploration standard)

---

## Decisions (confirmed by Marian)

1. **Simulation scope:** Run DDiD-RIF (and QDiD-RIF) on Kim & Wooldridge's DGP only. Do **not** implement their two-stage IPW estimator. Goal is to show DDiD-RIF performance under a DGP where DDID holds exactly.

2. **Roth/Sant'Anna paper:** The paper under critique is Roth (2023) Econometrica — "When Is Parallel Trends Sensitive to Functional Form?" (`master_supporting_docs/supporting_papers/Econometrica - 2023 - Roth - When Is Parallel Trends Sensitive to Functional Form.pdf`).

3. **Tex document scope:** Full derivation document (~30 pages), mirroring Exploration 001's `inference_derivation_detailed.tex` format.
