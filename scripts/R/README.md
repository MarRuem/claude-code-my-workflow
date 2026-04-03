# Chapter 3: Missing Simulations and EITC Application

Self-contained R implementation for the remaining figures and tables in Chapter 3 (`PAPIER_v4_Diss/chapter3_complete.tex`).

## Output Items

| Item | Script | Description |
|------|--------|-------------|
| **Fig 3.9** | `sims/sim_inference.R` | Coverage probabilities: analytical vs. bootstrap CIs |
| **Fig 3.10** | `sims/sim_inference.R` | CI width ratio: analytical / bootstrap |
| **Table 3.2** | `sims/sim_inference.R` | Coverage & rejection rates across N and r |
| **Table 3.3** | `sims/sim_dgp_comparison.R` | Bias, RMSE, coverage across DGPs 1--4 |
| **Fig 3.13** | `application/eitc_se_comparison.R` | EITC: analytical vs. bootstrap SEs |
| **Fig 3.14** | `application/eitc_diagnostics.R` | EITC: pre-trend diagnostics |
| **Table 3.4** | `application/eitc_diagnostics.R` | EITC: KS and Wald specification tests |

## How to Run

### Full run
```r
setwd("OWN_SIM/MISSING_SIMS")
source("00_run_all.R")
```

### Quick test (small MC_reps)
```bash
Rscript 00_run_all.R --quick
```

### Run individual scripts
```r
# Source the library files first:
source("R/06_utils.R"); source("R/01_dgp.R"); source("R/02_estimators.R")
source("R/03_analytical_se.R"); source("R/04_bootstrap.R"); source("R/05_specification_tests.R")

# Set paths:
base_dir <- normalizePath("../..")
output_dir <- "output"

# Then run any script:
source("sims/sim_inference.R")
```

## Parameters

### Monte Carlo Simulations
- **Sample sizes**: N = 1,000; 5,000; 20,000; 100,000; 400,000
- **Treatment intensity**: r = 2.5, 5.0, 7.5
- **Common trend**: c = 0.5
- **Quantiles**: tau = 0.10, 0.15, ..., 0.90
- **MC replications**: 500 (full) / 10 (quick)
- **Bootstrap draws**: 200 (full) / 50 (quick)

### EITC Application
- **Data**: CPS data from `APPLICATION_EITC_poverty/dataverse_files/data_working/own_analysis.dta`
- **Sample**: hgc < 16, years 1991-1998
- **Treatment**: children > 0 (OBRA93 expansion)
- **Post**: year > 1993
- **Clustering**: state-level
- **Bootstrap draws**: 1,000 (SE comparison) / 500 (diagnostics)

## R Package Dependencies

- `dplyr` — data manipulation
- `ggplot2` — figures
- `haven` — read Stata .dta files
- `parallel` — MC parallelization (optional, auto-detected)

## Folder Structure

```
MISSING_SIMS/
  00_run_all.R              # Master script
  R/
    01_dgp.R                # DGP functions (4 specifications)
    02_estimators.R         # DDiD-RIF, QDiD-RIF, pooled RIF
    03_analytical_se.R      # Analytical variance (Corollary 1)
    04_bootstrap.R          # Bootstrap inference
    05_specification_tests.R # KS tests & Wald test
    06_utils.R              # Helpers (density, oracle QTT, theme)
  sims/
    sim_inference.R         # Fig 3.9, 3.10, Table 3.2
    sim_dgp_comparison.R    # Table 3.3
  application/
    eitc_se_comparison.R    # Fig 3.13
    eitc_diagnostics.R      # Fig 3.14, Table 3.4
  output/
    figures/                # .eps and .pdf output
    tables/                 # .tex output
```

## Existing Code Reused

- **DGP 1**: `OWN_SIM/RUNDE7/sim_data_forstata.R` (mixture distribution sampling)
- **DDiD-RIF**: `OWN_SIM/archive/R_archive/simulation_ddid_rif.R`
- **Pooled RIF**: `OWN_SIM/archive/R_archive/simulation_pooled_rif.R`
- **Analytical SE**: Chapter 3 equations (3.16)-(3.20), R code in Section 3.6.3
- **EITC**: `APPLICATION_EITC_poverty/own_dofiles/02_analysis_obra93_expansion.do`

## Verification Checklist

1. Run `00_run_all.R --quick` to verify end-to-end pipeline
2. Check DDiD-RIF estimates match existing results for DGP 1
3. Verify analytical SEs converge to bootstrap SEs for large N
4. Check oracle QTT formula matches simulated true values
5. Compare EITC point estimates to existing Table 3.1
