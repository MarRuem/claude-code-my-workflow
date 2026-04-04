# Exploration 003 — Kim & Wooldridge (2025): Complementarity with DDiD-RIF

**Status:** First thoughts
**Created:** 2026-04-04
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

- **Estimator:** IPW-DDiD-RIF from v4 Appendix B (WLS + multinomial logit weights ω_j(x))
- **DGP:** Kim & Wooldridge Section 4.2 (histogram densities, P(d=1|x) = 0.5 + 0.1x)
- **Designs:** Design 1 (DDID satisfied), Design 2 (DDID violated)
- **n:** {250, 500, 1000}; B = 1000 Monte Carlo reps
- **NOT implemented:** Kim & Wooldridge's two-stage sieve IPW estimator

---

## Status and Next Steps

- [x] Complete literature notes (literature_notes_kw.md)
- [x] Complete analytical writeup (comparison_notes.md)
- [x] Complete tex derivation document
- [x] Run simulation (R/sim_kim_wooldridge_dgp.R) — ran but outputs are buggy (see below)
- [ ] Fix simulation bugs (see **Known Bugs** section below)
- [ ] Draft positioning paragraph for P-01/P-02

---

## Known Bugs in `R/sim_kim_wooldridge_dgp.R` (found 2026-04-04)

### Bug 1 — IPW-DDiD-RIF and unweighted DDiD-RIF produce identical estimates

**Symptom:** `ipw_qtt` and `uw_qtt` columns in the MC results are the same for all τ, n,
and designs.

**Likely cause:** The WLS step in `ipw_ddid_rif()` may not actually apply the weights
correctly — possibly the weighted cell means collapse to unweighted means because the
weights are close to 1 everywhere (since the DGP uses a simple linear propensity score that
is easy to estimate, leaving little imbalance). Or the `nnet::multinom` sieve is not
producing meaningfully non-trivial weights. Needs diagnosis.

**Fix to try:** Print `summary(omega)` for one replicate to check whether weights are
actually non-trivial. Compare to the naive case where everyone gets weight 1.

### Bug 2 — Not all quantiles are estimated

**Symptom:** Some τ values are missing from the output (only a subset of
`taus = c(0.25, 0.50, 0.75)` appears in the results table).

**Likely cause:** `NA` propagation from failed `nnet::multinom` convergence or from
`estimate_density` returning values below the 1e-8 clip, causing downstream issues.
Check `n_valid` column in the summary table.

**Fix to try:** Add convergence check for `multinom`; add `tryCatch` around the inner
quantile loop; print which τ and which replicate first produces NA.

### Bug 3 — Figure styling does not match repo style

**Symptom:** The output figures from `sim_kim_wooldridge_dgp.R` use generic `ggplot2`
styling rather than the custom theme used in existing simulation figures
(e.g., `Figures/bias_ddid_rif_treat250.pdf`).

**Fix:** Load the custom theme from `scripts/R/R/06_utils.R` (or wherever
`theme_custom` is defined) and apply it. Match color palette, axis labels, and
`ggsave` dimensions to the existing bias/RMSE figures. Check one of the existing
figure scripts (e.g., `scripts/R/sims/sim_bias_rmse.R`) for the exact conventions.
