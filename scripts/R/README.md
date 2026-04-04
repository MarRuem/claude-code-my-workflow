# R Code — RIF-DiD: Pitfalls and Remedies

R implementation for all Monte Carlo simulations and the EITC application.

## Overview of All R Code

### Shared Library (`scripts/R/R/`)

Function definitions used by both production and exploration scripts.

| File | Status | Purpose |
|------|--------|---------|
| `01_dgp.R` | Production | 4 data generating processes (DGP 1: mixture lognormal, DGP 2: rank-invariant, DGP 3: location shift, DGP 4: heteroskedastic) |
| `02_estimators.R` | Production | DDiD-RIF, QDiD-RIF, pooled_rif_fast estimators |
| `03_analytical_se.R` | Exploration 001 | Analytical variance (Corollary 1, Lemma 3.1); graduates with P-11 |
| `04_bootstrap.R` | Exploration 001 | Nonparametric bootstrap for DDiD-RIF and QDiD-RIF; also used by EITC production |
| `05_specification_tests.R` | Exploration 001 | KS tests (Propositions 4-5) and joint Wald test; graduates with P-11 |
| `06_utils.R` | Production | Oracle QTT, density estimation, trimming, plotting theme |

### Production Simulations (`scripts/R/sims/`)

Scripts producing figures/tables for the current paper. Run via `00_run_all.R`.

| File | Outputs | Description |
|------|---------|-------------|
| `sim_dgp_plots.R` | `dens_combined_*.eps/pdf`, `diff_dens_*.eps/pdf`, `comp_pooled11_*.eps/pdf` | DGP 1 densities, CDF differences, pooled vs marginal distributions (MC-averaged, B=100) |
| `sim_bias_rmse.R` | `bias_*.eps/pdf`, `rmse_*.eps/pdf`, `allcoeffs_*.eps/pdf` | Bias, RMSE, and QTT comparison plots (3 estimators x 3 treatment intensities) |
| `sim_descriptives.R` | `MC_dgp_descriptives2_*.tex` | DGP descriptives LaTeX table |

### Production Application (`scripts/R/application/`)

| File | Outputs | Description |
|------|---------|-------------|
| `eitc_main_results.R` | `eitc_pooled_vs_11_dens.eps/pdf`, `eitc_ddid_vs_pooled.eps/pdf`, `eitc_qdid_vs_pooled.eps/pdf`, `eitc_density_diagnostics.eps/pdf` | EITC QTT estimates, pooled vs marginal density, density diagnostics |

### Exploration Scripts (outside `scripts/R/`)

These scripts live in their exploration folders but source the shared library from `scripts/R/R/`.

| File | Exploration | Outputs | Description |
|------|-------------|---------|-------------|
| `explorations/001_inference_derivation/R/sim_inference.R` | 001 | `fig_3_9_coverage.pdf`, `fig_3_10_width_ratio.pdf`, `sim_inference_*.tex` | Coverage probabilities, CI width ratio, coverage/rejection table |
| `explorations/001_inference_derivation/R/eitc_se_comparison.R` | 001 | `eitc_se_comparison.eps/pdf` | EITC analytical vs bootstrap SE comparison |
| `explorations/001_inference_derivation/R/eitc_diagnostics.R` | 001 | `eitc_pretrend_diagnostics.eps/pdf`, `eitc_spec_tests.tex` | EITC pre-trend diagnostics and specification tests |
| `explorations/002_dgp_comparison/R/sim_dgp_comparison.R` | 002 | `MC_dgp_comparison_*.tex` | Cross-DGP bias/RMSE/coverage comparison (DGPs 1-4) |

## How to Run

### Production (from repo root)

```bash
# Full run: all production sims + EITC (~45-60 min)
Rscript scripts/R/00_run_all.R

# Quick test (~5-10 min)
Rscript scripts/R/00_run_all.R --quick

# Simulations only, no EITC
Rscript scripts/R/00_run_all.R --sims-only

# Just DGP distribution plots
Rscript scripts/R/00_run_all.R --dgp-plots-only
```

### Exploration scripts (standalone)

Each exploration script has a self-contained preamble that sets up paths and loads the shared library when run standalone:

```bash
Rscript explorations/001_inference_derivation/R/sim_inference.R
Rscript explorations/002_dgp_comparison/R/sim_dgp_comparison.R
```

Or from an interactive R session:
```r
source("explorations/001_inference_derivation/R/sim_inference.R")
```

## Output Paths

- **Figures:** `Figures/` (repo root) — EPS + PDF
- **Tables:** `Tables/` (repo root) — LaTeX .tex
- **RDS intermediates:** `scripts/R/output/` — raw results and summaries

## Parameters

### Monte Carlo Simulations
- **Sample sizes**: N = 5,000; 10,000; 50,000 (inference); 50,000 (bias/RMSE)
- **Treatment intensity**: r = 2.5, 5.0, 7.5
- **Common trend**: c = 0.5
- **Quantiles**: tau = 0.10, 0.15, ..., 0.90
- **MC replications**: 500 (full) / 10 (quick)
- **Bootstrap draws**: 200 (full) / 50 (quick)
- **DGP plot averaging**: B = 100, N = 200,000 (full) / B = 20, N = 40,000 (quick)

### EITC Application
- **Data**: `data/APPLICATION_EITC_poverty/dataverse_files/data_working/own_analysis.dta`
- **Sample**: hgc < 16, years 1991-1998
- **Treatment**: children > 0 (OBRA93 expansion)
- **Post**: year > 1993
- **Clustering**: state-level (C = 51)

## R Package Dependencies

- `dplyr` — data manipulation
- `ggplot2` — figures
- `haven` — read Stata .dta files
- `parallel` — MC parallelization (optional, auto-detected)

## Folder Structure

```
scripts/R/
  00_run_all.R              # Master runner (production only)
  R/                        # Shared library (function definitions)
    01_dgp.R                #   DGP functions (4 specifications)
    02_estimators.R         #   DDiD-RIF, QDiD-RIF, pooled RIF
    03_analytical_se.R      #   Analytical variance (Corollary 1)
    04_bootstrap.R          #   Bootstrap inference
    05_specification_tests.R #   KS tests & Wald test
    06_utils.R              #   Helpers (density, oracle QTT, theme)
  sims/                     # Production simulation scripts
    sim_dgp_plots.R         #   DGP distribution plots (MC-averaged)
    sim_bias_rmse.R         #   Bias/RMSE MC simulation
    sim_descriptives.R      #   DGP descriptives table
  application/              # EITC application
    eitc_main_results.R     #   Main QTT estimates + figures
  output/                   # RDS intermediates

explorations/
  001_inference_derivation/R/
    sim_inference.R         #   Coverage/CI width MC (Exploration 001)
    eitc_se_comparison.R    #   EITC analytical vs bootstrap SE
    eitc_diagnostics.R      #   EITC pre-trend tests
  002_dgp_comparison/R/
    sim_dgp_comparison.R    #   Cross-DGP comparison (Exploration 002)
```
