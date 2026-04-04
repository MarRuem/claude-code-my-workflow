###############################################################################
# sim_dgp_comparison.R — MC Simulation across DGP Specifications
# Status: Exploration 002 (DGP comparison) — graduates to paper with P-07
# Location: explorations/002_dgp_comparison/R/
#
# Produces: Cross-DGP comparison table (Bias, RMSE, coverage; v4: Table 3.3)
#
# Performance optimizations vs original:
#   - Cell-mean DiD instead of lm()
#   - Bandwidth computed once per replication, reused across taus
#   - Multi-tau analytical SE (shared W, Sigma_W_inv, cell bandwidths)
#   - Single parallel cluster lifecycle
###############################################################################

cat("=== sim_dgp_comparison.R: Cross-DGP comparison ===\n")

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
  set.seed(20240101)

  r_dir <- file.path(base_dir, "scripts", "R", "R")
  source(file.path(r_dir, "06_utils.R"))
  source(file.path(r_dir, "01_dgp.R"))
  source(file.path(r_dir, "02_estimators.R"))
  source(file.path(r_dir, "03_analytical_se.R"))
  source(file.path(r_dir, "04_bootstrap.R"))
  source(file.path(r_dir, "05_specification_tests.R"))
}

# ---- Parameters ----
N_dgp    <- 50000
cc_dgp   <- 0.5
r_dgp    <- 5.0
MC_reps  <- 500
taus_tab <- c(0.10, 0.25, 0.50, 0.75, 0.90)
B_boot   <- 200

# For quick testing:
if (exists("QUICK_TEST") && QUICK_TEST) {
  N_dgp   <- 5000
  MC_reps <- 10
  B_boot  <- 50
}

dgp_list <- list(
  "DGP 1" = dgp1,
  "DGP 2" = dgp2,
  "DGP 3" = dgp3,
  "DGP 4" = dgp4
)

# ---- Single MC replication (optimized: cell means, cached bw, multi-tau SE) ----
one_rep_dgp <- function(m, dgp_fn, dgp_name, N, cc, r_val, taus) {
  set.seed(m)
  n_tau <- length(taus)

  dat <- dgp_fn(N = N, cc = cc, r = r_val)
  y  <- dat$y_obs
  D  <- dat$treat
  Tt <- dat$time

  # Oracle QTT from counterfactuals
  qtt_oracle_sim <- compute_oracle_qtt(dat, taus)

  # Pre-compute cell indices
  idx_11 <- which(D == 1 & Tt == 1)
  idx_10 <- which(D == 1 & Tt == 0)
  idx_01 <- which(D == 0 & Tt == 1)
  idx_00 <- which(D == 0 & Tt == 0)

  d11 <- y[idx_11]
  bw_11 <- compute_bw(d11)

  # DDiD-RIF estimates (cell-mean approach)
  qtt_ddid  <- numeric(n_tau)
  q_hat_vec <- numeric(n_tau)
  f_hat_vec <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    q_hat <- as.numeric(quantile(d11, probs = taus[j]))
    f_hat <- estimate_density(d11, q_hat, bw = bw_11)
    if (f_hat < 1e-8) f_hat <- 1e-8

    gamma_hat <- (mean(y[idx_11] <= q_hat) - mean(y[idx_10] <= q_hat)) -
                 (mean(y[idx_01] <= q_hat) - mean(y[idx_00] <= q_hat))
    qtt_ddid[j]  <- -gamma_hat / f_hat
    q_hat_vec[j] <- q_hat
    f_hat_vec[j] <- f_hat
  }

  # QDiD-RIF estimates
  y10 <- y[idx_10]; y01 <- y[idx_01]; y00 <- y[idx_00]
  qtt_qdid <- numeric(n_tau)
  for (j in seq_len(n_tau)) {
    q11 <- as.numeric(quantile(d11,  probs = taus[j]))
    q10 <- as.numeric(quantile(y10, probs = taus[j]))
    q01 <- as.numeric(quantile(y01, probs = taus[j]))
    q00 <- as.numeric(quantile(y00, probs = taus[j]))
    qtt_qdid[j] <- (q11 - q10) - (q01 - q00)
  }

  # Analytical SE (efficient multi-tau)
  se_ana <- tryCatch(
    analytical_variance_multi(dat, taus, q_hat_vec, f_hat_vec)$se,
    error = function(e) rep(NA, n_tau)
  )

  # Coverage (analytical, DDiD)
  ci_lo <- qtt_ddid - 1.96 * se_ana
  ci_hi <- qtt_ddid + 1.96 * se_ana
  cover_ddid <- !is.na(se_ana) &
                qtt_oracle_sim >= ci_lo & qtt_oracle_sim <= ci_hi

  data.frame(
    m = m, dgp = dgp_name, tau = taus,
    qtt_ddid = qtt_ddid, qtt_qdid = qtt_qdid,
    qtt_oracle = qtt_oracle_sim,
    se_ana = se_ana, cover_ddid = cover_ddid,
    bias_ddid = qtt_ddid - qtt_oracle_sim,
    bias_qdid = qtt_qdid - qtt_oracle_sim
  )
}

# ---- Main loop with single parallel cluster ----
use_parallel <- requireNamespace("parallel", quietly = TRUE) &&
                parallel::detectCores() > 1
cl <- NULL

if (use_parallel) {
  n_cores <- max(1, parallel::detectCores() - 1)
  cat(sprintf("  Using %d cores for parallelization\n", n_cores))
  cl <- parallel::makeCluster(n_cores)
  # Export all needed functions once
  parallel::clusterExport(cl, c(
    "dgp1", "dgp2", "dgp3", "dgp4",
    "estimate_density", "compute_bw", "compute_oracle_qtt",
    "oracle_qtt", "analytical_variance_multi",
    "one_rep_dgp", "trimming_check"
  ), envir = environment())
}

all_results <- list()
counter <- 0

for (dgp_name in names(dgp_list)) {
  dgp_fn <- dgp_list[[dgp_name]]
  cat(sprintf("\n  %s: running %d MC replications (N=%d)...\n",
              dgp_name, MC_reps, N_dgp))

  if (use_parallel) {
    # Export current dgp_fn for this iteration
    parallel::clusterExport(cl, "dgp_fn", envir = environment())
    res_list <- parallel::parLapply(cl, 1:MC_reps, one_rep_dgp,
      dgp_fn = dgp_fn, dgp_name = dgp_name,
      N = N_dgp, cc = cc_dgp, r_val = r_dgp, taus = taus_tab)
  } else {
    res_list <- lapply(1:MC_reps, one_rep_dgp,
      dgp_fn = dgp_fn, dgp_name = dgp_name,
      N = N_dgp, cc = cc_dgp, r_val = r_dgp, taus = taus_tab)
  }

  counter <- counter + 1
  all_results[[counter]] <- do.call(rbind, res_list)
  cat("    Done.\n")
}

# Stop cluster
if (!is.null(cl)) parallel::stopCluster(cl)

results <- do.call(rbind, all_results)

# ---- Summary ----
summary_dgp <- aggregate(
  cbind(bias_ddid, bias_qdid, cover_ddid) ~ dgp + tau,
  data = results,
  FUN = mean, na.rm = TRUE
)

# RMSE
rmse_df <- aggregate(
  cbind(bias_ddid, bias_qdid) ~ dgp + tau,
  data = results,
  FUN = function(x) sqrt(mean(x^2, na.rm = TRUE))
)
names(rmse_df)[3:4] <- c("rmse_ddid", "rmse_qdid")

summary_dgp <- merge(summary_dgp, rmse_df, by = c("dgp", "tau"))

# Save
saveRDS(results,     file.path(output_dir, "sim_dgp_comparison_raw.rds"))
saveRDS(summary_dgp, file.path(output_dir, "sim_dgp_comparison_summary.rds"))

# ---- Cross-DGP comparison LaTeX table (v4: Table 3.3) ----
cat("\nGenerating cross-DGP comparison table...\n")

tex_lines <- c(
  "\\begin{table}[H]",
  "\\centering",
  sprintf("\\caption{Bias, RMSE, and coverage across DGP specifications ($N = %s$, $c = %.1f$, $r = %.1f$)}",
          format(N_dgp, big.mark = ","), cc_dgp, r_dgp),
  "\\label{tab:dgp_comparison}",
  "\\footnotesize",
  "\\begin{tabular}{l l rrrrr}",
  "\\toprule",
  paste0("DGP & Metric & ",
         paste(sprintf("$\\tau = %.2f$", taus_tab), collapse = " & "), " \\\\"),
  "\\midrule"
)

for (dgp_name in names(dgp_list)) {
  sub <- summary_dgp[summary_dgp$dgp == dgp_name, ]
  sub <- sub[match(taus_tab, sub$tau), ]

  # DDiD-RIF rows
  tex_lines <- c(tex_lines,
    sprintf("\\multirow{5}{*}{%s} & Bias (DDiD) & %s \\\\",
      dgp_name, paste(sprintf("%.4f", sub$bias_ddid), collapse = " & ")),
    sprintf(" & RMSE (DDiD) & %s \\\\",
      paste(sprintf("%.4f", sub$rmse_ddid), collapse = " & ")),
    sprintf(" & Coverage (DDiD) & %s \\\\",
      paste(sprintf("%.3f", sub$cover_ddid), collapse = " & ")),
    sprintf(" & Bias (QDiD) & %s \\\\",
      paste(sprintf("%.4f", sub$bias_qdid), collapse = " & ")),
    sprintf(" & RMSE (QDiD) & %s \\\\",
      paste(sprintf("%.4f", sub$rmse_qdid), collapse = " & "))
  )
  if (dgp_name != tail(names(dgp_list), 1)) {
    tex_lines <- c(tex_lines, "\\addlinespace")
  }
}

tex_lines <- c(tex_lines,
  "\\bottomrule",
  "\\end{tabular}",
  sprintf("\\\\[0.3em] \\scriptsize Notes: %d MC replications. Coverage is for 95\\%% analytical CIs (DDiD-RIF). Oracle QTT computed from simulated counterfactuals.", MC_reps),
  "\\end{table}"
)

writeLines(tex_lines, file.path(tab_dir, "table_3_3_dgp_comparison.tex"))

cat("sim_dgp_comparison.R completed.\n")
