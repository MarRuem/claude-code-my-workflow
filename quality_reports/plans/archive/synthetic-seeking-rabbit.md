# Plan: Exploration 003 — Simulation Review and Fix

**Status:** DRAFT
**Date:** 2026-04-05
**Scope:** Phase 1 of the "First thoughts → Thought through" path for Exploration 003

---

## Context

Exploration 003 compares IPW-DDiD-RIF against unweighted DDiD-RIF and QDiD-RIF (IPW) on the Kim & Wooldridge (2025) histogram DGP. The simulation ran but produced three reported bugs. After thorough code review against v4 Appendix B and the production estimators, the code is **formally correct** — the bugs are either expected behavior (Bug 1) or robustness issues (Bug 2), plus a styling mismatch (Bug 3).

**Key review finding:** The omega formula, multinomial logit specification, weighted cell means, and DiD sign convention all match the v4 Appendix B (eq. B.101/B.216) exactly. The `table_sim.tex` already shows IPW and unweighted differ in the 3rd decimal place — confirming that weights are applied but near-trivial due to the mild K&W confounding (P(D=1|X) = 0.5 + 0.1X).

---

## Plan (5 steps, 2 files modified)

### Step 1: Add weight diagnostics (verify Bug 1 is expected behavior)

**File:** `explorations/003_kim_wooldridge_comparison/R/sim_kim_wooldridge_dgp.R`

Add a `diagnose_weights()` function that:
- Generates one sample from the K&W DGP (n=1000, Design 1)
- Runs `ipw_ddid_rif()` internals step-by-step
- Prints `summary(omega)` — expect range ~[0.85, 1.15]
- Compares weighted vs unweighted cell means for tau=0.50
- Then repeats with strong confounding: `p_treat = plogis(3*x - 1.5)` (range 0.18–0.82) to confirm weights diverge when confounding is real

Run this diagnostic before the MC loop (guarded by a flag so it doesn't run in production).

**Expected outcome:** Confirm Bug 1 = expected behavior. Document in README.

### Step 2: Fix Bug 2 (missing quantiles / NA propagation)

**File:** same

Changes to `ipw_ddid_rif()`:
- Add `maxit = 300` to `multinom()` call
- After fit: check `mnl_fit$convergence` — if non-zero, return NA with a logged reason
- After omega computation: check for NA/Inf/extreme values (|omega| > 50); warn and clip

Changes to `qdid_rif_ipw()`:
- Same `maxit` + convergence check
- Guard `sum(w_s)` against zero in the weighted quantile computation

Changes to `run_mc()`:
- Replace bare `tryCatch` with one that captures both errors AND warnings
- Add an `na_log` accumulator: for each NA result, record (b, tau, reason)
- After MC loop: print summary of NA reasons (e.g., "12 reps failed: 8 multinom non-convergence, 4 empty cells")

Changes to summary:
- Add `n_valid` to the summary table (already present but verify it's reported)
- Add `n_na` and dominant NA reason columns

### Step 3: Fix Bug 3 (figure styling)

**File:** same, figure block at bottom (lines 458–521)

Replace:
- `theme_minimal(base_size = 12)` → `theme_diss()` (already sourced from 06_utils.R)
- Add `+ theme(panel.grid.minor.x = element_line(color = "grey90"), panel.grid.major.y = element_line(color = "grey90"))`
- Color palette: replace institutional colors (#012169, #525252, #15803d) with production colors:
  - `col_dark <- "#32414B"` for main estimate lines
  - `col_red <- "#CE8F89"` for oracle/highlight
  - Use distinct linetypes for IPW vs unweighted vs QDiD (solid, dashed, dotdash — matching sim_bias_rmse.R convention)
- Dimensions: `width = 8, height = 5.5` (matching the QTT comparison figure style)
- Add both EPS (cairo_ps) and PDF output
- Add text annotations for design and sample size (using `annotate("text", ...)`)
- Add QDiD-RIF (IPW) as a third estimator line in the figure

### Step 4: Re-run and verify

- Run `Rscript explorations/003_kim_wooldridge_comparison/R/sim_kim_wooldridge_dgp.R`
- Verify all outputs exist:
  - `explorations/003_kim_wooldridge_comparison/output/sim_results.rds`
  - `explorations/003_kim_wooldridge_comparison/output/summary_table.rds`
  - `explorations/003_kim_wooldridge_comparison/output/table_sim.tex`
  - `Figures/kw_dgp_qtt_d1_n500.pdf` + `.eps`
- Check `n_valid = 1000` for all (design, n, tau) cells (or document remaining NAs with reasons)
- Visual check: figure matches production style

### Step 5: Update documentation

- Update `explorations/003_kim_wooldridge_comparison/README.md`:
  - Reclassify Bug 1 as "expected behavior" with diagnostic evidence
  - Document Bug 2 fix
  - Document figure styling changes
- Update session handoff with results

---

## Files Modified

| File | Changes |
|------|---------|
| `explorations/003_kim_wooldridge_comparison/R/sim_kim_wooldridge_dgp.R` | Steps 1–3: diagnostics, robustness, styling |
| `explorations/003_kim_wooldridge_comparison/README.md` | Step 5: bug reclassification + documentation |

## Files Read-Only (reference)

| File | Purpose |
|------|---------|
| `scripts/R/R/02_estimators.R` | Production ddid_rif() for comparison |
| `scripts/R/R/06_utils.R` | theme_diss(), compute_bw(), estimate_density() |
| `scripts/R/sims/sim_bias_rmse.R` | Production figure styling conventions |

## Verification

- [ ] Script runs without errors
- [ ] Weight diagnostics print and confirm near-trivial omega for K&W DGP
- [ ] Weight diagnostics print and confirm non-trivial omega for strong confounding
- [ ] n_valid = 1000 for all cells (or documented exceptions)
- [ ] Output figures match production style (theme_diss, col_dark/col_red, 8x5.5, annotations)
- [ ] README updated with findings
