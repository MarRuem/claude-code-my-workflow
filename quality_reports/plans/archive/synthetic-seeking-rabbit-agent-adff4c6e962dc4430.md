# Implementation Plan: Review and Fix Exploration 003 Simulation Script

**Target file:** `explorations/003_kim_wooldridge_comparison/R/sim_kim_wooldridge_dgp.R`
**Date:** 2026-04-05
**Bugs addressed:** Bug 1 (IPW = unweighted), Bug 2 (missing quantiles), Bug 3 (figure styling)

---

## Summary of Findings from Code Review

### Formula Verification (v4 Appendix B)

The omega formula in the code matches the v4 Appendix B derivation at equation B.216:
omega_j(x) = [p_0(x) / p_j(x)] * [p_j / p_0]

The v4 Appendix B "Estimation" block uses a slightly different but mathematically equivalent parameterization where omega_j = [p_0(x)/p_j(x)] * [1/p_0] and omega_0 = 1/p_0. The code uses omega_0 = 1 and omega_j = [p_0(x)/p_j(x)] * [p_j/p_0]. These are equivalent because within each cell j, the weighted mean sum(omega*I)/sum(omega) is invariant to a constant scaling of omega within that cell.

### Critical nnet::multinom Subtlety

The code assumes predict(mnl_fit, type = "probs") returns an n-by-4 matrix with columns for all 4 factor levels (0, 1, 2, 3). This IS correct when the factor has 4 levels and n > 1.

### p_marg = colMeans(probs) Verification

The marginal probability estimator p_marg = colMeans(probs) computes (1/n) sum_i p_hat_j(x_i) which is the sample analog of E[p_j(X)] = p_j. This is correct.

### Table Output Confirms Bug 1 is Near-Identical, Not Exactly Identical

The existing table_sim.tex shows that IPW and unweighted estimates are CLOSE but NOT identical. For example, n=250, tau=0.25: RMSE_ipw=0.259 vs RMSE_uw=0.254. The differences are in the third decimal place, consistent with near-trivial weights.

---

## Part A: Code Review Checklist (Read-Only -- Already Completed)

### A.1 DGP vs Kim and Wooldridge Section 4.2
**Status: Correct.** X ~ U(0,1), P(D=1|X) = 0.5 + 0.1*X, 3-bin histogram, +0.3 location shift, oracle QTT = 0.3.

### A.2 Multinomial Logit Specification
**Status: Correct.** cell_f = factor(cell, levels = 0:3). trace = FALSE suppresses convergence warnings (Bug 2 related).

### A.3 Omega Computation
**Status: Correct.** Matches eq. B.216.

### A.4 Weighted Cell Means
**Status: Correct.** Cell 0 unweighted, cells 1-3 use sum(omega * I) / sum(omega).

### A.5 QDiD-RIF with IPW
**Status: Correct but fragile.** Weighted quantile via sorted order is correct. Fragile if sum(w_s) == 0.

---

## Part B: Diagnose Bug 1 (IPW = Unweighted)

### B.1 Hypothesis
The K&W DGP uses P(D=1|X) = 0.5 + 0.1*X. P(D=1|X=0) = 0.50, P(D=1|X=1) = 0.60. Weights should be close to 1.

### B.2 Implementation Steps

**Step B.2.1:** Add diagnostic function diagnose_weights() before the MC loop:
1. Generate one dataset (n=500, design=1)
2. Run multinomial logit, compute omega
3. Print summary(omega), ncol(probs), weighted vs unweighted cell means for tau=0.50
4. Print cell proportions vs predicted marginals

**Step B.2.2:** Add strong-confounding variant with p_treat = plogis(3*x - 1.5) inside diagnose_weights() to confirm code works when weights matter.

**Step B.2.3:** Document finding in README and script comments.

### B.3 Acceptance Criterion
summary(omega) shows weights close to 1 for standard DGP; strong-confounding variant produces visible IPW vs unweighted divergence; OR code bug found and fixed.

---

## Part C: Diagnose and Fix Bug 2 (Missing Quantiles)

### C.1 Root Cause Candidates
1. nnet::multinom convergence failure (trace=FALSE hides warnings)
2. Division by near-zero p_j(x) producing extreme omega
3. Empty or very small cells (n=250 with 4 cells)
4. density estimate issues
5. compute_bw failure in small (1,1) cells

### C.2 Implementation Steps

**Step C.2.1:** Add na_log tracking structure to run_mc(). Use withCallingHandlers for warnings + tryCatch for errors. Print summary after loop.

**Step C.2.2:** Add maxit=300 to multinom() calls. Add convergence check after fitting.

**Step C.2.3:** Add cell size guard (warn if any cell < 5 observations).

**Step C.2.4:** Add omega diagnostics (warn on NA, Inf, or omega > 20). Only add trimming if Bug 2 persists.

**Step C.2.5:** Apply same fixes in qdid_rif_ipw() (lines 284 and surrounding).

### C.3 Acceptance Criterion
n_valid = B (1000) for all cells, or exact cause documented with mitigation.

---

## Part D: Fix Figure Styling (Bug 3)

### D.1 Gap Analysis

| Element | Current | Production |
|---------|---------|------------|
| Theme | theme_minimal(base_size=12) | theme_diss(base_size=13) |
| Colors | primary_blue, accent_gray, positive_green | col_dark="#32414B", col_red="#CE8F89" |
| Grid | panel.grid.minor = element_blank() | minor.x + major.y = grey90 |
| Annotations | None | annotate("text", ...) |
| ggsave | width=10, height=5, bg="transparent" | width=8, height=5.5, no bg |
| Estimators plotted | 2 (IPW + unweighted) | Should be 3 (add QDiD-RIF) |

### D.2 Implementation Steps

**Step D.2.1:** Replace theme_minimal with theme_diss() + production grid settings.

**Step D.2.2:** Replace institutional palette with col_dark/col_red. Update scale_color_manual and scale_linetype_manual for 3 estimators + truth:
- IPW-DDiD-RIF: col_dark, solid
- Unweighted DDiD-RIF: col_dark, dashed
- QDiD-RIF (IPW): col_dark, dotdash
- True QTT: col_red, solid

**Step D.2.3:** Add text annotations (design + sample size).

**Step D.2.4:** Fix ggsave to width=8, height=5.5, remove bg="transparent".

**Step D.2.5:** Add QDiD-RIF to the plot_dat and ggplot.

### D.3 Acceptance Criterion
Figure uses theme_diss(), production colors, correct dimensions, all 3 estimators plotted.

---

## Part E: End-to-End Verification

### E.1 Run the script via Rscript.

### E.2 Check all output files exist and have correct dimensions.

### E.3 Verify:
- Bug 1: diagnostic output confirms near-trivial weights
- Bug 2: n_valid = 1000 for all cells
- Bug 3: figure matches production styling

### E.4 Update documentation:
- README.md: mark bugs resolved
- SESSION_LOG.md: create with progress notes
- project_session_handoff.md: update Phase 1 status

---

## Implementation Order

B.2.1-B.2.2 (diagnostics) and C.2.1-C.2.5 (tryCatch fixes) can run in parallel.
D.2.1-D.2.5 (figure) is independent of B and C.
E (verification) must come last.

Estimated time: 45-60 minutes.

---

## Files Modified

1. explorations/003_kim_wooldridge_comparison/R/sim_kim_wooldridge_dgp.R -- all code changes
2. explorations/003_kim_wooldridge_comparison/README.md -- update bug status
3. explorations/003_kim_wooldridge_comparison/SESSION_LOG.md -- create
4. memory/project_session_handoff.md -- update TODO status
