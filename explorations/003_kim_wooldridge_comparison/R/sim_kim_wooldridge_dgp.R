###############################################################################
# sim_kim_wooldridge_dgp.R  — Exploration 003
#
# Purpose: Assess IPW-DDiD-RIF performance on the Kim & Wooldridge (2025) DGP.
#
# DGP: Histogram densities over 3 bins [0,1), [1,2), [2,3)
#      Treatment probability: P(D=1|X) = 0.5 + 0.1*X, X ~ U(0,1)
#      Design 1: DDID assumption satisfied
#      Design 2: DDID assumption violated
#
# Estimators:
#   1. IPW-DDiD-RIF  (multinomial logit first stage; WLS second stage)
#   2. Unweighted DDiD-RIF  (ignores covariates; production estimator)
#   3. QDiD-RIF with reweighting
#
# Reference: Kim & Wooldridge (2025), Section 4.2, Table 2
#            v4 Appendix B (A2_reweighting_appendix.tex) for IPW-DDiD-RIF
#
# Outputs:
#   - explorations/003_kim_wooldridge_comparison/output/sim_results.rds
#   - explorations/003_kim_wooldridge_comparison/output/table_sim.tex
#   - Figures/kw_dgp_qtt_d1_n500.pdf  (Figure: QTT estimates vs truth, Design 1)
###############################################################################

set.seed(20260404)

library(nnet)         # multinom() for propensity score
library(ggplot2)
library(dplyr)
library(tidyr)
library(xtable)

# ── Paths ─────────────────────────────────────────────────────────────────────
repo_root   <- here::here()  # repository root
source(file.path(repo_root, "scripts/R/R/06_utils.R"))
source(file.path(repo_root, "scripts/R/R/02_estimators.R"))

out_dir <- file.path(repo_root, "explorations/003_kim_wooldridge_comparison/output")
fig_dir <- file.path(repo_root, "Figures")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ── Simulation parameters ──────────────────────────────────────────────────────
ns        <- c(250, 500, 1000)
B         <- 1000          # Monte Carlo replications
taus      <- c(0.25, 0.50, 0.75)
designs   <- c(1, 2)
conf_level <- 0.95
z_crit    <- qnorm((1 + conf_level) / 2)

#==============================================================================
# DGP FUNCTIONS
#==============================================================================

#' Kim & Wooldridge histogram DGP
#'
#' Generates one sample from the histogram-density DGP.
#' Bin probabilities are chosen so Design 1 satisfies DDID exactly.
#'
#' Design 1: For each x, P(Y in [k,k+1) | D=d, T=t, X=x) is the same
#'   for (d=1,t=1)+(d=1,t=0) difference as for (d=0,t=1)+(d=0,t=0) difference.
#'
#' Design 2: The first-bin density of the control group has a group-time-specific
#'   additive term, violating DDID.
#'
#' Bin probability structure (marginal over X) that makes DDID hold in Design 1:
#'   p(bin | d, t, x) with p0=p01(x), p1=p02(x), p2=1-p01(x)-p02(x)
#'   where the DiD of bin probabilities over t is 0 for all x.
#'
#' @param n       sample size
#' @param design  1 (DDID holds) or 2 (DDID violated)
#' @return data.frame with columns: y_obs, treat, time, x
generate_kw_dgp <- function(n, design) {
  # Generate covariates and group membership
  # Equal-sized cells: n/4 per (D,T) cell (for simplicity, then reweight)
  x <- runif(n)

  # Treatment probability depends on x
  # P(D=1|X=x) = 0.5 + 0.1*x  (Kim & Wooldridge, Section 4.2)
  p_treat <- 0.5 + 0.1 * x
  d       <- rbinom(n, 1, p_treat)

  # Period assignment: 50/50 split (balanced panels not required)
  t       <- rbinom(n, 1, 0.5)

  # Bin probabilities for each (d, t, x) cell
  # Design 1: DiD in bin probabilities = 0 for all x
  #   p(bin=1|d,t,x) = 0.4 + 0.05*d + 0.05*t  (no d*t interaction)
  #   p(bin=2|d,t,x) = 0.4 + 0.05*d - 0.05*t
  #   p(bin=3|d,t,x) = 1 - p1 - p2
  # This ensures the CDF shift from t=0 to t=1 is the same for d=0 and d=1.
  #
  # Design 2: Control group has a violation term in bin 1
  #   p(bin=1|d,t,x) = 0.4 + 0.05*d + 0.05*t - 0.1*(1-d)*t*(0.5 - x)
  #   (the last term is negative for some x when d=0,t=1, violating positivity)

  p1 <- 0.4 + 0.05 * d + 0.05 * t
  p2 <- 0.4 + 0.05 * d - 0.05 * t

  if (design == 2) {
    # Add violation term to control group: DiD of CDF no longer zero
    # Term: 0.1*(1-d)*t*x  — group-time interaction for control post
    p1 <- p1 - 0.10 * (1 - d) * t * x
  }

  # Clip probabilities to valid simplex (required for Design 2)
  p1 <- pmax(pmin(p1, 1), 0.01)
  p2 <- pmax(pmin(p2, 1 - p1 - 0.01), 0.01)
  p3 <- pmax(1 - p1 - p2, 0.01)

  # Renormalize to ensure valid distribution
  total <- p1 + p2 + p3
  p1 <- p1 / total
  p2 <- p2 / total
  p3 <- p3 / total

  # Draw bin membership and uniform within bin
  bin <- sapply(seq_len(n), function(i) {
    sample(1:3, 1, prob = c(p1[i], p2[i], p3[i]))
  })
  u   <- runif(n)
  y   <- bin - 1 + u   # uniform within [bin-1, bin)

  # Treatment effect: observed outcome for (D=1, T=1)
  # True QTT: Oracle from Kim & Wooldridge design
  # For simplicity, add a location shift of 0.3 to treated post outcomes
  # (known oracle QTT = 0.3 at all quantiles for location shift)
  y[d == 1 & t == 1] <- y[d == 1 & t == 1] + 0.3

  data.frame(y_obs = y, treat = d, time = t, x = x)
}

#' Oracle QTT for the Kim & Wooldridge DGP
#' Under the location shift treatment, QTT(tau) = 0.3 for all tau
oracle_qtt_kw <- function(tau) rep(0.3, length(tau))

#==============================================================================
# IPW-DDiD-RIF ESTIMATOR
#==============================================================================

#' IPW-DDiD-RIF estimator with multinomial logit first stage
#'
#' Steps:
#'   1. Estimate propensity scores p_j(x) via multinomial logit with X as regressor
#'   2. Compute reweighting factors omega_j(x) = [p_0(x)/p_j(x)] * [p_j/p_0]
#'   3. WLS DDiD-RIF with weights omega_j(x_i)
#'   4. Density denominator: kernel density of y in (D=1,T=1) cell (no reweighting)
#'
#' @param data  data.frame with columns: y_obs, treat, time, x
#' @param taus  quantile levels in (0,1)
#' @return data.frame: tau, qtt_hat, gamma_hat, f_hat, q_hat
ipw_ddid_rif <- function(data, taus) {

  # Cell membership indicator: j=0 (treated post), j=1 (control pre),
  #                             j=2 (control post), j=3 (treated pre)
  data <- data |>
    mutate(
      cell = case_when(
        treat == 1 & time == 1 ~ 0L,   # D_i0: treated post (reference)
        treat == 0 & time == 0 ~ 1L,   # D_i1: control pre
        treat == 0 & time == 1 ~ 2L,   # D_i2: control post
        treat == 1 & time == 0 ~ 3L,   # D_i3: treated pre
        TRUE ~ NA_integer_
      ),
      cell_f = factor(cell, levels = 0:3)
    )

  n <- nrow(data)

  # ── Step 1: Multinomial logit propensity scores ───────────────────────────
  # Baseline = cell 0 (treated post)
  # Predict: log(p_j(x) / p_0(x)) = gamma_{K,j} + gamma_{K,j,1} * x
  mnl_fit <- nnet::multinom(cell_f ~ x, data = data, trace = FALSE)

  # Predicted probabilities p_j(x_i) for each cell j
  probs <- predict(mnl_fit, type = "probs")  # n x 4 matrix, columns for j=0,1,2,3
  colnames(probs) <- paste0("p", 0:3)

  # Marginal cell probabilities (unconditional)
  p_marg <- colMeans(probs)   # p_j = E[p_j(X)]

  # ── Step 2: Reweighting factors omega_j(x_i) ─────────────────────────────
  # omega_j(x) = [p_0(x) / p_j(x)] * [p_j / p_0]
  # For j=0 (own group): omega_0 = 1 (no reweighting)
  p0_x <- probs[, "p0"]   # p_0(x_i)
  p_marg0 <- p_marg["p0"]

  omega <- numeric(n)
  for (j in 1:3) {
    idx_j  <- which(data$cell == j)
    pj_x   <- probs[idx_j, paste0("p", j)]
    pj_marg <- p_marg[paste0("p", j)]
    omega[idx_j] <- (p0_x[idx_j] / pj_x) * (pj_marg / p_marg0)
  }
  # For cell 0: weight = 1 (reference, no reweighting needed)
  omega[data$cell == 0] <- 1

  # ── Step 3 + 4: WLS DDiD-RIF for each tau ────────────────────────────────
  y  <- data$y_obs
  D  <- data$treat
  Tt <- data$time

  idx_11 <- which(D == 1 & Tt == 1)
  d11    <- y[idx_11]
  bw_11  <- compute_bw(d11)

  n_tau     <- length(taus)
  qtt_hat   <- numeric(n_tau)
  gamma_hat <- numeric(n_tau)
  f_hat     <- numeric(n_tau)
  q_hat     <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    # Quantile of treated-post group (observed; no reweighting for this cell)
    q <- as.numeric(quantile(d11, probs = taus[j]))

    # Kernel density at q (unweighted — only uses treated-post observations)
    f <- estimate_density(d11, q, bw = bw_11)
    if (f < 1e-8) f <- 1e-8

    # WLS cell means of I(y <= q), weighted by omega_j(x_i)
    ind_leq <- as.numeric(y <= q)

    # Compute weighted cell means: sum(omega_i * I) / sum(omega_i) for each cell
    # Note: cell 0 has omega=1, so it's just the unweighted mean
    cells    <- data$cell
    wt_means <- numeric(4)
    for (cc in 0:3) {
      idx_cc <- which(cells == cc)
      if (length(idx_cc) == 0) {
        wt_means[cc + 1] <- 0
      } else if (cc == 0) {
        wt_means[cc + 1] <- mean(ind_leq[idx_cc])   # unweighted for reference cell
      } else {
        wt_means[cc + 1] <- sum(omega[idx_cc] * ind_leq[idx_cc]) /
                            sum(omega[idx_cc])
      }
    }
    # Names: wt_means[1]=cell0=D11, [2]=cell1=D00, [3]=cell2=D01, [4]=cell3=D10
    mu_11 <- wt_means[1]   # treated post
    mu_00 <- wt_means[2]   # control pre
    mu_01 <- wt_means[3]   # control post
    mu_10 <- wt_means[4]   # treated pre

    # DiD in (reweighted) indicator means
    gamma <- (mu_11 - mu_10) - (mu_01 - mu_00)

    q_hat[j]     <- q
    f_hat[j]     <- f
    gamma_hat[j] <- gamma
    qtt_hat[j]   <- -gamma / f
  }

  data.frame(tau = taus, qtt_hat = qtt_hat, gamma_hat = gamma_hat,
             f_hat = f_hat, q_hat = q_hat)
}

#==============================================================================
# QDiD-RIF WITH REWEIGHTING
#==============================================================================

#' QDiD-RIF with IPW reweighting
#'
#' Reweighted compound RIF DiD: compare quantiles of reweighted sub-populations.
#' Uses the same omega_j(x) weights from the multinomial logit first stage.
#'
#' @param data  data.frame with columns: y_obs, treat, time, x
#' @param taus  quantile levels in (0,1)
#' @return data.frame: tau, qtt_hat
qdid_rif_ipw <- function(data, taus) {

  data <- data |>
    mutate(
      cell = case_when(
        treat == 1 & time == 1 ~ 0L,
        treat == 0 & time == 0 ~ 1L,
        treat == 0 & time == 1 ~ 2L,
        treat == 1 & time == 0 ~ 3L,
        TRUE ~ NA_integer_
      ),
      cell_f = factor(cell, levels = 0:3)
    )

  n <- nrow(data)
  mnl_fit <- nnet::multinom(cell_f ~ x, data = data, trace = FALSE)
  probs   <- predict(mnl_fit, type = "probs")
  colnames(probs) <- paste0("p", 0:3)
  p_marg  <- colMeans(probs)
  p0_x    <- probs[, "p0"]
  p_marg0 <- p_marg["p0"]

  omega <- numeric(n)
  for (j in 1:3) {
    idx_j  <- which(data$cell == j)
    pj_x   <- probs[idx_j, paste0("p", j)]
    pj_marg <- p_marg[paste0("p", j)]
    omega[idx_j] <- (p0_x[idx_j] / pj_x) * (pj_marg / p_marg0)
  }
  omega[data$cell == 0] <- 1

  y     <- data$y_obs
  cells <- data$cell
  n_tau <- length(taus)
  qtt_hat <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    # Reweighted quantiles: weighted empirical quantile for each cell
    wq <- function(cell_id) {
      idx <- which(cells == cell_id)
      if (length(idx) == 0) return(NA_real_)
      if (cell_id == 0) {
        as.numeric(quantile(y[idx], probs = taus[j]))
      } else {
        # Weighted quantile via sorted order
        w  <- omega[idx]
        yi <- y[idx]
        ord <- order(yi)
        yi_s <- yi[ord]
        w_s  <- w[ord]
        cum_w <- cumsum(w_s) / sum(w_s)
        # Find first index where cumulative weight >= tau
        k <- which(cum_w >= taus[j])[1]
        if (is.na(k)) k <- length(yi_s)
        yi_s[k]
      }
    }

    q11 <- wq(0); q10 <- wq(3); q01 <- wq(2); q00 <- wq(1)
    qtt_hat[j] <- (q11 - q10) - (q01 - q00)
  }

  data.frame(tau = taus, qtt_hat = qtt_hat)
}

#==============================================================================
# MONTE CARLO LOOP
#==============================================================================

run_mc <- function(n, design, B, taus) {
  true_qtt <- oracle_qtt_kw(taus)

  # Accumulators: lists of length B, then bind
  results <- vector("list", B)

  for (b in seq_len(B)) {
    dat <- generate_kw_dgp(n, design)

    # 1. IPW-DDiD-RIF
    ipw_res <- tryCatch(
      ipw_ddid_rif(dat, taus),
      error = function(e) data.frame(tau = taus, qtt_hat = NA_real_,
                                     gamma_hat = NA_real_, f_hat = NA_real_,
                                     q_hat = NA_real_)
    )

    # 2. Unweighted DDiD-RIF
    uw_res <- tryCatch(
      ddid_rif(dat, taus),
      error = function(e) data.frame(tau = taus, qtt_hat = NA_real_)
    )

    # 3. QDiD-RIF with IPW
    qd_res <- tryCatch(
      qdid_rif_ipw(dat, taus),
      error = function(e) data.frame(tau = taus, qtt_hat = NA_real_)
    )

    results[[b]] <- data.frame(
      b        = b,
      tau      = taus,
      true_qtt = true_qtt,
      ipw_qtt  = ipw_res$qtt_hat,
      uw_qtt   = uw_res$qtt_hat,
      qd_qtt   = qd_res$qtt_hat
    )
  }

  do.call(rbind, results)
}

#==============================================================================
# RUN SIMULATIONS
#==============================================================================

cat("Running Monte Carlo simulations (B =", B, ") ...\n")
cat("Designs:", paste(designs, collapse = ", "),
    "| Sample sizes:", paste(ns, collapse = ", "), "\n")

all_results <- list()

for (des in designs) {
  for (n in ns) {
    cat("  Design", des, "| n =", n, "...\n")
    mc_res <- run_mc(n = n, design = des, B = B, taus = taus)
    mc_res$n      <- n
    mc_res$design <- des
    all_results[[paste0("d", des, "_n", n)]] <- mc_res
  }
}

results_full <- do.call(rbind, all_results)
saveRDS(results_full, file.path(out_dir, "sim_results.rds"))
cat("Results saved to:", file.path(out_dir, "sim_results.rds"), "\n")

#==============================================================================
# SUMMARY TABLE
#==============================================================================

# For each (design, n, tau): bias, rmse, coverage (using bootstrap SE proxy)
# Note: Coverage requires SE estimates. As a first pass, report bias and RMSE only.
# Coverage via nonparametric bootstrap is left for a follow-up (requires bootstrap loop).

summary_tbl <- results_full |>
  group_by(design, n, tau) |>
  summarise(
    bias_ipw  = mean(ipw_qtt - true_qtt, na.rm = TRUE),
    rmse_ipw  = sqrt(mean((ipw_qtt - true_qtt)^2, na.rm = TRUE)),
    bias_uw   = mean(uw_qtt  - true_qtt, na.rm = TRUE),
    rmse_uw   = sqrt(mean((uw_qtt  - true_qtt)^2, na.rm = TRUE)),
    bias_qd   = mean(qd_qtt  - true_qtt, na.rm = TRUE),
    rmse_qd   = sqrt(mean((qd_qtt  - true_qtt)^2, na.rm = TRUE)),
    n_valid   = sum(!is.na(ipw_qtt)),
    .groups   = "drop"
  )

print(summary_tbl, n = Inf)
saveRDS(summary_tbl, file.path(out_dir, "summary_table.rds"))

# LaTeX table (Design 1 only for main output)
tbl_d1 <- summary_tbl |>
  filter(design == 1) |>
  select(n, tau, bias_ipw, rmse_ipw, bias_uw, rmse_uw) |>
  mutate(
    n        = as.character(n),
    tau      = sprintf("%.2f", tau),
    bias_ipw = sprintf("%.3f", bias_ipw),
    rmse_ipw = sprintf("%.3f", rmse_ipw),
    bias_uw  = sprintf("%.3f", bias_uw),
    rmse_uw  = sprintf("%.3f", rmse_uw)
  )

tbl_latex <- xtable::xtable(
  tbl_d1,
  caption = "Simulation results: IPW-DDiD-RIF vs. unweighted DDiD-RIF on Kim--Wooldridge DGP (Design 1, DDID satisfied).",
  label   = "tab:kw_sim",
  align   = "lrr|rr|rr"
)
print(tbl_latex,
      file             = file.path(out_dir, "table_sim.tex"),
      include.rownames = FALSE,
      booktabs         = TRUE,
      caption.placement = "top")
cat("LaTeX table saved to:", file.path(out_dir, "table_sim.tex"), "\n")

#==============================================================================
# FIGURE: QTT estimates vs. truth (Design 1, n = 500)
#==============================================================================

primary_blue  <- "#012169"
primary_gold  <- "#f2a900"
accent_gray   <- "#525252"
positive_green <- "#15803d"

plot_dat <- results_full |>
  filter(design == 1, n == 500) |>
  group_by(tau) |>
  summarise(
    mean_ipw = mean(ipw_qtt, na.rm = TRUE),
    lo_ipw   = quantile(ipw_qtt, 0.10, na.rm = TRUE),
    hi_ipw   = quantile(ipw_qtt, 0.90, na.rm = TRUE),
    mean_uw  = mean(uw_qtt, na.rm = TRUE),
    true_qtt = first(true_qtt),
    .groups  = "drop"
  )

# Fine-grained tau grid for truth
tau_grid <- seq(0.05, 0.95, by = 0.01)
truth_line <- data.frame(tau = tau_grid, qtt = oracle_qtt_kw(tau_grid))

fig <- ggplot(plot_dat, aes(x = tau)) +
  geom_ribbon(aes(ymin = lo_ipw, ymax = hi_ipw),
              fill = primary_blue, alpha = 0.15) +
  geom_line(aes(y = mean_ipw, color = "IPW-DDiD-RIF"), linewidth = 1) +
  geom_line(aes(y = mean_uw, color = "Unweighted DDiD-RIF"),
            linewidth = 0.8, linetype = "dashed") +
  geom_line(data = truth_line, aes(x = tau, y = qtt, color = "True QTT"),
            linewidth = 1, linetype = "dotted") +
  scale_color_manual(
    values = c("IPW-DDiD-RIF" = primary_blue,
               "Unweighted DDiD-RIF" = accent_gray,
               "True QTT" = positive_green),
    name = NULL
  ) +
  scale_x_continuous(breaks = c(0.1, 0.25, 0.5, 0.75, 0.9),
                     labels = c("0.10", "0.25", "0.50", "0.75", "0.90")) +
  labs(
    x = "Quantile level \u03c4",
    y = "QTT estimate",
    title = "IPW-DDiD-RIF vs. truth: Kim & Wooldridge DGP (Design 1, n = 500)",
    subtitle = sprintf("Shaded band = 10th--90th percentile across %d MC replications", B)
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title   = element_text(face = "bold", color = primary_blue),
    legend.position = "bottom",
    panel.grid.minor = element_blank()
  )

ggsave(
  filename = file.path(fig_dir, "kw_dgp_qtt_d1_n500.pdf"),
  plot     = fig,
  width    = 10, height = 5,
  bg       = "transparent"
)
ggsave(
  filename = file.path(fig_dir, "kw_dgp_qtt_d1_n500.eps"),
  plot     = fig,
  width    = 10, height = 5,
  device   = cairo_ps,
  bg       = "transparent"
)
cat("Figure saved to:", file.path(fig_dir, "kw_dgp_qtt_d1_n500.pdf"), "\n")

cat("\nDone.\n")
