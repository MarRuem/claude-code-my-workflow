# run_dgp_comparison_only.R — Re-run DGP comparison (Table 3.3) only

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

set.seed(20240101)

r_dir <- file.path(this_dir, "R")
source(file.path(r_dir, "06_utils.R"))
source(file.path(r_dir, "01_dgp.R"))
source(file.path(r_dir, "02_estimators.R"))
source(file.path(r_dir, "03_analytical_se.R"))
source(file.path(r_dir, "04_bootstrap.R"))
source(file.path(r_dir, "05_specification_tests.R"))

source(file.path(this_dir, "sims", "sim_dgp_comparison.R"))
