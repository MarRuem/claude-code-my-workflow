---
name: r-script-migration
description: |
  Migrate R scripts from a master-runner-sourced pattern to standalone locations
  (e.g., moving exploration scripts out of scripts/R/ into explorations/).
  Use when: moving R scripts that depend on parent-set variables (base_dir,
  output_dir, fig_dir, tab_dir) to new locations where they must run independently.
author: Claude Code Academic Workflow
version: 1.0.0
---

# R Script Migration — Master Runner to Standalone

## Problem

R scripts sourced by a master runner (e.g., `00_run_all.R`) rely on variables
set in the parent environment: `base_dir`, `output_dir`, `fig_dir`, `tab_dir`,
loaded packages, and sourced library files. When moved to a new location
(e.g., an exploration folder), they fail because these variables don't exist.

## Context / Trigger Conditions

- Moving R simulation or application scripts from `scripts/R/sims/` or
  `scripts/R/application/` to `explorations/00N_name/R/`
- Graduating exploration scripts to production (reverse direction)
- Any R script that uses `base_dir`, `output_dir`, `fig_dir`, `tab_dir`
  without defining them locally

## Solution

Add a **guard preamble** that sets up the environment only when not already
provided by a parent runner. This makes the script work both standalone AND
when sourced from a master runner.

### Template Preamble

```r
# ---- Standalone setup (when not sourced from 00_run_all.R) ----
if (!exists("base_dir")) {
  this_dir <- tryCatch(
    normalizePath(dirname(sys.frame(1)$ofile)),
    error = function(e) getwd()
  )
  # Adjust "../../../" depth based on new location relative to repo root
  base_dir   <- normalizePath(file.path(this_dir, "..", "..", ".."), mustWork = FALSE)
  output_dir <- file.path(base_dir, "scripts", "R", "output")
  fig_dir    <- file.path(base_dir, "Figures")
  tab_dir    <- file.path(base_dir, "Tables")
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(fig_dir,    recursive = TRUE, showWarnings = FALSE)
  dir.create(tab_dir,    recursive = TRUE, showWarnings = FALSE)

  suppressPackageStartupMessages(library(dplyr))
  suppressPackageStartupMessages(library(ggplot2))
  # Add library(haven) if script reads .dta files
  set.seed(20240101)

  r_dir <- file.path(base_dir, "scripts", "R", "R")
  source(file.path(r_dir, "06_utils.R"))
  source(file.path(r_dir, "01_dgp.R"))
  source(file.path(r_dir, "02_estimators.R"))
  source(file.path(r_dir, "03_analytical_se.R"))
  source(file.path(r_dir, "04_bootstrap.R"))
  source(file.path(r_dir, "05_specification_tests.R"))
}
```

### Key Design Decisions

1. **Guard on `base_dir`** — the first variable set by any runner. If it exists,
   assume full environment is ready.

2. **Depth calculation** — count directory levels from new location to repo root:
   - `explorations/001_name/R/` → `"../../.."` (3 levels)
   - `scripts/R/sims/` → `"../.."` (2 levels, via `this_dir` which is `scripts/R/`)

3. **Output paths point to shared locations** — even standalone scripts write to
   `Figures/`, `Tables/`, and `scripts/R/output/` so outputs are consistent
   regardless of where the script lives.

4. **Library sourcing uses absolute paths** — always resolve from `base_dir`,
   never relative to the script's own location.

## Verification

```bash
# Test standalone execution
Rscript explorations/001_inference_derivation/R/sim_inference.R

# Verify it also works when sourced from master runner
Rscript scripts/R/00_run_all.R --quick
```

Both should complete without "object 'base_dir' not found" errors.

## When Scripts Move Back (Graduation)

When an exploration script graduates to production:
1. Move file back to `scripts/R/sims/` or `scripts/R/application/`
2. The guard preamble can stay (harmless) or be removed
3. Add the `source()` call back to `00_run_all.R`
4. Update depth in guard if keeping it: `"../.."` instead of `"../../.."`
