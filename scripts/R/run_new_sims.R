###############################################################################
# run_new_sims.R — Partial runner: DGP plots, bias/RMSE, descriptives, EITC
#
# Title:   Combining DiD and RIF: Pitfalls and Remedies
# Author:  Marian Rümmele, University of Tübingen
# Purpose: Runs 4 scripts and copies outputs to paper/figures/ and paper/tables/
#
# Usage:
#   Rscript scripts/R/run_new_sims.R              # full run
#   Rscript scripts/R/run_new_sims.R --quick      # quick test
###############################################################################

message("--- run_new_sims: DGP plots, bias/RMSE, descriptives, EITC ---")

# ---- Parse command-line arguments ----
args <- commandArgs(trailingOnly = TRUE)
QUICK_TEST <- ("--quick" %in% args)

if (QUICK_TEST) {
  message("*** QUICK TEST MODE ***")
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

# ---- Load packages ----
suppressPackageStartupMessages(library(dplyr))
suppressPackageStartupMessages(library(ggplot2))
suppressPackageStartupMessages(library(haven))

set.seed(20240101)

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

# ---- Run the 4 scripts ----
t_start <- Sys.time()

message("[1/4] DGP distribution plots...")
source(file.path(this_dir, "sims", "sim_dgp_plots.R"))

message("[2/4] Bias and RMSE MC...")
source(file.path(this_dir, "sims", "sim_bias_rmse.R"))

message("[3/4] DGP descriptives table...")
source(file.path(this_dir, "sims", "sim_descriptives.R"))

message("[4/4] EITC main results...")
source(file.path(this_dir, "application", "eitc_main_results.R"))

message(sprintf("--- Completed in %.1f minutes ---",
                as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
