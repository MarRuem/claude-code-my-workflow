###############################################################################
# eitc_main_results.R — EITC Application: Main QTT Results
#
# Produces: Fig 3.11 (pooled vs (1,1) density)
#           Fig 3.12 (DDiD vs pooled QTTs, QDiD vs pooled QTTs)
#           Fig 3.15 (density diagnostics at estimated quantiles)
#
# Reuses data loading and sample restrictions from eitc_se_comparison.R.
###############################################################################

cat("=== eitc_main_results.R: EITC main results (Fig 3.11, 3.12, 3.15) ===\n")

# NOTE: This script reads own_analysis.dta, a pre-built data file produced by
# the Stata script data/APPLICATION_EITC_poverty/own_dofiles/01_dataprep.do.
# The .dta file is committed to the repository as a versioned input; no Stata
# installation is required to run this script. To regenerate own_analysis.dta
# (e.g. after changing sample restrictions), rerun 01_dataprep.do in Stata.

# ---- Color palette ----
col_dark <- "#32414B"   # "50 65 75"    — main estimates
col_red  <- "#A51E37"   # "165 30 55"   — pooled RIF / highlight
col_rust <- "#CE8F89"   # "206 143 137" — emphasis

# ---- Load data ----
data_path <- file.path(base_dir,
  "data", "APPLICATION_EITC_poverty", "dataverse_files", "data_working", "own_analysis.dta")

if (!file.exists(data_path)) {
  stop("EITC data not found at: ", data_path,
       "\nPlease ensure the data file exists.")
}

eitc_raw <- read_dta(data_path)
cat(sprintf("  Loaded %d observations from EITC data.\n", nrow(eitc_raw)))

# ---- Sample restrictions (same as eitc_se_comparison.R) ----
eitc <- eitc_raw[eitc_raw$hgc < 16 & eitc_raw$year >= 1991 & eitc_raw$year <= 1998, ]
cat(sprintf("  After sample restrictions: %d observations.\n", nrow(eitc)))

eitc$post   <- as.integer(eitc$year > 1993)
eitc$treat1 <- as.integer(eitc$children > 0)

eitc_did <- data.frame(
  y_obs  = eitc$fatti_fpl,
  treat  = eitc$treat1,
  time   = eitc$post,
  state  = eitc$state,
  weight = eitc$wtsupp
)
eitc_did <- eitc_did[complete.cases(eitc_did), ]
cat(sprintf("  Complete cases: %d observations.\n", nrow(eitc_did)))
cat(sprintf("  Cells: (0,0)=%d, (0,1)=%d, (1,0)=%d, (1,1)=%d\n",
    sum(eitc_did$treat == 0 & eitc_did$time == 0),
    sum(eitc_did$treat == 0 & eitc_did$time == 1),
    sum(eitc_did$treat == 1 & eitc_did$time == 0),
    sum(eitc_did$treat == 1 & eitc_did$time == 1)))

###############################################################################
# Fig 3.11: Pooled vs (1,1) density
###############################################################################

cat("  Generating Fig 3.11 (pooled vs marginal density)...\n")

y_pooled <- eitc_did$y_obs
y_11     <- eitc_did$y_obs[eitc_did$treat == 1 & eitc_did$time == 1]

# Match Stata axis range
x_range <- c(-200, 1000)

dens_pooled <- density(y_pooled, n = 512, from = x_range[1], to = x_range[2])
dens_11     <- density(y_11,     n = 512, from = x_range[1], to = x_range[2])

p_pooled11 <- ggplot() +
  geom_line(aes(x = dens_pooled$x, y = dens_pooled$y,
                color = "Pooled sample", linetype = "Pooled sample"),
            linewidth = 0.8) +
  geom_line(aes(x = dens_11$x, y = dens_11$y,
                color = "(D,T) = (1,1)", linetype = "(D,T) = (1,1)"),
            linewidth = 0.8) +
  scale_color_manual(
    values = c("Pooled sample" = col_dark,
               "(D,T) = (1,1)" = col_rust)
  ) +
  scale_linetype_manual(
    values = c("Pooled sample" = "solid",
               "(D,T) = (1,1)" = "longdash")
  ) +
  scale_x_continuous(breaks = seq(-200, 1000, by = 100)) +
  scale_y_continuous(breaks = seq(0, 0.008, by = 0.002)) +
  labs(x = "", y = "", color = NULL, linetype = NULL) +
  theme_diss() +
  theme(legend.position = "bottom")

ggsave(file.path(fig_dir, "comp_pooled_d1t1_application.eps"),
       p_pooled11, width = 8, height = 5, device = cairo_ps)
ggsave(file.path(fig_dir, "comp_pooled_d1t1_application.pdf"),
       p_pooled11, width = 8, height = 5)

###############################################################################
# Fig 3.12: DDiD vs pooled, QDiD vs pooled QTT comparison
###############################################################################

cat("  Computing all 3 estimators...\n")

taus_app <- seq(0.05, 0.95, by = 0.05)   # 19 quantiles

# Point estimates
res_ddid   <- ddid_rif(eitc_did, taus_app)
res_qdid   <- qdid_rif(eitc_did, taus_app)
res_pooled <- pooled_rif(eitc_did, taus_app)

# Bootstrap CIs (clustered by state)
B_app <- 1000
if (exists("QUICK_TEST") && QUICK_TEST) B_app <- 50

cat(sprintf("  Computing bootstrap CIs (B=%d, clustered by state)...\n", B_app))

boot_ddid <- bootstrap_ddid_rif(eitc_did, taus_app, B = B_app,
                                  cluster_var = "state")
boot_qdid <- bootstrap_qdid_rif(eitc_did, taus_app, B = B_app,
                                  cluster_var = "state")

# Also bootstrap for pooled RIF (manual — not provided by framework)
cat("  Bootstrap for pooled RIF...\n")
n_app <- nrow(eitc_did)
n_tau_app <- length(taus_app)
clusters <- unique(eitc_did$state)
n_clust <- length(clusters)
boot_pooled_matrix <- matrix(NA, nrow = B_app, ncol = n_tau_app)

for (b in seq_len(B_app)) {
  boot_clusters <- sample(clusters, n_clust, replace = TRUE)
  boot_data <- do.call(rbind, lapply(seq_along(boot_clusters), function(j) {
    d <- eitc_did[eitc_did$state == boot_clusters[j], , drop = FALSE]
    d$state <- j
    d
  }))
  boot_qtt <- tryCatch(
    pooled_rif(boot_data, taus_app)$qtt_hat,
    error = function(e) rep(NA, n_tau_app)
  )
  boot_pooled_matrix[b, ] <- boot_qtt
}

se_pooled_boot <- apply(boot_pooled_matrix, 2, sd, na.rm = TRUE)

# Combine results
eitc_qtt <- data.frame(
  tau = taus_app,
  qtt_pooled = res_pooled$qtt_hat,
  qtt_ddid   = res_ddid$qtt_hat,
  qtt_qdid   = res_qdid$qtt_hat,
  se_ddid    = boot_ddid$se_boot,
  se_qdid    = boot_qdid$se_boot,
  se_pooled  = se_pooled_boot,
  ci_lo_ddid = boot_ddid$ci_lo_perc,
  ci_hi_ddid = boot_ddid$ci_hi_perc,
  ci_lo_qdid = boot_qdid$ci_lo,
  ci_hi_qdid = boot_qdid$ci_hi
)

# Save results
saveRDS(eitc_qtt, file.path(output_dir, "eitc_main_results_qtt.rds"))
saveRDS(eitc_did, file.path(output_dir, "eitc_main_results_did.rds"))
saveRDS(res_ddid, file.path(output_dir, "eitc_main_results_ddid.rds"))

# --- Fig 3.12a: DDiD-RIF vs Pooled RIF ---
cat("  Generating Fig 3.12a (DDiD vs pooled)...\n")

p_ddid_pool <- ggplot(eitc_qtt, aes(x = tau)) +
  geom_ribbon(aes(ymin = ci_lo_ddid, ymax = ci_hi_ddid),
              fill = col_dark, alpha = 0.15) +
  geom_line(aes(y = qtt_ddid, color = "DDiD-RIF", linetype = "DDiD-RIF"),
            linewidth = 0.8) +
  geom_line(aes(y = qtt_pooled, color = "Pooled RIF", linetype = "Pooled RIF"),
            linewidth = 0.8) +
  geom_hline(yintercept = 0, color = "grey40") +
  scale_color_manual(
    values = c("DDiD-RIF" = col_dark, "Pooled RIF" = col_red)
  ) +
  scale_linetype_manual(
    values = c("DDiD-RIF" = "solid", "Pooled RIF" = "dashed")
  ) +
  scale_x_continuous(breaks = seq(0.10, 0.90, by = 0.05),
                     limits = c(0.05, 0.95)) +
  scale_y_continuous(breaks = seq(-15, 25, by = 5)) +
  labs(x = expression(tau), y = "QTT", color = NULL, linetype = NULL) +
  theme_diss() +
  theme(legend.position = "bottom")

ggsave(file.path(fig_dir, "comp_naive_ddid_control2_application.eps"),
       p_ddid_pool, width = 8, height = 5.5, device = cairo_ps)
ggsave(file.path(fig_dir, "comp_naive_ddid_control2_application.pdf"),
       p_ddid_pool, width = 8, height = 5.5)

# --- Fig 3.12b: QDiD-RIF vs Pooled RIF ---
cat("  Generating Fig 3.12b (QDiD vs pooled)...\n")

p_qdid_pool <- ggplot(eitc_qtt, aes(x = tau)) +
  geom_ribbon(aes(ymin = ci_lo_qdid, ymax = ci_hi_qdid),
              fill = col_dark, alpha = 0.15) +
  geom_line(aes(y = qtt_qdid, color = "QDiD-RIF", linetype = "QDiD-RIF"),
            linewidth = 0.8) +
  geom_line(aes(y = qtt_pooled, color = "Pooled RIF", linetype = "Pooled RIF"),
            linewidth = 0.8) +
  geom_hline(yintercept = 0, color = "grey40") +
  scale_color_manual(
    values = c("QDiD-RIF" = col_dark, "Pooled RIF" = col_red)
  ) +
  scale_linetype_manual(
    values = c("QDiD-RIF" = "solid", "Pooled RIF" = "dashed")
  ) +
  scale_x_continuous(breaks = seq(0.10, 0.90, by = 0.05),
                     limits = c(0.05, 0.95)) +
  scale_y_continuous(breaks = seq(-15, 25, by = 5)) +
  labs(x = expression(tau), y = "QTT", color = NULL, linetype = NULL) +
  theme_diss() +
  theme(legend.position = "bottom")

ggsave(file.path(fig_dir, "comp_naive_qdid_control2_application.eps"),
       p_qdid_pool, width = 8, height = 5.5, device = cairo_ps)
ggsave(file.path(fig_dir, "comp_naive_qdid_control2_application.pdf"),
       p_qdid_pool, width = 8, height = 5.5)

###############################################################################
# Fig 3.15: Density diagnostics (f_hat at estimated quantiles vs threshold)
###############################################################################

cat("  Generating Fig 3.15 (density diagnostics)...\n")

# Extract f_hat from DDiD-RIF estimation (already computed)
n_11 <- sum(eitc_did$treat == 1 & eitc_did$time == 1)
kappa_n <- 0.05 * n_11^(-1/3)

dens_diag <- data.frame(
  tau   = res_ddid$tau,
  f_hat = res_ddid$f_hat
)

p_dens_diag <- ggplot(dens_diag, aes(x = tau, y = f_hat)) +
  geom_line(linewidth = 0.8, color = col_dark) +
  geom_point(size = 1.5, color = col_dark) +
  geom_hline(yintercept = kappa_n, linetype = "dashed", color = col_rust,
             linewidth = 0.8) +
  annotate("text",
           x = max(taus_app) - 0.05,
           y = kappa_n + max(dens_diag$f_hat) * 0.03,
           label = expression(kappa[n]),
           color = col_rust, size = 4.5, hjust = 1) +
  scale_x_continuous(breaks = seq(0.1, 0.9, by = 0.1),
                     minor_breaks = seq(0.05, 0.95, by = 0.05)) +
  labs(x = expression(tau),
       y = expression(hat(f)[Y*"|"*11](hat(q)[tau*"|"*11]))) +
  theme_diss()

ggsave(file.path(fig_dir, "quantile_function_threshold_application.eps"),
       p_dens_diag, width = 8, height = 5, device = cairo_ps)
ggsave(file.path(fig_dir, "quantile_function_threshold_application.pdf"),
       p_dens_diag, width = 8, height = 5)

cat("eitc_main_results.R completed.\n")
