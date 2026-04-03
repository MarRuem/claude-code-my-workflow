###############################################################################
# 00_run_all.R — Master Script: RIF-DiD Simulations and EITC Application
#
# Title:   Combining DiD and RIF: Pitfalls and Remedies
# Author:  Marian Rümmele, University of Tübingen
# Purpose: Produces all simulation figures/tables and EITC application outputs
# Inputs:  data/APPLICATION_EITC_poverty/dataverse_files/data_working/own_analysis.dta
# Outputs: scripts/R/output/figures/*.{eps,pdf}
#          scripts/R/output/tables/*.tex
#
# Usage:
#   Rscript scripts/R/00_run_all.R              # full run (~45-60 min)
#   Rscript scripts/R/00_run_all.R --quick      # quick test (~5-10 min)
###############################################################################

message("--- RIF-DiD: Monte Carlo Simulations + EITC Application ---")

# ---- Parse command-line arguments ----
args <- commandArgs(trailingOnly = TRUE)
QUICK_TEST <- ("--quick" %in% args)

if (QUICK_TEST) {
  message("*** QUICK TEST MODE: reduced MC_reps and B_boot ***")
}

# ---- Set up paths ----
# this_dir = scripts/R/; base_dir = repository root (two levels up)
this_dir <- if (interactive()) {
  getwd()
} else {
  tryCatch(
    normalizePath(dirname(sys.frame(1)$ofile)),
    error = function(e) getwd()
  )
}

base_dir   <- normalizePath(file.path(this_dir, "..", ".."), mustWork = FALSE)
output_dir <- file.path(this_dir, "output")          # .rds intermediate files
fig_dir    <- file.path(base_dir, "Figures")  # figures written directly to repo Figures/
tab_dir    <- file.path(base_dir, "Tables")   # tables written directly to repo Tables/

dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(fig_dir,    recursive = TRUE, showWarnings = FALSE)
dir.create(tab_dir,    recursive = TRUE, showWarnings = FALSE)

# ---- Load required packages ----
suppressPackageStartupMessages(library(dplyr))
suppressPackageStartupMessages(library(ggplot2))
suppressPackageStartupMessages(library(haven))

# ---- Reproducibility ----
set.seed(20240101)

# Optional: parallel
if (requireNamespace("parallel", quietly = TRUE)) {
  message(sprintf("parallel available: %d cores detected.", parallel::detectCores()))
}

# ---- Source R library files ----
r_dir <- file.path(this_dir, "R")
source(file.path(r_dir, "06_utils.R"))
source(file.path(r_dir, "01_dgp.R"))
source(file.path(r_dir, "02_estimators.R"))
source(file.path(r_dir, "03_analytical_se.R"))
source(file.path(r_dir, "04_bootstrap.R"))
source(file.path(r_dir, "05_specification_tests.R"))

# ---- Run simulations ----
t_start <- Sys.time()

message("--- Part 1: Monte Carlo Simulations ---")

message("DGP distribution plots...")
source(file.path(this_dir, "sims", "sim_dgp_plots.R"))

message("Bias and RMSE MC...")
source(file.path(this_dir, "sims", "sim_bias_rmse.R"))

message("DGP descriptives table...")
source(file.path(this_dir, "sims", "sim_descriptives.R"))

message("Inference assessment...")
source(file.path(this_dir, "sims", "sim_inference.R"))

message("DGP comparison...")
source(file.path(this_dir, "sims", "sim_dgp_comparison.R"))

message("--- Part 2: EITC Application ---")

message("EITC main results...")
source(file.path(this_dir, "application", "eitc_main_results.R"))

message("EITC SE comparison...")
source(file.path(this_dir, "application", "eitc_se_comparison.R"))

message("EITC diagnostics...")
source(file.path(this_dir, "application", "eitc_diagnostics.R"))

# ---- Summary ----
t_end <- Sys.time()
elapsed <- difftime(t_end, t_start, units = "mins")

message(sprintf("--- All tasks completed in %.1f minutes ---", as.numeric(elapsed)))
