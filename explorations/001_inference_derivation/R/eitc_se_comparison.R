###############################################################################
# eitc_se_comparison.R — EITC: Analytical vs. Bootstrap SEs
# Status: Exploration 001 (inference) — graduates to paper with P-09/P-11
# Location: explorations/001_inference_derivation/R/
#
# Produces: EITC analytical vs bootstrap SE comparison (v4: Fig 3.13)
#
# Loads CPS EITC data, applies sample restrictions following
# 02_analysis_obra93_expansion.do, and compares analytical and bootstrap
# standard errors for the DDiD-RIF estimator.
###############################################################################

cat("=== eitc_se_comparison.R: EITC SE comparison ===\n")

# ---- Standalone setup (when not sourced from 00_run_all.R) ----
if (!exists("base_dir")) {
  this_dir <- tryCatch(
    normalizePath(dirname(sys.frame(1)$ofile)),
    error = function(e) getwd()
  )
  base_dir   <- normalizePath(file.path(this_dir, "..", "..", ".."), mustWork = FALSE)
  output_dir <- file.path(base_dir, "scripts", "R", "output")
  fig_dir    <- file.path(base_dir, "Figures")
  tab_dir    <- file.path(base_dir, "Tables")
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(fig_dir,    recursive = TRUE, showWarnings = FALSE)
  dir.create(tab_dir,    recursive = TRUE, showWarnings = FALSE)

  suppressPackageStartupMessages(library(dplyr))
  suppressPackageStartupMessages(library(ggplot2))
  suppressPackageStartupMessages(library(haven))
  set.seed(20240101)

  r_dir <- file.path(base_dir, "scripts", "R", "R")
  source(file.path(r_dir, "06_utils.R"))
  source(file.path(r_dir, "01_dgp.R"))
  source(file.path(r_dir, "02_estimators.R"))
  source(file.path(r_dir, "03_analytical_se.R"))
  source(file.path(r_dir, "04_bootstrap.R"))
  source(file.path(r_dir, "05_specification_tests.R"))
}

# NOTE: Reads own_analysis.dta — committed pre-built input from Stata script
# data/APPLICATION_EITC_poverty/own_dofiles/01_dataprep.do.
# No Stata required to run this script.

# ---- Load data ----
data_path <- file.path(base_dir,
  "data", "APPLICATION_EITC_poverty", "dataverse_files", "data_working", "own_analysis.dta")

if (!file.exists(data_path)) {
  stop("EITC data not found at: ", data_path,
       "\nPlease ensure the data file exists.")
}

eitc_raw <- read_dta(data_path)
cat(sprintf("  Loaded %d observations from EITC data.\n", nrow(eitc_raw)))

# ---- Sample restrictions ----
# Following 02_analysis_obra93_expansion.do:
# keep if medEdu & shrtYrFed
# medEdu: hgc < 16
# shrtYrFed: year >= 1991 & year <= 1998

eitc <- eitc_raw[eitc_raw$hgc < 16 & eitc_raw$year >= 1991 & eitc_raw$year <= 1998, ]
cat(sprintf("  After sample restrictions: %d observations.\n", nrow(eitc)))

# ---- Define DiD variables ----
# post: OBRA93 passed in 1993, effects from 1994
# Following the Stata code: post indicator for year > 1993
eitc$post <- as.integer(eitc$year > 1993)

# treat: children > 0 (treat1plus in Stata code)
eitc$treat1 <- as.integer(eitc$children > 0)

# Outcome variable: fatti_fpl (family total income as % of FPL)
# Rename for our framework
eitc_did <- data.frame(
  y_obs = eitc$fatti_fpl,
  treat = eitc$treat1,
  time  = eitc$post,
  state = eitc$state,
  weight = eitc$wtsupp
)

# Remove NAs
eitc_did <- eitc_did[complete.cases(eitc_did), ]
cat(sprintf("  Complete cases: %d observations.\n", nrow(eitc_did)))
cat(sprintf("  Cells: (0,0)=%d, (0,1)=%d, (1,0)=%d, (1,1)=%d\n",
    sum(eitc_did$treat == 0 & eitc_did$time == 0),
    sum(eitc_did$treat == 0 & eitc_did$time == 1),
    sum(eitc_did$treat == 1 & eitc_did$time == 0),
    sum(eitc_did$treat == 1 & eitc_did$time == 1)))

# ---- Run DDiD-RIF with analytical SEs ----
taus <- seq(0.05, 0.95, by = 0.01)

cat("  Computing DDiD-RIF with analytical SEs...\n")
res_ana <- ddid_rif_with_se(eitc_did, taus, cluster_var = "state")

# ---- Bootstrap SEs (clustered by state) ----
B_eitc <- 1000
if (exists("QUICK_TEST") && QUICK_TEST) B_eitc <- 50

cat(sprintf("  Computing bootstrap SEs (B=%d, clustered by state)...\n", B_eitc))
res_boot <- bootstrap_ddid_rif(eitc_did, taus, B = B_eitc,
                                 cluster_var = "state")

# ---- Combine results ----
eitc_results <- merge(
  res_ana[, c("tau", "qtt_hat", "se_ana")],
  res_boot[, c("tau", "se_boot")],
  by = "tau"
)

# Save results
saveRDS(eitc_results, file.path(output_dir, "eitc_se_comparison_results.rds"))
saveRDS(eitc_did,     file.path(output_dir, "eitc_se_comparison_did.rds"))

# ---- Analytical vs. Bootstrap SEs (v4: Fig 3.13) ----
cat("  Generating EITC analytical vs bootstrap SE plot...\n")

plot_data <- data.frame(
  tau = rep(eitc_results$tau, 2),
  se = c(eitc_results$se_ana, eitc_results$se_boot),
  method = rep(c("Analytical", "Bootstrap"), each = nrow(eitc_results))
)

p_se <- ggplot(plot_data, aes(x = tau, y = se, color = method, linetype = method)) +
  geom_line(linewidth = 0.8) +
  scale_color_manual(values = c("Analytical" = "#2166AC", "Bootstrap" = "#B2182B")) +
  labs(x = expression(tau),
       y = "Standard Error",
       color = "Method", linetype = "Method",
       title = "DDiD-RIF Standard Errors: Analytical vs. Bootstrap",
       subtitle = "EITC OBRA93 Application, Clustered by State") +
  theme_diss()

ggsave(file.path(fig_dir, "fig_3_13_eitc_se.eps"),
       p_se, width = 8, height = 5, device = cairo_ps)
ggsave(file.path(fig_dir, "fig_3_13_eitc_se.pdf"),
       p_se, width = 8, height = 5)

# Also plot QTT estimates with both CI types
p_qtt <- ggplot(eitc_results, aes(x = tau)) +
  geom_ribbon(aes(ymin = qtt_hat - 1.96 * se_ana,
                   ymax = qtt_hat + 1.96 * se_ana),
              fill = "#2166AC", alpha = 0.2) +
  geom_ribbon(aes(ymin = qtt_hat - 1.96 * se_boot,
                   ymax = qtt_hat + 1.96 * se_boot),
              fill = "#B2182B", alpha = 0.15) +
  geom_line(aes(y = qtt_hat), linewidth = 0.8) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey40") +
  labs(x = expression(tau),
       y = "QTT Estimate (% FPL)",
       title = "DDiD-RIF QTT Estimates with 95% CIs",
       subtitle = "Blue: Analytical CIs, Red: Bootstrap CIs") +
  theme_diss()

ggsave(file.path(fig_dir, "fig_eitc_qtt_with_cis.pdf"),
       p_qtt, width = 8, height = 5)

cat("eitc_se_comparison.R completed.\n")
