###############################################################################
# sim_dgp_plots.R — DGP Distribution Plots
#
# Produces: Fig 3.4 (PDFs and temporal differences, c=0.5)
#           Fig 3.5 (Pooled vs marginal (1,1) distributions)
#
# MC-averaged: B draws per configuration, then averaged for smooth curves.
###############################################################################

cat("=== sim_dgp_plots.R: DGP distribution plots (Fig 3.4, 3.5) ===\n")

# ---- Color palette (Stata scheme, converted to hex) ----
col_control_pre   <- "#6A75A0"   # "106 117 160" — Control pre (D=0,T=0)
col_control_post  <- "#B5B7CE"   # "181 183 206" — Control post (D=0,T=1)
col_treat_pre     <- "#32414B"   # "50 65 75"    — Treated pre (D=1,T=0)
col_treat_post    <- "#8F8F95"   # "143 143 149" — Treated post actual (D=1,T=1)
col_counterfactual <- "#CE8F89"  # "206 143 137" — Counterfactual Y_11^0

# ---- Parameters ----
N_plot <- 200000   # 50K per cell
B_plot <- 100      # MC replications for averaging
if (exists("QUICK_TEST") && QUICK_TEST) {
  N_plot <- 40000  # 10K per cell
  B_plot <- 20
}

###############################################################################
# Fig 3.4: PDFs and temporal differences (c = 0.5, r in {2.5, 7.5})
###############################################################################

cat("  Generating Fig 3.4 (PDFs and temporal differences)...\n")
cat(sprintf("    MC averaging: B=%d draws, N=%d total (%d per cell)\n",
            B_plot, N_plot, N_plot %/% 4))

for (r_val in c(2.5, 7.5)) {
  r_label <- as.integer(r_val * 100)

  # --- Step 1: Determine common x-grid from a single pilot draw ---
  set.seed(42)
  dat_pilot <- dgp1(N = N_plot, cc = 0.5, r = r_val)
  y_all_pilot <- dat_pilot$y_obs
  x_max <- quantile(y_all_pilot, 0.995)
  x_range <- c(0, x_max)
  n_grid <- 512
  grid_pts <- seq(x_range[1], x_range[2], length.out = n_grid)

  # --- Step 2: Accumulate densities and eCDFs across B MC draws ---
  acc_dens_y00    <- numeric(n_grid)
  acc_dens_y01    <- numeric(n_grid)
  acc_dens_y10    <- numeric(n_grid)
  acc_dens_y11_cf <- numeric(n_grid)
  acc_dens_y11    <- numeric(n_grid)

  acc_ecdf_y00    <- numeric(n_grid)
  acc_ecdf_y01    <- numeric(n_grid)
  acc_ecdf_y10    <- numeric(n_grid)
  acc_ecdf_y11_cf <- numeric(n_grid)

  set.seed(20260404)
  for (b in seq_len(B_plot)) {
    dat <- dgp1(N = N_plot, cc = 0.5, r = r_val)

    y00    <- dat$y_obs[dat$treat == 0 & dat$time == 0]
    y01    <- dat$y_obs[dat$treat == 0 & dat$time == 1]
    y10    <- dat$y_obs[dat$treat == 1 & dat$time == 0]
    y11    <- dat$y_obs[dat$treat == 1 & dat$time == 1]
    y11_cf <- dat$y_cf[dat$treat == 1 & dat$time == 1]

    # Kernel densities on common grid
    acc_dens_y00    <- acc_dens_y00    + density(y00,    n = n_grid, from = x_range[1], to = x_range[2])$y
    acc_dens_y01    <- acc_dens_y01    + density(y01,    n = n_grid, from = x_range[1], to = x_range[2])$y
    acc_dens_y10    <- acc_dens_y10    + density(y10,    n = n_grid, from = x_range[1], to = x_range[2])$y
    acc_dens_y11_cf <- acc_dens_y11_cf + density(y11_cf, n = n_grid, from = x_range[1], to = x_range[2])$y
    acc_dens_y11    <- acc_dens_y11    + density(y11,    n = n_grid, from = x_range[1], to = x_range[2])$y

    # Empirical CDFs on common grid
    acc_ecdf_y00    <- acc_ecdf_y00    + ecdf(y00)(grid_pts)
    acc_ecdf_y01    <- acc_ecdf_y01    + ecdf(y01)(grid_pts)
    acc_ecdf_y10    <- acc_ecdf_y10    + ecdf(y10)(grid_pts)
    acc_ecdf_y11_cf <- acc_ecdf_y11_cf + ecdf(y11_cf)(grid_pts)
  }

  # Average across MC draws
  avg_dens_y00    <- acc_dens_y00    / B_plot
  avg_dens_y01    <- acc_dens_y01    / B_plot
  avg_dens_y10    <- acc_dens_y10    / B_plot
  avg_dens_y11_cf <- acc_dens_y11_cf / B_plot
  avg_dens_y11    <- acc_dens_y11    / B_plot

  avg_ecdf_y00    <- acc_ecdf_y00    / B_plot
  avg_ecdf_y01    <- acc_ecdf_y01    / B_plot
  avg_ecdf_y10    <- acc_ecdf_y10    / B_plot
  avg_ecdf_y11_cf <- acc_ecdf_y11_cf / B_plot

  # --- Top panel: Combined density (control & treated) ---
  fname_dens <- sprintf("dens_combined_ct50treat%d_N%d.eps", r_label, N_plot)

  p_dens <- ggplot() +
    geom_line(aes(x = grid_pts, y = avg_dens_y00, color = "Y_00", linetype = "Y_00"),
              linewidth = 0.8) +
    geom_line(aes(x = grid_pts, y = avg_dens_y01, color = "Y_01", linetype = "Y_01"),
              linewidth = 0.8) +
    geom_line(aes(x = grid_pts, y = avg_dens_y10, color = "Y_10", linetype = "Y_10"),
              linewidth = 0.8) +
    geom_line(aes(x = grid_pts, y = avg_dens_y11_cf,
                  color = "Y_11^0", linetype = "Y_11^0"),
              linewidth = 0.8) +
    geom_line(aes(x = grid_pts, y = avg_dens_y11, color = "Y_11", linetype = "Y_11"),
              linewidth = 0.8) +
    scale_color_manual(
      values = c("Y_00"   = col_control_pre,
                 "Y_01"   = col_control_post,
                 "Y_10"   = col_treat_pre,
                 "Y_11^0" = col_counterfactual,
                 "Y_11"   = col_treat_post),
      labels = c("Y_00"   = expression(Y["00"]),
                 "Y_01"   = expression(Y["01"]),
                 "Y_10"   = expression(Y["10"]),
                 "Y_11^0" = expression(Y["11"]^0),
                 "Y_11"   = expression(Y["11"]))
    ) +
    scale_linetype_manual(
      values = c("Y_00"   = "solid",
                 "Y_01"   = "solid",
                 "Y_10"   = "solid",
                 "Y_11^0" = "dashed",
                 "Y_11"   = "solid"),
      labels = c("Y_00"   = expression(Y["00"]),
                 "Y_01"   = expression(Y["01"]),
                 "Y_10"   = expression(Y["10"]),
                 "Y_11^0" = expression(Y["11"]^0),
                 "Y_11"   = expression(Y["11"]))
    ) +
    labs(x = "", y = "", color = NULL, linetype = NULL) +
    theme_diss() +
    theme(legend.position = "bottom",
          legend.key.width = unit(1.5, "cm"))

  ggsave(file.path(fig_dir, fname_dens),
         p_dens, width = 8, height = 5, device = cairo_ps)
  ggsave(file.path(fig_dir,
                   sub("\\.eps$", ".pdf", fname_dens)),
         p_dens, width = 8, height = 5)

  # --- Bottom panel: Temporal CDF differences ---
  # Common trend: counterfactual temporal change for treated must equal control.
  # Use y11_cf (Y^0_{11}), NOT y11 (Y_{11}), because y11 = y11_cf + te and
  # the treatment effect would cause the two lines to diverge.
  diff_control <- avg_ecdf_y01    - avg_ecdf_y00   # F_{Y|0,1}   - F_{Y|0,0}
  diff_treat   <- avg_ecdf_y11_cf - avg_ecdf_y10   # F_{Y^0|1,1} - F_{Y|1,0}

  fname_diff <- sprintf("diff_dens_ct50treat%d_N%d.eps", r_label, N_plot)

  df_diff <- data.frame(
    y = rep(grid_pts, 2),
    diff = c(diff_control, diff_treat),
    group = rep(c("Control Group", "Treatment Group"), each = length(grid_pts))
  )

  p_diff <- ggplot(df_diff, aes(x = y, y = diff, color = group, linetype = group)) +
    geom_line(linewidth = 0.8) +
    scale_color_manual(values = c("Control Group"   = col_treat_pre,
                                  "Treatment Group" = col_counterfactual)) +
    scale_linetype_manual(values = c("Control Group"   = "solid",
                                     "Treatment Group" = "longdash")) +
    labs(x = "", y = "", color = NULL, linetype = NULL) +
    theme_diss() +
    theme(legend.position = c(0.8, 0.8),
          legend.background = element_rect(fill = "white", color = NA))

  ggsave(file.path(fig_dir, fname_diff),
         p_diff, width = 8, height = 5, device = cairo_ps)
  ggsave(file.path(fig_dir,
                   sub("\\.eps$", ".pdf", fname_diff)),
         p_diff, width = 8, height = 5)

  cat(sprintf("    c=0.5, r=%.1f done (B=%d MC draws).\n", r_val, B_plot))
}

###############################################################################
# Fig 3.5: Pooled vs marginal (1,1) distributions
###############################################################################

cat("  Generating Fig 3.5 (pooled vs marginal)...\n")

fig5_configs <- list(
  c(0.10, 2.5), c(0.75, 2.5),
  c(0.10, 7.5), c(0.75, 7.5),
  c(0.50, 7.5)   # inline body figure (tex line 257)
)

for (cfg in fig5_configs) {
  cc_val <- cfg[1]
  r_val  <- cfg[2]

  # Pilot draw for x-grid
  set.seed(42)
  dat_pilot <- dgp1(N = N_plot, cc = cc_val, r = r_val)
  x_max <- quantile(dat_pilot$y_obs, 0.995)
  x_range <- c(0, x_max)
  n_grid <- 512
  grid_pts <- seq(x_range[1], x_range[2], length.out = n_grid)

  # MC-average densities
  acc_dens_pooled <- numeric(n_grid)
  acc_dens_11     <- numeric(n_grid)

  set.seed(20260404)
  for (b in seq_len(B_plot)) {
    dat <- dgp1(N = N_plot, cc = cc_val, r = r_val)
    y_pooled <- dat$y_obs
    y_11     <- dat$y_obs[dat$treat == 1 & dat$time == 1]

    acc_dens_pooled <- acc_dens_pooled + density(y_pooled, n = n_grid, from = x_range[1], to = x_range[2])$y
    acc_dens_11     <- acc_dens_11     + density(y_11,     n = n_grid, from = x_range[1], to = x_range[2])$y
  }

  avg_dens_pooled <- acc_dens_pooled / B_plot
  avg_dens_11     <- acc_dens_11     / B_plot

  ct_label <- as.integer(cc_val * 100)
  r_label  <- as.integer(r_val * 100)
  fname <- sprintf("comp_pooled11_ct%dtreat%d_N%d.eps", ct_label, r_label, N_plot)

  p_comp <- ggplot() +
    geom_line(aes(x = grid_pts, y = avg_dens_pooled,
                  color = "Pooled sample", linetype = "Pooled sample"),
              linewidth = 0.8) +
    geom_line(aes(x = grid_pts, y = avg_dens_11,
                  color = "(D,T) = (1,1)", linetype = "(D,T) = (1,1)"),
              linewidth = 0.8) +
    scale_color_manual(
      values = c("Pooled sample" = col_treat_pre,
                 "(D,T) = (1,1)" = col_counterfactual)
    ) +
    scale_linetype_manual(
      values = c("Pooled sample" = "solid",
                 "(D,T) = (1,1)" = "longdash")
    ) +
    labs(x = "", y = "", color = NULL, linetype = NULL) +
    theme_diss() +
    theme(legend.position = c(0.8, 0.8),
          legend.background = element_rect(fill = "white", color = NA))

  ggsave(file.path(fig_dir, fname),
         p_comp, width = 8, height = 5, device = cairo_ps)
  ggsave(file.path(fig_dir,
                   sub("\\.eps$", ".pdf", fname)),
         p_comp, width = 8, height = 5)

  cat(sprintf("    c=%.2f, r=%.1f done (B=%d MC draws).\n", cc_val, r_val, B_plot))
}

cat("sim_dgp_plots.R completed.\n")
