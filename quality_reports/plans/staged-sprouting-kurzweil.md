# Plan: Fix diff_dens Figures — Control/Treatment Curves Not Identical

**Status:** DRAFT
**Date:** 2026-04-04

## Context

The `diff_dens_ct*` figures show temporal CDF differences for control vs treatment groups under DGP1 (Roth/Sant'Anna 2023 mixture model). Under this DGP, distributional parallel trends hold by construction, so the two curves should overlap perfectly. The user reports they visibly diverge.

**Root cause (most likely):** The current code uses a **single draw** of N=50,000 (12,500 per cell), whereas the v4 paper averaged over **500 MC samples** with N=100,000 per sub-population. The sampling noise from a single draw is large enough to produce visible discrepancies.

**DGP and plotting logic verified correct:**
- `01_dgp.R:25-54` — mixture sampling correctly implements θ·G_t + (1-θ)·H_d
- `sim_dgp_plots.R:103-115` — CDF differences correctly use `ecdf_y11_cf` (counterfactual, not observed)

## Proposed Fix

### Option A: MC-averaged figures (match v4 methodology)

Modify `sim_dgp_plots.R` to:

1. **Increase N** to match v4: N=400,000 total (100,000 per cell) — or parameterize via `N_plot`
2. **MC-average over B=500 draws**: For each (c, r) config, draw B samples, compute eCDFs and differences for each, then average across draws before plotting
3. **Keep single-draw option** for quick testing (controlled by `QUICK_TEST` flag)

This matches the v4 paper's methodology described in the figure caption:
> "N=100,000 per sub-population, sampled 500 times. Pdfs and differences thereof hence refer to the average over all 500 MC samples."

### Implementation Details

**File:** `scripts/R/sims/sim_dgp_plots.R`

**Changes (lines ~19-143):**

1. Add MC parameters:
   ```r
   B_plot <- 500      # MC replications for averaging
   N_plot <- 400000   # 100K per cell
   if (QUICK_TEST) { B_plot <- 50; N_plot <- 40000 }
   ```

2. Wrap the density/eCDF computation in a loop over `b in 1:B_plot`:
   - Accumulate kernel density y-values and eCDF values
   - After loop, divide by B_plot to get averages

3. Plot the averaged curves (both density panels and CDF-difference panels)

4. Update filename convention to include N per cell (to match v4's `N100000` = per cell, not total)

**Consideration:** The N in the filename — v4 uses `N100000` meaning 100K per sub-population. Current code uses total N. We should clarify/standardize this.

## Verification

1. Run `sim_dgp_plots.R` with the fix
2. Visually confirm: diff_dens curves for control and treatment should overlap nearly perfectly
3. Compare against v4 paper Figure (caption reference: Figure 3.4)
4. Quick-test mode should complete in < 2 min

## Files to Modify

- `scripts/R/sims/sim_dgp_plots.R` — main changes (MC averaging loop)

## Decisions

1. **MC setup:** Start with lighter version (B=100, N=200K total / 50K per cell). User will assess quality, then decide if v4-exact (B=500, N=400K) is needed.
2. **Scope:** MC-average BOTH panels (density PDFs + CDF differences).
3. **Filename convention:** Keep current (total N in filename) for now; can revisit later.
