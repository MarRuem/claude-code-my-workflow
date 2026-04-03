# run_sims_only.R — MC simulations only (no EITC application), full parameters
# Produces: Figs 3.4-3.10, Tables 3.1-3.3

this_dir <- tryCatch(
  normalizePath(dirname(sys.frame(1)$ofile)),
  error = function(e) getwd()
)
base_dir   <- normalizePath(file.path(this_dir, "..", ".."), mustWork = FALSE)
output_dir <- file.path(this_dir, "output")
fig_dir    <- file.path(base_dir, "Figures")
tab_dir    <- file.path(base_dir, "Tables")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(fig_dir,    recursive = TRUE, showWarnings = FALSE)
dir.create(tab_dir,    recursive = TRUE, showWarnings = FALSE)

suppressPackageStartupMessages(library(dplyr))
suppressPackageStartupMessages(library(ggplot2))
suppressPackageStartupMessages(library(haven))

set.seed(20240101)

if (requireNamespace("parallel", quietly = TRUE)) {
  message(sprintf("parallel available: %d cores detected.", parallel::detectCores()))
}

r_dir <- file.path(this_dir, "R")
source(file.path(r_dir, "06_utils.R"))
source(file.path(r_dir, "01_dgp.R"))
source(file.path(r_dir, "02_estimators.R"))
source(file.path(r_dir, "03_analytical_se.R"))
source(file.path(r_dir, "04_bootstrap.R"))
source(file.path(r_dir, "05_specification_tests.R"))

t_start <- Sys.time()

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

message(sprintf("--- MC simulations completed in %.1f minutes ---",
                as.numeric(difftime(Sys.time(), t_start, units = "mins"))))
