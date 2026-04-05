# Exploration 003 — Kim & Wooldridge (2025): Complementarity with DDiD-RIF

**Status:** First thoughts
**Created:** 2026-04-04
**Last updated:** 2026-04-05 (simulation bugs resolved)
**Linked ideas:** IDEA-B in `../IDEAS_BACKLOG.md`
**Paper tasks:** P-01 (introduction), P-02 (related literature)
**Cross-reference:** Exploration 001 (inference) — see Issue 6 added there

---

## The Idea

Kim & Wooldridge (2025, JBES) estimate quantile treatment effects on the treated (QTTs) using an
inverse-probability-weighted (IPW) nonparametric CDF estimator under the same distributional
DiD (DDID) assumption as this paper. The two approaches are complementary: both identify QTTs
under common trends in CDFs, but pursue fundamentally different estimation strategies.

This exploration rigorously documents the comparison and explores whether DDiD-RIF is best
understood as a computationally lighter **first-order approximation** to Kim & Wooldridge's
nonparametric estimator.

---

## Primary Documents

| File | Purpose |
|------|---------|
| `literature_notes_kw.md` | Structured notes: Kim/Wooldridge (2025) + SA + Roth (2023 Econometrica) |
| `comparison_notes.md` | Analytical writeup: assumption comparison, approximation argument, DGP critique |
| `tex/comparison_detailed.tex` | Full ~30-page standalone derivation document (mirrors 001 format) |
| `R/sim_kim_wooldridge_dgp.R` | Simulation: IPW-DDiD-RIF on Kim & Wooldridge's DGP |

---

## Research Questions (from IDEA-B)

1. **Identifying assumption:** Is Kim & Wooldridge's DDID condition the same as DDiD-RIF's?
2. **Approximation:** In what sense is DDiD-RIF a first-order linearisation of their estimator?
   What is the approximation error in terms of treatment effect size and density shape?
3. **DGP critique:** Kim & Wooldridge critique Roth (2023, Econometrica). How does this critique
   relate to the DGPs used in this paper (DGPs 1–4)?
4. **Simulation:** How does IPW-DDiD-RIF (from v4 Appendix B) perform on their DGP?
5. **Positioning:** How should the paper explicitly compare against Kim & Wooldridge?

---

## Key Finding (Preview)

Both papers invoke the same DDID identification condition:

> *The common time effect holds on the rank of cumulative distributions.*

The estimation strategies diverge sharply:

| Aspect | Kim & Wooldridge (2025) | DDiD-RIF (this paper) |
|--------|------------------------|----------------------|
| Core operation | CDF-by-CDF IPW estimation + left-inversion | OLS on RIF-transformed outcomes |
| Quantile coverage | Quantile-by-quantile | All quantiles from one regression |
| Approximation | Exact (nonparametric) | First-order RIF linearisation; O(Δ²) error |
| Inference | √n, semiparametrically efficient (Theorem 4) | √n for γ̂; √(nh) for ratio (Issue 1 in Exp. 001) |
| Covariates | Two-stage sieve IPW | WLS with multinomial logit weights (v4 App. B) |
| Computational cost | High (numerical CDF inversion, sieve estimation) | Low (one weighted regression) |

---

## Cross-Reference: Exploration 001

The IPW-DDiD-RIF estimator used in the simulation (v4 Appendix B, WLS with multinomial logit
weights) lacks asymptotic theory. Exploration 001 derived asymptotics for the **unweighted**
DDiD-RIF only. The propensity-score first stage introduces a Newey (1994) generated-parameter
correction into the influence function that is not yet derived.

→ **Issue 6 has been added to Exploration 001** (`inference_derivation.md` and
`tex/inference_derivation_detailed.tex`) tracking this gap.

---

## Simulation Scope

- **Estimators:** IPW-DDiD-RIF, unweighted DDiD-RIF, QDiD-RIF (IPW)
- **DGP:** Kim & Wooldridge Section 4.2 (histogram densities, P(d=1|x) = 0.5 + 0.1x)
- **Designs:** Design 1 (DDID satisfied), Design 2 (DDID violated)
- **τ grid:** {0.01, 0.05, 0.10, 0.20, 0.25, 0.30, 0.40, 0.50, 0.60, 0.70, 0.75, 0.80, 0.90, 0.95} (14 quantiles)
- **n:** {250, 500, 1000}; B = 1000 Monte Carlo reps
- **NOT implemented:** Kim & Wooldridge's two-stage sieve IPW estimator

---

## Simulation Results (2026-04-05, τ grid updated)

**Note:** τ grid was expanded to 14 quantiles (0.01–0.95) after the initial run. Results below are from the 3-tau run (0.25, 0.50, 0.75); re-run needed to get full-grid results.

### Design 1 — DDID satisfied

| n | τ | Bias (IPW) | RMSE (IPW) | Bias (UW) | RMSE (UW) | Bias (QDiD) | RMSE (QDiD) |
|---|---|-----------|-----------|-----------|-----------|-------------|-------------|
| 250 | 0.25 | 0.010 | 0.259 | 0.010 | 0.254 | 0.020 | 0.252 |
| 250 | 0.50 | -0.032 | 0.292 | -0.030 | 0.287 | 0.001 | 0.315 |
| 250 | 0.75 | -0.037 | 0.272 | -0.035 | 0.264 | -0.047 | 0.308 |
| 500 | 0.25 | -0.002 | 0.171 | -0.002 | 0.169 | 0.016 | 0.178 |
| 500 | 0.50 | -0.032 | 0.200 | -0.033 | 0.198 | -0.001 | 0.212 |
| 500 | 0.75 | -0.018 | 0.188 | -0.018 | 0.185 | -0.036 | 0.210 |
| 1000 | 0.25 | 0.006 | 0.120 | 0.005 | 0.121 | 0.018 | 0.120 |
| 1000 | 0.50 | -0.022 | 0.151 | -0.023 | 0.150 | 0.007 | 0.157 |
| 1000 | 0.75 | 0.003 | 0.132 | 0.003 | 0.131 | -0.016 | 0.146 |

All three estimators have near-zero bias and RMSE decreasing at ~1/√n. IPW and unweighted DDiD-RIF
are nearly identical (expected — see Bug 1 Resolution below). n_valid = 1000 for all cells.

### Design 2 — DDID violated

Systematic negative bias for all estimators (-0.07 to -0.21), confirming violation detection.
IPW-DDiD-RIF shows slightly larger bias than unweighted DDiD-RIF (expected: IPW targets the
conditional DDID, which is violated by the covariate-dependent violation term).

---

## Status and Next Steps

- [x] Complete literature notes (literature_notes_kw.md)
- [x] Complete analytical writeup (comparison_notes.md)
- [x] Complete tex derivation document
- [x] Run simulation — all bugs resolved (2026-04-05)
- [ ] Draft positioning paragraph for P-01/P-02
- [ ] Formalize approximation error bound as Proposition (comparison_notes.md Part 2.3)
- [ ] Verify DGP table (Part 3.4) against `01_dgp.R` numerically
- [ ] Run constructive review of `tex/comparison_detailed.tex`

---

## Bug Resolution Log (2026-04-05)

### Bug 1 — IPW ≈ unweighted: **Expected behavior (not a code bug)**

**Root cause:** The K&W DGP uses P(D=1|X) = 0.5 + 0.1X (range [0.50, 0.60]), which produces
near-trivial covariate imbalance. The omega weights have SD = 0.14 and the weighted vs
unweighted cell means differ by < 0.006.

**Diagnostic evidence** (`diagnose_weights()` output):
- **Mild confounding (K&W):** SD(omega) = 0.14, max weighted-unweighted diff = 0.006
- **Strong confounding** (logistic(3X-1.5), range [0.18, 0.82]): SD(omega) = 0.78 (5.6x larger),
  weighted-unweighted diff up to 0.022

**Code verified correct:** The omega formula matches v4 Appendix B eq. B.101/B.216 exactly.
The shared `estimate_omega()` function computes
ω_j(x) = [p̂_0(x)/p̂_j(x)] · [p̂_j/p̂_0] with ω_0 = 1.

### Bug 2 — Missing quantiles: **Fixed (robustness hardening)**

**Changes made:**
- Extracted shared `estimate_omega()` function with `maxit = 300` (up from default 100)
- Added convergence check (`mnl_fit$convergence == 0`); returns NA gracefully on failure
- Added omega clipping: NA/Inf → 1, extreme values capped at [1/50, 50]
- Added cell size tracking (warns on tiny cells)
- Added NA reason logging in `run_mc()` with summary printout

**Result:** n_valid = 1000 for all (design, n, τ) cells after fixes. Zero failures in the
current run.

### Bug 3 — Figure styling: **Fixed**

**Changes made:**
- Replaced `theme_minimal(base_size = 12)` with production `theme_diss()` from `06_utils.R`
- Replaced institutional colors with production palette (`col_dark = "#32414B"`, `col_red = "#CE8F89"`)
- Added QDiD-RIF (IPW) as third estimator line (solid/dashed/dotdash linetype convention)
- Changed dimensions from 10×5 to 8×5.5 (matching `sim_bias_rmse.R` comparison figures)
- Added text annotations for design/sample size
- Removed `bg = "transparent"` to match production convention
