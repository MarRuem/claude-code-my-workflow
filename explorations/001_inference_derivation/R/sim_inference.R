###############################################################################
# sim_inference.R — MC Simulation for Inference Assessment
# Status: Exploration 001 (inference) — graduates to paper with P-09/P-11
# Location: explorations/001_inference_derivation/R/
#
# Produces: Coverage probabilities, CI width ratio, coverage/rejection table
#           (v4: Fig 3.9, Fig 3.10, Table 3.2)
# Uses DGP 1 only.
#
# Performance optimizations vs original:
#   - Merged analytical + bootstrap into single rep function (data generated once)
#   - Single parallel cluster lifecycle (created once, not per config)
#   - Inline bootstrap with raw vectors (no data.frame ops)
#   - Cell-mean DiD instead of lm()
#   - Bandwidth computed once per replication, reused across taus + bootstrap
#   - Multi-tau analytical SE (shared W, Sigma_W_inv, cell bandwidths)
###############################################################################

cat("=== sim_inference.R: Monte Carlo for inference assessment ===\n")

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
N_vec    <- c(5000, 10000, 50000)
r_vec    <- c(2.5, 5.0, 7.5)
cc       <- 0.5                          # baseline common trend
taus     <- seq(0.10, 0.90, by = 0.05)   # 17 quantile levels
MC_reps  <- 500
B_boot   <- 200

# For quick testing, override with small values:
if (exists("QUICK_TEST") && QUICK_TEST) {
  N_vec   <- c(5000, 10000)
  r_vec   <- c(5.0)
  MC_reps <- 10
  B_boot  <- 50
}

n_tau <- length(taus)

# ---- Combined MC replication: analytical + bootstrap in one pass ----
one_rep_combined <- function(m, N, r_val, taus, cc, B_boot) {
  set.seed(m)
  n_tau <- length(taus)

  # Generate data ONCE
  dat <- dgp1(N = N, cc = cc, r = r_val)
  y  <- dat$y_obs
  D  <- dat$treat
  Tt <- dat$time
  n  <- length(y)

  # Pre-compute cell indices (once)
  idx_11 <- which(D == 1 & Tt == 1)
  idx_10 <- which(D == 1 & Tt == 0)
  idx_01 <- which(D == 0 & Tt == 1)
  idx_00 <- which(D == 0 & Tt == 0)

  d11 <- y[idx_11]
  bw_11 <- compute_bw(d11)

  # --- Original estimates (cell-mean approach, cached bw) ---
  qtt_hat <- numeric(n_tau)
  q_hat   <- numeric(n_tau)
  f_hat   <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    q_hat[j] <- as.numeric(quantile(d11, probs = taus[j]))
    f_hat[j] <- estimate_density(d11, q_hat[j], bw = bw_11)
    if (f_hat[j] < 1e-8) f_hat[j] <- 1e-8

    gamma <- (mean(y[idx_11] <= q_hat[j]) - mean(y[idx_10] <= q_hat[j])) -
             (mean(y[idx_01] <= q_hat[j]) - mean(y[idx_00] <= q_hat[j]))
    qtt_hat[j] <- -gamma / f_hat[j]
  }

  # --- Analytical SE (efficient multi-tau) ---
  se_ana <- tryCatch(
    analytical_variance_multi(dat, taus, q_hat, f_hat)$se,
    error = function(e) rep(NA, n_tau)
  )

  # --- Oracle QTT ---
  qtt_oracle <- oracle_qtt(taus, r_val)

  # --- Bootstrap (inline, raw vectors, reuse original bw) ---
  boot_matrix <- matrix(NA, nrow = B_boot, ncol = n_tau)

  for (b in seq_len(B_boot)) {
    idx <- sample(n, n, replace = TRUE)
    by  <- y[idx]
    bD  <- D[idx]
    bTt <- Tt[idx]

    bidx_11 <- which(bD == 1 & bTt == 1)
    bidx_10 <- which(bD == 1 & bTt == 0)
    bidx_01 <- which(bD == 0 & bTt == 1)
    bidx_00 <- which(bD == 0 & bTt == 0)

    bd11 <- by[bidx_11]
    if (length(bd11) < 10) next

    for (jj in seq_len(n_tau)) {
      bq <- as.numeric(quantile(bd11, probs = taus[jj]))
      bf <- estimate_density(bd11, bq, bw = bw_11)
      if (bf < 1e-8) bf <- 1e-8

      bgamma <- (mean(by[bidx_11] <= bq) - mean(by[bidx_10] <= bq)) -
                (mean(by[bidx_01] <= bq) - mean(by[bidx_00] <= bq))
      boot_matrix[b, jj] <- -bgamma / bf
    }
  }

  se_boot <- apply(boot_matrix, 2, sd, na.rm = TRUE)

  # --- Analytical coverage (NA when SE unavailable, so coverage is
  #     computed only over replications where analytical SE succeeded) ---
  ci_ana_lo  <- qtt_hat - 1.96 * se_ana
  ci_ana_hi  <- qtt_hat + 1.96 * se_ana
  cover_ana  <- ifelse(is.na(se_ana), NA,
                       qtt_oracle >= ci_ana_lo & qtt_oracle <= ci_ana_hi)

  # --- Bootstrap coverage ---
  ci_boot_lo <- qtt_hat - 1.96 * se_boot
  ci_boot_hi <- qtt_hat + 1.96 * se_boot
  cover_boot <- qtt_oracle >= ci_boot_lo & qtt_oracle <= ci_boot_hi

  # --- Output ---
  data.frame(
    m = m, N = N, r = r_val, tau = taus,
    qtt_hat = qtt_hat, qtt_oracle = qtt_oracle,
    se_ana = se_ana, se_boot = se_boot,
    f_hat = f_hat,
    cover_ana = cover_ana, cover_boot = cover_boot,
    ci_width_ana  = 2 * 1.96 * se_ana,
    ci_width_boot = 2 * 1.96 * se_boot,
    reject_size_ana  = abs(qtt_hat - qtt_oracle) / se_ana > 1.96,
    reject_power_ana = abs(qtt_hat) / se_ana > 1.96
  )
}

# ---- Main simulation loop ----
cat("Starting MC simulation...\n")
cat(sprintf("  N_vec: %s\n", paste(N_vec, collapse = ", ")))
cat(sprintf("  r_vec: %s\n", paste(r_vec, collapse = ", ")))
cat(sprintf("  MC_reps: %d, B_boot: %d\n", MC_reps, B_boot))

design <- expand.grid(N = N_vec, r = r_vec)

# Set up parallel cluster ONCE (not per config)
use_parallel <- requireNamespace("parallel", quietly = TRUE) &&
                parallel::detectCores() > 1
cl <- NULL

if (use_parallel) {
  n_cores <- max(1, parallel::detectCores() - 1)
  cat(sprintf("  Using %d cores for parallelization\n", n_cores))
  cl <- parallel::makeCluster(n_cores)
  # Export all needed functions once
  parallel::clusterExport(cl, c(
    "dgp1", "estimate_density", "compute_bw", "oracle_qtt",
    "analytical_variance_multi", "one_rep_combined", "trimming_check"
  ), envir = environment())
}

all_results <- vector("list", nrow(design))

for (i in seq_len(nrow(design))) {
  N_i <- design$N[i]
  r_i <- design$r[i]
  cat(sprintf("\n  Config %d/%d: N=%d, r=%.1f\n", i, nrow(design), N_i, r_i))

  if (use_parallel) {
    res_list <- parallel::parLapply(cl, 1:MC_reps, one_rep_combined,
      N = N_i, r_val = r_i, taus = taus, cc = cc, B_boot = B_boot)
  } else {
    res_list <- lapply(1:MC_reps, one_rep_combined,
      N = N_i, r_val = r_i, taus = taus, cc = cc, B_boot = B_boot)
  }

  all_results[[i]] <- do.call(rbind, res_list)
  cat(sprintf("    Done. %d reps completed.\n", MC_reps))
}

# Stop cluster
if (!is.null(cl)) parallel::stopCluster(cl)

# ---- Combine results ----
results <- do.call(rbind, all_results)

# ---- Summary statistics ----
summary_df <- aggregate(
  cbind(cover_ana, cover_boot, ci_width_ana, ci_width_boot,
        se_ana, se_boot, reject_size_ana, reject_power_ana) ~
    N + r + tau,
  data = results,
  FUN = function(x) mean(x, na.rm = TRUE),
  na.action = na.pass
)
summary_df$width_ratio <- summary_df$ci_width_ana / summary_df$ci_width_boot

# Save raw and summary
saveRDS(results,    file.path(output_dir, "sim_inference_raw.rds"))
saveRDS(summary_df, file.path(output_dir, "sim_inference_summary.rds"))

# ---- Coverage probabilities (v4: Fig 3.9) ----
cat("\nGenerating coverage probability plots...\n")
plot_data <- reshape(summary_df[, c("N", "r", "tau", "cover_ana", "cover_boot")],
                      varying = c("cover_ana", "cover_boot"),
                      v.names = "coverage",
                      timevar = "method",
                      times = c("Analytical", "Bootstrap"),
                      direction = "long")

p_coverage <- ggplot(plot_data,
                      aes(x = tau, y = coverage, color = method, linetype = method)) +
  geom_line(linewidth = 0.8) +
  geom_hline(yintercept = 0.95, linetype = "dashed", color = "grey40") +
  facet_grid(r ~ N, labeller = labeller(
    N = function(x) paste0("N = ", format(as.numeric(x), big.mark = ",")),
    r = function(x) paste0("r = ", x)
  )) +
  scale_y_continuous(breaks = seq(0.80, 1.0, 0.05)) +
  coord_cartesian(ylim = c(0.80, 1.0)) +
  scale_color_manual(values = c("Analytical" = "#2166AC", "Bootstrap" = "#B2182B")) +
  labs(x = expression(tau), y = "Empirical Coverage Probability",
       color = "Method", linetype = "Method",
       title = "Coverage of 95% Confidence Intervals (DGP 1)") +
  theme_diss()

ggsave(file.path(fig_dir, "fig_3_9_coverage.eps"),
       p_coverage, width = 12, height = 8, device = cairo_ps)
ggsave(file.path(fig_dir, "fig_3_9_coverage.pdf"),
       p_coverage, width = 12, height = 8)

# ---- CI width ratio (v4: Fig 3.10) ----
cat("Generating CI width ratio plot...\n")
p_width_ratio <- ggplot(summary_df,
                          aes(x = tau, y = width_ratio)) +
  geom_line(linewidth = 0.8, color = "#2166AC") +
  geom_hline(yintercept = 1, linetype = "dashed", color = "grey40") +
  facet_grid(r ~ N, labeller = labeller(
    N = function(x) paste0("N = ", format(as.numeric(x), big.mark = ",")),
    r = function(x) paste0("r = ", x)
  )) +
  labs(x = expression(tau),
       y = "CI Width Ratio (Analytical / Bootstrap)",
       title = "Confidence Interval Width Ratio (DGP 1)") +
  theme_diss()

ggsave(file.path(fig_dir, "fig_3_10_width_ratio.eps"),
       p_width_ratio, width = 12, height = 8, device = cairo_ps)
ggsave(file.path(fig_dir, "fig_3_10_width_ratio.pdf"),
       p_width_ratio, width = 12, height = 8)

# ---- Coverage and rejection rates table (v4: Table 3.2) ----
cat("Generating coverage/rejection rates table...\n")
tab_taus <- c(0.10, 0.25, 0.50, 0.75, 0.90)
tab_data <- summary_df[summary_df$tau %in% tab_taus, ]
tab_data <- tab_data[order(tab_data$N, tab_data$r, tab_data$tau), ]

# Generate LaTeX table
tex_lines <- c(
  "\\begin{table}[H]",
  "\\centering",
  "\\caption{Coverage probabilities and rejection rates (DGP 1, $c = 0.5$)}",
  "\\label{tab:coverage_rejection}",
  "\\footnotesize",
  "\\begin{tabular}{rr rrrrr rrrrr rr}",
  "\\toprule",
  " & & \\multicolumn{5}{c}{Coverage (Analytical)} & \\multicolumn{5}{c}{Coverage (Bootstrap)} & \\multicolumn{2}{c}{Rejection} \\\\",
  "\\cmidrule(lr){3-7} \\cmidrule(lr){8-12} \\cmidrule(lr){13-14}",
  paste0("$N$ & $r$ & ",
         paste(sprintf("$\\tau=%.2f$", tab_taus), collapse = " & "), " & ",
         paste(sprintf("$\\tau=%.2f$", tab_taus), collapse = " & "),
         " & Size & Power \\\\"),
  "\\midrule"
)

for (N_i in N_vec) {
  for (r_i in r_vec) {
    sub <- tab_data[tab_data$N == N_i & tab_data$r == r_i, ]
    if (nrow(sub) == 0) next
    sub <- sub[match(tab_taus, sub$tau), ]

    row <- sprintf("%s & %.1f & %s & %s & %.3f & %.3f \\\\",
      format(N_i, big.mark = ","), r_i,
      paste(sprintf("%.3f", sub$cover_ana), collapse = " & "),
      paste(sprintf("%.3f", sub$cover_boot), collapse = " & "),
      mean(sub$reject_size_ana, na.rm = TRUE),
      mean(sub$reject_power_ana, na.rm = TRUE)
    )
    tex_lines <- c(tex_lines, row)
  }
  if (N_i != tail(N_vec, 1)) tex_lines <- c(tex_lines, "\\addlinespace")
}

tex_lines <- c(tex_lines,
  "\\bottomrule",
  "\\end{tabular}",
  sprintf("\\\\[0.3em] \\scriptsize Notes: %d MC replications, %d bootstrap draws per replication. Coverage is the fraction of 95\\%% CIs containing the oracle QTT. Size: rejection rate of $H_0: \\text{QTT}_\\tau = \\text{QTT}_\\tau^{\\text{oracle}}$. Power: rejection rate of $H_0: \\text{QTT}_\\tau = 0$.", MC_reps, B_boot),
  "\\end{table}"
)

writeLines(tex_lines, file.path(tab_dir, "table_3_2_coverage.tex"))

cat("sim_inference.R completed.\n")
