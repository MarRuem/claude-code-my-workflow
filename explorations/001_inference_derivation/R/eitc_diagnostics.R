###############################################################################
# eitc_diagnostics.R — EITC Pre-trend Diagnostics
# Status: Exploration 001 (inference) — graduates to paper with P-09/P-11
# Location: explorations/001_inference_derivation/R/
#
# Produces: EITC pre-trend diagnostic plot (v4: Fig 3.14)
#           EITC specification tests table (v4: Table 3.4)
#
# Uses pre-treatment sub-periods:
#   T* = 0: years 1991-1992 (pre1)
#   T* = 1: year 1993 (pre2, just before OBRA93 effects)
###############################################################################

cat("=== eitc_diagnostics.R: EITC pre-trend diagnostics ===\n")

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
  stop("EITC data not found at: ", data_path)
}

eitc_raw <- read_dta(data_path)

# ---- Sample restrictions (same as SE comparison) ----
eitc <- eitc_raw[eitc_raw$hgc < 16 & eitc_raw$year >= 1991 & eitc_raw$year <= 1998, ]

# Treatment indicator
eitc$treat1 <- as.integer(eitc$children > 0)

# ---- Pre-treatment subsample ----
# Pre-treatment: 1991-1993 (before OBRA93 took effect in 1994)
# Sub-period 0*: 1991-1992
# Sub-period 1*: 1993
eitc_pre <- eitc[eitc$year >= 1991 & eitc$year <= 1993, ]
eitc_pre$time <- as.integer(eitc_pre$year == 1993)  # 1* = 1993

eitc_pre_did <- data.frame(
  y_obs  = eitc_pre$fatti_fpl,
  treat  = eitc_pre$treat1,
  time   = eitc_pre$time,
  state  = eitc_pre$state,
  weight = eitc_pre$wtsupp
)
eitc_pre_did <- eitc_pre_did[complete.cases(eitc_pre_did), ]

cat(sprintf("  Pre-treatment sample: %d observations.\n", nrow(eitc_pre_did)))
cat(sprintf("  Cells: (0,0*)=%d, (0,1*)=%d, (1,0*)=%d, (1,1*)=%d\n",
    sum(eitc_pre_did$treat == 0 & eitc_pre_did$time == 0),
    sum(eitc_pre_did$treat == 0 & eitc_pre_did$time == 1),
    sum(eitc_pre_did$treat == 1 & eitc_pre_did$time == 0),
    sum(eitc_pre_did$treat == 1 & eitc_pre_did$time == 1)))

# ---- Placebo DDiD-RIF estimates ----
taus <- seq(0.10, 0.90, by = 0.05)

cat("  Computing placebo DDiD-RIF estimates...\n")
placebo_ddid <- ddid_rif_with_se(eitc_pre_did, taus, cluster_var = "state")

cat("  Computing placebo QDiD-RIF estimates...\n")
placebo_qdid <- qdid_rif(eitc_pre_did, taus)

# Bootstrap SEs for pre-trend estimates
B_pre <- 500
if (exists("QUICK_TEST") && QUICK_TEST) B_pre <- 50

cat(sprintf("  Computing bootstrap SEs for pre-trends (B=%d)...\n", B_pre))
placebo_boot_ddid <- bootstrap_ddid_rif(eitc_pre_did, taus, B = B_pre,
                                          cluster_var = "state")
placebo_boot_qdid <- bootstrap_qdid_rif(eitc_pre_did, taus, B = B_pre,
                                          cluster_var = "state")

# ---- KS Tests ----
cat("  Running KS tests...\n")
B_ks <- 999
if (exists("QUICK_TEST") && QUICK_TEST) B_ks <- 99

ks_ddid <- ks_test_ddid(eitc_pre_did, B_boot = B_ks)
ks_qdid <- ks_test_qdid(eitc_pre_did, tau_range = c(0.10, 0.90), B_boot = B_ks)

cat(sprintf("  KS test (DDiD): stat = %.4f, p = %.4f\n",
    ks_ddid$ks_stat, ks_ddid$p_value))
cat(sprintf("  KS test (QDiD): stat = %.4f, p = %.4f\n",
    ks_qdid$ks_stat, ks_qdid$p_value))

# ---- Wald Test ----
cat("  Running joint Wald test...\n")
placebo_res <- placebo_ddid_rif(eitc_pre_did, taus)
wald_res <- wald_test_joint(placebo_res$gamma_placebo, placebo_res$Omega_hat)
cat(sprintf("  Wald test: W = %.4f, df = %d, p = %.4f\n",
    wald_res$W_stat, wald_res$df, wald_res$p_value))

# Save
diagnostics_results <- list(
  placebo_ddid      = placebo_ddid,
  placebo_qdid      = placebo_qdid,
  placebo_boot_ddid = placebo_boot_ddid,
  placebo_boot_qdid = placebo_boot_qdid,
  ks_ddid           = ks_ddid,
  ks_qdid           = ks_qdid,
  wald_res          = wald_res
)
saveRDS(diagnostics_results, file.path(output_dir, "eitc_diagnostics_results.rds"))

# ---- Pre-trend diagnostic plot (v4: Fig 3.14) ----
cat("  Generating EITC pre-trend diagnostic plot...\n")

# Combine DDiD and QDiD pre-trend estimates
pretrend_plot <- data.frame(
  tau = rep(taus, 2),
  estimate = c(placebo_ddid$qtt_hat, placebo_qdid$qtt_hat),
  se = c(placebo_ddid$se_ana, placebo_boot_qdid$se_boot),
  method = rep(c("DDiD-RIF", "QDiD-RIF"), each = length(taus))
)
pretrend_plot$ci_lo <- pretrend_plot$estimate - 1.96 * pretrend_plot$se
pretrend_plot$ci_hi <- pretrend_plot$estimate + 1.96 * pretrend_plot$se

p_pretrend <- ggplot(pretrend_plot,
                      aes(x = tau, y = estimate, color = method, fill = method)) +
  geom_ribbon(aes(ymin = ci_lo, ymax = ci_hi), alpha = 0.15, color = NA) +
  geom_line(linewidth = 0.8) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "grey40") +
  scale_color_manual(values = c("DDiD-RIF" = "#2166AC", "QDiD-RIF" = "#B2182B")) +
  scale_fill_manual(values = c("DDiD-RIF" = "#2166AC", "QDiD-RIF" = "#B2182B")) +
  labs(x = expression(tau),
       y = "Placebo QTT Estimate",
       color = "Method", fill = "Method",
       title = "Pre-trend Diagnostic: Placebo QTT Estimates",
       subtitle = "Pre-treatment periods: 1991-1992 vs. 1993, 95% CIs") +
  theme_diss()

ggsave(file.path(fig_dir, "fig_3_14_eitc_pretrend.eps"),
       p_pretrend, width = 8, height = 5, device = cairo_ps)
ggsave(file.path(fig_dir, "fig_3_14_eitc_pretrend.pdf"),
       p_pretrend, width = 8, height = 5)

# ---- KS and Wald specification tests table (v4: Table 3.4) ----
cat("  Generating EITC specification tests table...\n")

tex_lines <- c(
  "\\begin{table}[H]",
  "\\centering",
  "\\caption{Specification tests for EITC application}",
  "\\label{tab:eitc_specification}",
  "\\begin{tabular}{lcc}",
  "\\toprule",
  "Test & Statistic & $p$-value \\\\",
  "\\midrule",
  sprintf("KS test (DDiD parallel trends) & %.4f & %.4f \\\\",
    ks_ddid$ks_stat, ks_ddid$p_value),
  sprintf("KS test (QDiD parallel trends) & %.4f & %.4f \\\\",
    ks_qdid$ks_stat, ks_qdid$p_value),
  sprintf("Joint Wald test ($\\chi^2(%d)$) & %.4f & %.4f \\\\",
    wald_res$df, wald_res$W_stat, wald_res$p_value),
  "\\bottomrule",
  "\\end{tabular}",
  sprintf("\\\\[0.3em] \\scriptsize Notes: Pre-treatment periods: 1991--1992 ($T^* = 0$) vs.\\ 1993 ($T^* = 1$). KS tests use %d bootstrap replications. Wald test uses placebo DDiD-RIF estimates at $\\tau \\in \\{%s\\}$.",
    B_ks, paste(sprintf("%.2f", taus), collapse = ", ")),
  "\\end{table}"
)

writeLines(tex_lines, file.path(tab_dir, "table_3_4_eitc_tests.tex"))

cat("eitc_diagnostics.R completed.\n")
