# Exploration 002 — DGP Comparison

**Status:** First thoughts
**Target:** Paper Section 5 extension (P-07 in `paper/PAPER_PLAN.md`)
**Ideas backlog:** IDEA-C in `explorations/IDEAS_BACKLOG.md`
**Created:** 2026-04-04

---

## The Idea

Extend the Monte Carlo simulations from DGP 1 (baseline, DDiD holds) to all four DGPs that span the identifying assumption space:

| DGP | DDiD | QDiD | Description |
|-----|------|------|-------------|
| 1 | Holds | Violated | Mixture lognormal (Roth/Sant'Anna 2023) |
| 2 | Violated | Holds | Rank-invariant with interaction |
| 3 | Holds | Holds | Pure location shift |
| 4 | Violated | Violated | Heteroskedastic lognormal |

This validates that each estimator (DDiD-RIF, QDiD-RIF, Pooled RIF) has low bias when its identifying assumption holds and is misspecified otherwise.

## What Exists

- **DGP definitions:** `scripts/R/R/01_dgp.R` — all 4 DGPs implemented (`dgp1()` through `dgp4()`)
- **Simulation runner:** `R/sim_dgp_comparison.R` (in this folder) — cross-DGP bias/RMSE comparison
- **Shared library:** `scripts/R/R/` — sourced via relative paths

## Running

```r
# From repo root:
source("explorations/002_dgp_comparison/R/sim_dgp_comparison.R")
# Or use the shared library setup from scripts/R/00_run_all.R first
```

## Next Steps

1. Check what `sim_dgp_comparison.R` already produces
2. Generate bias/RMSE figures for all 4 DGPs
3. Create summary comparison table
4. Decide: main text or appendix?
