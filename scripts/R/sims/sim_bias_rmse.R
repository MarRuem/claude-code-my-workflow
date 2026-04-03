###############################################################################
# sim_bias_rmse.R — MC Simulation for Bias, RMSE, and QTT Comparison
#
# Produces: Fig 3.6 (Bias: 9 EPS), Fig 3.7 (RMSE: 9 EPS), Fig 3.8 (1 EPS)
# Uses DGP 1 only, all 3 estimators (pooled RIF, DDiD-RIF, QDiD-RIF).
#
# Uses a single N = 50000 for all paper figures. For inference results with
# varying N, see sim_inference.R.
#
# Performance: single parallel cluster, cell-mean DiD, cached bandwidths,
# raw vector operations in inner loops.
###############################################################################

cat("=== sim_bias_rmse.R: Bias/RMSE MC simulation (Fig 3.6, 3.7, 3.8) ===\n")

# ---- Parameters ----
N         <- 50000                                 # sample size for paper figures
cc_vec    <- c(0.10, 0.25, 0.50, 0.75)           # common trend intensities
r_vec     <- c(2.5, 5.0, 7.5)                    # treatment intensities
MC_reps   <- 500                                   # MC replications
taus_bias <- seq(0.05, 0.95, by = 0.05)           # 19 quantiles

if (exists("QUICK_TEST") && QUICK_TEST) {
  N       <- 5000
  MC_reps <- 10
  cc_vec  <- c(0.10, 0.50)
  r_vec   <- c(2.5, 5.0)
}

n_tau <- length(taus_bias)

# ---- Color palette ----
col_dark  <- "#32414B"   # "50 65 75"    — main estimate lines
col_red   <- "#CE8F89"   # "206 143 137" — oracle / highlight

# ---- Single MC replication function ----
one_rep_bias <- function(m, N, cc, r_val, taus) {
  set.seed(m)
  n_tau <- length(taus)
  dat <- dgp1(N = N, cc = cc, r = r_val)
  y  <- dat$y_obs
  D  <- dat$treat
  Tt <- dat$time

  # DDiD-RIF (fast raw-vector version)
  qtt_ddid <- ddid_rif_fast(y, D, Tt, taus)

  # QDiD-RIF
  qtt_qdid <- qdid_rif(dat, taus)$qtt_hat

  # Pooled RIF
  qtt_pool <- pooled_rif(dat, taus)$qtt_hat

  # Oracle
  qtt_oracle <- oracle_qtt(taus, r_val)

  data.frame(
    m = m, N = N, cc = cc, r = r_val, tau = taus,
    ddid   = qtt_ddid,
    qdid   = qtt_qdid,
    pooled = qtt_pool,
    oracle = qtt_oracle
  )
}

# ---- Main simulation loop ----
cat(sprintf("  Parameters: N=%d, MC=%d, cc=%s, r=%s\n",
    N, MC_reps,
    paste(cc_vec, collapse = ","), paste(r_vec, collapse = ",")))

design <- expand.grid(cc = cc_vec, r = r_vec)

# Set up parallel cluster ONCE
use_parallel <- requireNamespace("parallel", quietly = TRUE) &&
                parallel::detectCores() > 1
cl <- NULL

if (use_parallel) {
  n_cores <- max(1, parallel::detectCores() - 1)
  cat(sprintf("  Using %d cores for parallelization\n", n_cores))
  cl <- parallel::makeCluster(n_cores)
  parallel::clusterExport(cl, c(
    "dgp1", "ddid_rif_fast", "qdid_rif", "pooled_rif",
    "oracle_qtt", "estimate_density", "compute_bw", "trimming_check"
  ), envir = environment())
}

all_results <- vector("list", nrow(design))

for (i in seq_len(nrow(design))) {
  cc_i <- design$cc[i]
  r_i  <- design$r[i]
  cat(sprintf("\n  Config %d/%d: cc=%.2f, r=%.1f\n",
              i, nrow(design), cc_i, r_i))

  if (use_parallel) {
    res_list <- parallel::parLapply(cl, 1:MC_reps, one_rep_bias,
      N = N, cc = cc_i, r_val = r_i, taus = taus_bias)
  } else {
    res_list <- lapply(1:MC_reps, one_rep_bias,
      N = N, cc = cc_i, r_val = r_i, taus = taus_bias)
  }

  all_results[[i]] <- do.call(rbind, res_list)
  cat(sprintf("    Done. %d reps completed.\n", MC_reps))
}

if (!is.null(cl)) parallel::stopCluster(cl)

# ---- Combine results ----
results <- do.call(rbind, all_results)

# Save raw results
saveRDS(results, file.path(output_dir, "sim_bias_rmse_raw.rds"))

# ---- Aggregation ----
# Compute bias and RMSE for each (cc, r, tau, method)
methods <- c("pooled", "ddid", "qdid")
method_labels <- c("pooled" = "pooled_rif", "ddid" = "ddid_rif", "qdid" = "qdid_rif")
method_names  <- c("pooled" = "Pooled RIF", "ddid" = "DDiD-RIF", "qdid" = "QDiD-RIF")

summary_list <- list()

for (cc_i in cc_vec) {
  for (r_i in r_vec) {
    for (tau_i in taus_bias) {
      sub <- results[results$cc == cc_i & results$r == r_i &
                     abs(results$tau - tau_i) < 1e-6, ]
      for (meth in methods) {
        est <- sub[[meth]]
        orc <- sub$oracle
        bias_val <- mean(est - orc)
        rmse_val <- sqrt(mean((est - orc)^2))
        mean_est <- mean(est)

        summary_list[[length(summary_list) + 1]] <- data.frame(
          cc = cc_i, r = r_i, tau = tau_i,
          method = method_labels[meth],
          method_name = method_names[meth],
          bias = bias_val, rmse = rmse_val,
          mean_est = mean_est, oracle = mean(orc)
        )
      }
    }
  }
}

summary_df <- do.call(rbind, summary_list)
saveRDS(summary_df, file.path(output_dir, "sim_bias_rmse_summary.rds"))

###############################################################################
# Fig 3.6: Bias plots (9 EPS files, one per method × treatment intensity)
###############################################################################

cat("\nGenerating Fig 3.6 (bias plots)...\n")

for (meth in c("pooled_rif", "ddid_rif", "qdid_rif")) {
  for (r_val in r_vec) {
    sub <- summary_df[summary_df$method == meth &
                      summary_df$r == r_val &
                      summary_df$tau >= 0.10 & summary_df$tau <= 0.90, ]

    # Map method to display name
    mname <- unique(sub$method_name)

    # Treatment label
    r_display <- sprintf("%.1f", r_val)

    # Determine legend visibility (only for r = 7.5 panels)
    show_legend <- (r_val == max(r_vec))

    p <- ggplot(sub, aes(x = tau, y = bias, color = factor(cc),
                         linetype = factor(cc))) +
      geom_line(linewidth = 0.8) +
      geom_point(size = 2) +
      geom_hline(yintercept = 0, color = "grey40") +
      scale_x_continuous(breaks = seq(0.1, 0.9, by = 0.1),
                         minor_breaks = seq(0.1, 0.9, by = 0.05),
                         limits = c(0.08, 0.92)) +
      coord_cartesian(ylim = c(-5, 5)) +
      scale_y_continuous(breaks = seq(-5, 5, by = 1)) +
      scale_color_manual(
        values = c("0.1" = "#32414B", "0.25" = "#6A75A0",
                   "0.5" = "#B5B7CE", "0.75" = "#CE8F89"),
        labels = c("0.1" = "c = .1", "0.25" = "c = .25",
                   "0.5" = "c = .5", "0.75" = "c = .75")
      ) +
      scale_linetype_manual(
        values = c("0.1" = "solid", "0.25" = "solid",
                   "0.5" = "solid", "0.75" = "longdash"),
        labels = c("0.1" = "c = .1", "0.25" = "c = .25",
                   "0.5" = "c = .5", "0.75" = "c = .75")
      ) +
      annotate("text", x = 0.10, y = -4, label = paste0("Treatment intensity = ", r_display),
               hjust = 0, size = 5.5) +
      annotate("text", x = 0.10, y = 4, label = mname,
               hjust = 0, size = 5.5) +
      labs(x = "", y = "", color = NULL, linetype = NULL) +
      theme_diss() +
      theme(
        panel.grid.minor.x = element_line(color = "grey90"),
        panel.grid.major.y = element_line(color = "grey90"),
        legend.position = if (show_legend) "bottom" else "none"
      )

    r_label <- as.integer(r_val * 100)
    fname <- sprintf("bias_%s_treat%d.eps", meth, r_label)
    ggsave(file.path(fig_dir, fname),
           p, width = 7, height = 5, device = cairo_ps)
    ggsave(file.path(fig_dir,
                     sub("\\.eps$", ".pdf", fname)),
           p, width = 7, height = 5)
  }
}

###############################################################################
# Fig 3.7: RMSE plots (9 EPS files, one per method × treatment intensity)
###############################################################################

cat("Generating Fig 3.7 (RMSE plots)...\n")

for (meth in c("pooled_rif", "ddid_rif", "qdid_rif")) {
  for (r_val in r_vec) {
    sub <- summary_df[summary_df$method == meth &
                      summary_df$r == r_val &
                      summary_df$tau >= 0.10 & summary_df$tau <= 0.90, ]

    mname <- unique(sub$method_name)
    r_display <- sprintf("%.1f", r_val)
    show_legend <- (r_val == max(r_vec))

    p <- ggplot(sub, aes(x = tau, y = rmse, color = factor(cc),
                         linetype = factor(cc))) +
      geom_line(linewidth = 0.8) +
      geom_point(size = 2) +
      scale_x_continuous(breaks = seq(0.1, 0.9, by = 0.1),
                         minor_breaks = seq(0.1, 0.9, by = 0.05),
                         limits = c(0.08, 0.92)) +
      coord_cartesian(ylim = c(0, 5)) +
      scale_y_continuous(breaks = seq(0, 5, by = 1)) +
      scale_color_manual(
        values = c("0.1" = "#32414B", "0.25" = "#6A75A0",
                   "0.5" = "#B5B7CE", "0.75" = "#CE8F89"),
        labels = c("0.1" = "c = .1", "0.25" = "c = .25",
                   "0.5" = "c = .5", "0.75" = "c = .75")
      ) +
      scale_linetype_manual(
        values = c("0.1" = "solid", "0.25" = "solid",
                   "0.5" = "solid", "0.75" = "longdash"),
        labels = c("0.1" = "c = .1", "0.25" = "c = .25",
                   "0.5" = "c = .5", "0.75" = "c = .75")
      ) +
      annotate("text", x = 0.10, y = 3, label = paste0("Treatment intensity = ", r_display),
               hjust = 0, size = 5.5) +
      annotate("text", x = 0.10, y = 4.5, label = mname,
               hjust = 0, size = 5.5) +
      labs(x = "", y = "", color = NULL, linetype = NULL) +
      theme_diss() +
      theme(
        panel.grid.minor.x = element_line(color = "grey90"),
        panel.grid.major.y = element_line(color = "grey90"),
        legend.position = if (show_legend) "bottom" else "none"
      )

    r_label <- as.integer(r_val * 100)
    fname <- sprintf("rmse_%s_treat%d.eps", meth, r_label)
    ggsave(file.path(fig_dir, fname),
           p, width = 7, height = 5, device = cairo_ps)
    ggsave(file.path(fig_dir,
                     sub("\\.eps$", ".pdf", fname)),
           p, width = 7, height = 5)
  }
}

###############################################################################
# Fig 3.8: QTT comparison (c = max(cc_vec), r = max(r_vec))
###############################################################################

cat("Generating Fig 3.8 (QTT comparison, allcoeffs)...\n")

# Use max available cc and r (may differ in --quick mode)
cc_fig8 <- max(cc_vec)
r_fig8  <- max(r_vec)
sub_all <- summary_df[summary_df$cc == cc_fig8 &
                      summary_df$r == r_fig8, ]

# Reshape for plotting: mean estimate per method + oracle
plot_qtt <- data.frame(
  tau = rep(taus_bias, 4),
  qtt = c(
    sub_all$mean_est[sub_all$method == "pooled_rif"],
    sub_all$mean_est[sub_all$method == "ddid_rif"],
    sub_all$mean_est[sub_all$method == "qdid_rif"],
    sub_all$oracle[sub_all$method == "pooled_rif"]  # oracle same for all
  ),
  method = rep(c("Pooled RIF", "DDiD-RIF", "QDiD-RIF", "Target"),
               each = n_tau)
)

# Ensure correct factor ordering
plot_qtt$method <- factor(plot_qtt$method,
                          levels = c("Pooled RIF", "DDiD-RIF", "QDiD-RIF", "Target"))

p_all <- ggplot(plot_qtt, aes(x = tau, y = qtt, color = method, linetype = method)) +
  geom_line(linewidth = 0.8) +
  geom_point(size = 1.5) +
  scale_x_continuous(breaks = seq(0.1, 0.9, by = 0.1),
                     minor_breaks = seq(0.05, 0.95, by = 0.05)) +
  coord_cartesian(ylim = c(0, 17.5)) +
  scale_y_continuous(breaks = seq(0, 17.5, by = 2.5),
                     minor_breaks = seq(0, 17.5, by = 0.5)) +
  scale_color_manual(
    values = c("Pooled RIF" = col_dark, "DDiD-RIF" = col_dark,
               "QDiD-RIF" = col_dark, "Target" = col_red)
  ) +
  scale_linetype_manual(
    values = c("Pooled RIF" = "solid", "DDiD-RIF" = "dashed",
               "QDiD-RIF" = "dotdash", "Target" = "solid")
  ) +
  labs(x = "Percentile", y = "", color = NULL, linetype = NULL) +
  theme_diss() +
  theme(
    panel.grid.minor.x = element_line(color = "grey90"),
    panel.grid.major.y = element_line(color = "grey90"),
    legend.position = "bottom"
  )

fig8_fname <- sprintf("allcoeffs_ct%d_treat%d",
                      as.integer(cc_fig8 * 100), as.integer(r_fig8 * 100))
ggsave(file.path(fig_dir, paste0(fig8_fname, ".eps")),
       p_all, width = 8, height = 5.5, device = cairo_ps)
ggsave(file.path(fig_dir, paste0(fig8_fname, ".pdf")),
       p_all, width = 8, height = 5.5)

cat("sim_bias_rmse.R completed.\n")
