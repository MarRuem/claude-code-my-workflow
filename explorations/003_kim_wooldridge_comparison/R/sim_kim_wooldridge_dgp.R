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
#   - Figures/kw_dgp_qtt_d1_n500.pdf  (Figure: QTT estimates vs truth)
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
taus      <- seq(0.1, 0.9, by = 0.1)  # deciles; matches K&W Table 2 oracle values
designs   <- c(1, 2)
conf_level <- 0.95
z_crit    <- qnorm((1 + conf_level) / 2)

# ── Flags ─────────────────────────────────────────────────────────────────────
RUN_DIAGNOSTICS <- TRUE   # Set FALSE to skip weight diagnostics

# ── Color palette (production; matches sim_bias_rmse.R) ───────────────────────
col_dark <- "#32414B"
col_red  <- "#CE8F89"

#==============================================================================
# DGP FUNCTIONS
#==============================================================================

#' Kim & Wooldridge histogram DGP
#'
#' Generates one sample from the histogram-density DGP.
#' Bin probabilities are chosen so Design 1 satisfies DDID exactly.
#'
#' @param n       sample size
#' @param design  1 (DDID holds) or 2 (DDID violated)
#' @param p_treat_fn  function(x) returning P(D=1|X=x). Default: K&W linear.
#' @return data.frame with columns: y_obs, treat, time, x
generate_kw_dgp <- function(n, design, p_treat_fn = NULL, s = 0.5) {
  x <- runif(n)

  # Treatment probability depends on x
  if (is.null(p_treat_fn)) {
    # Default: K&W Section 4.2 — mild confounding
    p_treat <- 0.5 + 0.1 * x
  } else {
    p_treat <- p_treat_fn(x)
  }
  d <- rbinom(n, 1, p_treat)

  # Period assignment: 50/50 split
  t <- rbinom(n, 1, 0.5)

  # Bin probabilities f(y|x,d,t) from K&W Table 1 (p. 410)
  # Bins: [0,1), [1,2), [2,3]. Each bin has unit length so density = probability.
  # Initialize vectors
  p_bin1 <- numeric(n)  # P(y in [0,1))
  p_bin2 <- numeric(n)  # P(y in [1,2))
  p_bin3 <- numeric(n)  # P(y in [2,3])

  # --- Treated group (d=1) — same for both designs ---
  idx_10 <- which(d == 1 & t == 0)  # d=1, t=0
  idx_11 <- which(d == 1 & t == 1)  # d=1, t=1

  p_bin1[idx_10] <- 0.2 + 0.05 * x[idx_10]
  p_bin2[idx_10] <- 0.55 - 0.1 * x[idx_10]
  p_bin3[idx_10] <- 0.25 + 0.05 * x[idx_10]

  # Treated post: no x-dependence (structural treatment effect)
  p_bin1[idx_11] <- 0
  p_bin2[idx_11] <- 0.2
  p_bin3[idx_11] <- 0.8

  # --- Control group (d=0) — differs by design ---
  idx_00 <- which(d == 0 & t == 0)  # d=0, t=0
  idx_01 <- which(d == 0 & t == 1)  # d=0, t=1

  if (design == 1) {
    # Design 1: DDID satisfied
    p_bin1[idx_00] <- 0.3 + 0.05 * x[idx_00]
    p_bin2[idx_00] <- 0.4 - 0.1 * x[idx_00]
    p_bin3[idx_00] <- 0.3 + 0.05 * x[idx_00]

    p_bin1[idx_01] <- 0.25
    p_bin2[idx_01] <- 0.4 - 0.1 * x[idx_01]
    p_bin3[idx_01] <- 0.35 + 0.1 * x[idx_01]
  } else {
    # Design 2: DDID violated (s controls violation magnitude, 0 < s <= 0.5)
    p_bin1[idx_00] <- 0.2 + 0.05 * x[idx_00]
    p_bin2[idx_00] <- 0.6 - 0.1 * x[idx_00]
    p_bin3[idx_00] <- 0.2 + 0.05 * x[idx_00]

    p_bin1[idx_01] <- 0.25 + 0.5 * s
    p_bin2[idx_01] <- 0.5 - s
    p_bin3[idx_01] <- 0.25 + 0.5 * s
  }

  # Draw bin membership and uniform within bin
  bin <- sapply(seq_len(n), function(i) {
    sample(1:3, 1, prob = c(p_bin1[i], p_bin2[i], p_bin3[i]))
  })
  u <- runif(n)
  y <- bin - 1 + u   # uniform within [bin-1, bin)

  data.frame(y_obs = y, treat = d, time = t, x = x)
}

#' Oracle QTT for the Kim & Wooldridge DGP (Design 1)
#'
#' The true QTT is NOT constant — it varies by quantile because the treatment
#' is a structural change in distribution, not a location shift.
#' Computed by inverting the counterfactual and status quo CDFs for d=1,t=1.
#'
#' K&W report true QTTs at 10th–90th percentiles:
#' 0.83333, 0.9, 0.825, 0.75, 0.675, 0.6, 0.48214, 0.32143, 0.16071
#'
#' Status quo CDF for (d=1,t=1): F(y) = 0*I(0<=y<1) + 0.2*min(y-1,1)*I(1<=y<2) + ...
#'   i.e., F(y) = 0 for y in [0,1), 0.2*(y-1) for y in [1,2), 0.2+0.8*(y-2) for y in [2,3]
#'
#' Counterfactual CDF: must integrate the (d=1,t=1) counterfactual density over x.
#' Under DDID, F_{Y^0|11}(y) = E_x[p11(x)/p11 * {F_{y|x,10}(y) + F_{y|x,01}(y) - F_{y|x,00}(y)}]
#' For the unconditional case (integrating over x ~ U[0,1] conditional on d=1):
#' p11(x) = 0.5 + 0.1x, p11 = E[p11(x)] = 0.55
oracle_qtt_kw <- function(tau, design = 1) {
  if (design != 1) {
    warning("Oracle QTT only defined for Design 1 (DDID satisfied)")
    return(rep(NA, length(tau)))
  }

  # Status quo quantile function for (d=1, t=1): F(y) is piecewise linear
  # F(y) = 0 for y in [0,1), 0.2*(y-1) for y in [1,2), 0.2 + 0.8*(y-2) for y in [2,3]
  # Inverse: Q(tau) = 1 + tau/0.2 for tau in [0, 0.2), 2 + (tau-0.2)/0.8 for tau in [0.2, 1]
  q_status_quo <- function(tau) {
    ifelse(tau < 0.2, 1 + tau / 0.2, 2 + (tau - 0.2) / 0.8)
  }

  # Counterfactual CDF for (d=1, t=1) under DDID (Design 1)
  # F_{Y^0|11}(y) = E_x[ (p11(x)/p11) * {F_{10}(y|x) + F_{01}(y|x) - F_{00}(y|x)} ]
  # where p11(x) = 0.5 + 0.1x, p11 = 0.55, x ~ U[0,1] | d=1
  #
  # Conditional CDFs (piecewise linear in y for each (d,t,x)):
  # F_{10}(y|x) for d=1,t=0: bins (0.2+0.05x, 0.55-0.1x, 0.25+0.05x)
  # F_{01}(y|x) for d=0,t=1: bins (0.25, 0.4-0.1x, 0.35+0.1x)
  # F_{00}(y|x) for d=0,t=0: bins (0.3+0.05x, 0.4-0.1x, 0.3+0.05x)
  #
  # Numerically integrate over x to get counterfactual CDF
  cf_cdf <- function(y) {
    # Integrate over x ~ U[0,1] weighted by p11(x)/p11
    # Note: we need E_x[w(x) * g(y,x)] where w(x) = p11(x)/p11 and
    # the expectation is over x|d=1, i.e., f(x|d=1) prop to p11(x)
    # So E_{x|d=1}[g(y,x)] = E_x[p11(x)/p11 * g(y,x)] when x ~ U[0,1]
    # This simplifies to: (1/p11) * integral_0^1 p11(x) * g(y,x) dx
    # where g(y,x) = F_{10}(y|x) + F_{01}(y|x) - F_{00}(y|x)

    integrand <- function(x) {
      # CDF for each cell (piecewise linear, bins have unit width)
      cdf_cell <- function(y_val, p1, p2, p3) {
        ifelse(y_val < 0, 0,
        ifelse(y_val < 1, p1 * y_val,
        ifelse(y_val < 2, p1 + p2 * (y_val - 1),
        ifelse(y_val < 3, p1 + p2 + p3 * (y_val - 2), 1))))
      }
      F10 <- cdf_cell(y, 0.2 + 0.05*x, 0.55 - 0.1*x, 0.25 + 0.05*x)
      F01 <- cdf_cell(y, 0.25, 0.4 - 0.1*x, 0.35 + 0.1*x)
      F00 <- cdf_cell(y, 0.3 + 0.05*x, 0.4 - 0.1*x, 0.3 + 0.05*x)

      w <- (0.5 + 0.1*x) / 0.55
      w * (F10 + F01 - F00)
    }
    integrate(integrand, 0, 1)$value
  }

  # Invert counterfactual CDF numerically to get counterfactual quantile
  q_cf <- function(tau) {
    # Search for y such that cf_cdf(y) = tau
    uniroot(function(y) cf_cdf(y) - tau, interval = c(0, 3), tol = 1e-8)$root
  }

  # QTT(tau) = Q_{status_quo}(tau) - Q_{counterfactual}(tau)
  sapply(tau, function(t) q_status_quo(t) - q_cf(t))
}

#==============================================================================
# SHARED: MULTINOMIAL LOGIT + OMEGA COMPUTATION
#==============================================================================

#' Estimate propensity scores and compute omega weights
#'
#' Implements the estimator from v4 Appendix B (p. 63):
#'   ω̂_0(x) = 1/p̂_0
#'   ω̂_j(x) = p̂_0(x)/p̂_j(x) · 1/p̂_0   for j = 1, 2, 3
#'
#' where p̂_j(x) are from multinomial logit with cell 0 (treated post) as base.
#'
#' @param data  data.frame with columns: y_obs, treat, time, x, cell, cell_f
#' @return list(omega, probs, p0_hat, converged, min_cell_size, n_clipped)
estimate_omega <- function(data) {
  n <- nrow(data)

  # Check cell sizes
  cell_sizes <- table(data$cell)
  min_cell <- min(cell_sizes)

  # Multinomial logit with cell 0 as base (reference = treated post)
  mnl_fit <- nnet::multinom(cell_f ~ 1 + x, data = data, trace = FALSE,
                            maxit = 300)

  # Check convergence
  converged <- mnl_fit$convergence == 0

  # Predicted probabilities p̂_j(x) for each observation
  probs <- predict(mnl_fit, type = "probs")
  colnames(probs) <- paste0("p", 0:3)

  # Marginal probability of cell 0: p̂_0 = mean(p̂_0(x))
  p0_hat <- mean(probs[, "p0"])

  # Omega weights per v4 p. 63:
  #   ω̂_0(x) = 1/p̂_0
  #   ω̂_j(x) = p̂_0(x)/p̂_j(x) · 1/p̂_0   for j = 1,2,3
  p0_x  <- probs[, "p0"]
  omega <- numeric(n)

  # Cell 0 (treated post): ω̂_0 = 1/p̂_0
  omega[data$cell == 0] <- 1 / p0_hat

  # Cells 1–3: ω̂_j(x) = p̂_0(x) / p̂_j(x) · 1/p̂_0
  for (j in 1:3) {
    idx_j <- which(data$cell == j)
    pj_x  <- probs[idx_j, paste0("p", j)]
    omega[idx_j] <- (p0_x[idx_j] / pj_x) / p0_hat
  }

  # Clip extreme weights (numerical stability)
  omega_raw <- omega
  omega[is.na(omega) | is.infinite(omega)] <- 1 / p0_hat
  omega <- pmin(omega, 50)
  omega <- pmax(omega, 1 / 50)
  n_clipped <- sum(omega != omega_raw)

  list(omega = omega, probs = probs, p0_hat = p0_hat,
       converged = converged, min_cell_size = min_cell,
       n_clipped = n_clipped)
}

#' Add cell membership columns to data
add_cell_columns <- function(data) {
  data |>
    mutate(
      cell = case_when(
        treat == 1 & time == 1 ~ 0L,   # treated post (reference)
        treat == 0 & time == 0 ~ 1L,   # control pre
        treat == 0 & time == 1 ~ 2L,   # control post
        treat == 1 & time == 0 ~ 3L,   # treated pre
        TRUE ~ NA_integer_
      ),
      cell_f = factor(cell, levels = 0:3)
    )
}

#==============================================================================
# IPW-DDiD-RIF ESTIMATOR
#==============================================================================

#' IPW-DDiD-RIF estimator with multinomial logit first stage
#'
#' Procedure per v4 Appendix B (p. 63):
#'   1. Estimate ω̂_j(x) via multinomial logit (see estimate_omega)
#'   2. For each τ:
#'      a. q̂ = quantile(Y | D=1, T=1, τ)       [unweighted, per p. 63 fn]
#'      b. f̂ = kernel density of Y|D=1,T=1 at q̂ [unweighted, per p. 63]
#'      c. Run WLS: I(Y ≤ q̂) ~ 1 + D + Tt + D:Tt with weights ω̂_j(x_i)
#'         → interaction coefficient = γ̂_τ^DR
#'      d. QTT̂_τ = -γ̂_τ^DR / f̂
#'
#' @param data  data.frame with columns: y_obs, treat, time, x
#' @param taus  quantile levels in (0,1)
#' @return data.frame: tau, qtt_hat, gamma_hat, f_hat, q_hat
ipw_ddid_rif <- function(data, taus) {

  data <- add_cell_columns(data)
  om   <- estimate_omega(data)

  if (!om$converged) {
    return(data.frame(tau = taus, qtt_hat = NA_real_,
                      gamma_hat = NA_real_, f_hat = NA_real_,
                      q_hat = NA_real_))
  }

  omega <- om$omega
  y     <- data$y_obs
  D     <- data$treat
  Tt    <- data$time

  # Quantile and density from unweighted (D=1, T=1) subsample
  # (v4 p. 63: "does not need to be adjusted since it exclusively concerns
  #  the distribution of the treated in the post-treatment period")
  idx_11 <- which(D == 1 & Tt == 1)
  d11    <- y[idx_11]
  bw_11  <- compute_bw(d11)

  n_tau     <- length(taus)
  qtt_hat   <- numeric(n_tau)
  gamma_hat <- numeric(n_tau)
  f_hat     <- numeric(n_tau)
  q_hat     <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    q <- as.numeric(quantile(d11, probs = taus[j]))
    f <- estimate_density(d11, q, bw = bw_11)
    if (f < 1e-8) f <- 1e-8

    # WLS: I(Y ≤ q̂) ~ 1 + D + Tt + D:Tt, weights = ω̂_j(x_i)
    # The D:Tt coefficient is γ̂_τ^DR
    ind_leq <- as.numeric(y <= q)
    wls_fit <- lm(ind_leq ~ 1 + D + Tt + D:Tt, weights = omega)
    gamma   <- coef(wls_fit)["D:Tt"]

    gamma_hat[j] <- gamma
    qtt_hat[j]   <- -gamma / f
    q_hat[j]     <- q
    f_hat[j]     <- f
  }

  data.frame(tau = taus, qtt_hat = qtt_hat, gamma_hat = gamma_hat,
             f_hat = f_hat, q_hat = q_hat)
}

#==============================================================================
# QDiD-RIF WITH REWEIGHTING
#==============================================================================

#' QDiD-RIF with IPW reweighting
#'
#' Per v4 Appendix B: compute weighted quantiles in each cell using ω̂_j(x),
#' then take DiD of those quantiles.
#' Cell 0 (treated post) uses unweighted quantile (no reweighting needed,
#' since ω̂_0 = 1/p̂_0 is constant and does not change the quantile).
#'
#' @param data  data.frame with columns: y_obs, treat, time, x
#' @param taus  quantile levels in (0,1)
#' @return data.frame: tau, qtt_hat
qdid_rif_ipw <- function(data, taus) {

  data <- add_cell_columns(data)
  om   <- estimate_omega(data)

  if (!om$converged) {
    return(data.frame(tau = taus, qtt_hat = NA_real_))
  }

  omega <- om$omega
  y     <- data$y_obs
  cells <- data$cell
  n_tau <- length(taus)
  qtt_hat <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    # Weighted quantile function
    wq <- function(cell_id) {
      idx <- which(cells == cell_id)
      if (length(idx) < 2) return(NA_real_)
      w   <- omega[idx]
      yi  <- y[idx]
      ord <- order(yi)
      yi_s <- yi[ord]
      w_s  <- w[ord]
      sw   <- sum(w_s)
      if (sw < 1e-10) return(NA_real_)
      cum_w <- cumsum(w_s) / sw
      k <- which(cum_w >= taus[j])[1]
      if (is.na(k)) k <- length(yi_s)
      yi_s[k]
    }

    q11 <- wq(0); q10 <- wq(3); q01 <- wq(2); q00 <- wq(1)
    if (any(is.na(c(q11, q10, q01, q00)))) {
      qtt_hat[j] <- NA_real_
    } else {
      qtt_hat[j] <- (q11 - q10) - (q01 - q00)
    }
  }

  data.frame(tau = taus, qtt_hat = qtt_hat)
}

#==============================================================================
# WEIGHT DIAGNOSTICS (Step 1 of plan)
#==============================================================================

#' Diagnose omega weights under mild vs strong confounding
#'
#' Prints summary statistics to confirm Bug 1 is expected behavior:
#' with K&W's mild confounding, weights are near 1; with strong
#' confounding, weights diverge meaningfully.
diagnose_weights <- function() {
  cat("\n", strrep("=", 70), "\n")
  cat("WEIGHT DIAGNOSTICS — Bug 1 Investigation\n")
  cat(strrep("=", 70), "\n")

  set.seed(42)

  # ── A. K&W DGP: mild confounding ──────────────────────────────────────────
  cat("\n--- A. K&W DGP (P(D=1|X) = 0.5 + 0.1X, range [0.50, 0.60]) ---\n")
  dat_mild <- generate_kw_dgp(1000, design = 1)
  dat_mild <- add_cell_columns(dat_mild)
  om_mild  <- estimate_omega(dat_mild)

  cat("  Omega summary (cells 1-3, excluding reference cell 0):\n")
  idx_not0 <- which(dat_mild$cell != 0)
  print(summary(om_mild$omega[idx_not0]))
  cat(sprintf("  SD(omega): %.4f\n", sd(om_mild$omega[idx_not0])))
  cat(sprintf("  Converged: %s | Min cell: %d | Clipped: %d\n",
              om_mild$converged, om_mild$min_cell_size, om_mild$n_clipped))

  # Compare weighted vs unweighted cell means for tau=0.50
  y <- dat_mild$y_obs
  q50 <- as.numeric(quantile(y[dat_mild$treat == 1 & dat_mild$time == 1], 0.50))
  ind <- as.numeric(y <= q50)
  cells <- dat_mild$cell
  omega <- om_mild$omega

  cat("\n  Cell means of I(Y <= q_0.50) — weighted vs unweighted:\n")
  for (cc in 0:3) {
    idx_cc <- which(cells == cc)
    uw <- mean(ind[idx_cc])
    wt <- sum(omega[idx_cc] * ind[idx_cc]) / sum(omega[idx_cc])
    cat(sprintf("    Cell %d (n=%3d): unweighted=%.4f  weighted=%.4f  diff=%.4f\n",
                cc, length(idx_cc), uw, wt, wt - uw))
  }

  # ── B. Strong confounding ────────────────────────────────────────────────
  cat("\n--- B. Strong confounding (P(D=1|X) = logistic(3X-1.5), range ~[0.18, 0.82]) ---\n")
  strong_fn <- function(x) plogis(3 * x - 1.5)
  dat_strong <- generate_kw_dgp(1000, design = 1, p_treat_fn = strong_fn)
  dat_strong <- add_cell_columns(dat_strong)
  om_strong  <- estimate_omega(dat_strong)

  idx_not0_s <- which(dat_strong$cell != 0)
  cat("  Omega summary (cells 1-3):\n")
  print(summary(om_strong$omega[idx_not0_s]))
  cat(sprintf("  SD(omega): %.4f\n", sd(om_strong$omega[idx_not0_s])))
  cat(sprintf("  Converged: %s | Min cell: %d | Clipped: %d\n",
              om_strong$converged, om_strong$min_cell_size, om_strong$n_clipped))

  y_s <- dat_strong$y_obs
  q50_s <- as.numeric(quantile(y_s[dat_strong$treat == 1 & dat_strong$time == 1], 0.50))
  ind_s <- as.numeric(y_s <= q50_s)
  cells_s <- dat_strong$cell
  omega_s <- om_strong$omega

  cat("\n  Cell means of I(Y <= q_0.50) — weighted vs unweighted:\n")
  for (cc in 0:3) {
    idx_cc <- which(cells_s == cc)
    uw <- mean(ind_s[idx_cc])
    wt <- sum(omega_s[idx_cc] * ind_s[idx_cc]) / sum(omega_s[idx_cc])
    cat(sprintf("    Cell %d (n=%3d): unweighted=%.4f  weighted=%.4f  diff=%.4f\n",
                cc, length(idx_cc), uw, wt, wt - uw))
  }

  # ── C. Verdict ──────────────────────────────────────────────────────────
  sd_mild   <- sd(om_mild$omega[idx_not0])
  sd_strong <- sd(om_strong$omega[idx_not0_s])
  cat("\n--- Verdict ---\n")
  cat(sprintf("  SD(omega) ratio strong/mild: %.1f\n", sd_strong / sd_mild))
  if (sd_strong / sd_mild > 2.0) {
    cat("  CONFIRMED: Bug 1 is expected behavior.\n")
    cat("  K&W DGP has near-trivial confounding => weights ~1 => IPW ~= unweighted.\n")
    cat(sprintf("  Mild SD(omega)=%.3f vs strong SD(omega)=%.3f (%.1fx larger).\n",
                sd_mild, sd_strong, sd_strong / sd_mild))
  } else {
    cat("  UNEXPECTED: Weights similar under both confounding regimes.\n")
  }
  cat(strrep("=", 70), "\n\n")

  # Restore seed for MC
  set.seed(20260404)
}

#==============================================================================
# MONTE CARLO LOOP
#==============================================================================

run_mc <- function(n, design, B, taus) {
  true_qtt <- oracle_qtt_kw(taus, design = design)
  results  <- vector("list", B)
  na_log   <- list()

  for (b in seq_len(B)) {
    dat <- generate_kw_dgp(n, design)

    # 1. IPW-DDiD-RIF
    ipw_res <- tryCatch(
      {
        res <- ipw_ddid_rif(dat, taus)
        if (all(is.na(res$qtt_hat))) {
          na_log[[length(na_log) + 1]] <- list(b = b, estimator = "ipw",
                                                reason = "convergence")
        }
        res
      },
      error = function(e) {
        na_log[[length(na_log) + 1]] <<- list(b = b, estimator = "ipw",
                                               reason = paste("error:", e$message))
        data.frame(tau = taus, qtt_hat = NA_real_, gamma_hat = NA_real_,
                   f_hat = NA_real_, q_hat = NA_real_)
      }
    )

    # 2. Unweighted DDiD-RIF
    uw_res <- tryCatch(
      ddid_rif(dat, taus),
      error = function(e) {
        na_log[[length(na_log) + 1]] <<- list(b = b, estimator = "uw",
                                               reason = paste("error:", e$message))
        data.frame(tau = taus, qtt_hat = NA_real_)
      }
    )

    # 3. QDiD-RIF with IPW
    qd_res <- tryCatch(
      {
        res <- qdid_rif_ipw(dat, taus)
        if (all(is.na(res$qtt_hat))) {
          na_log[[length(na_log) + 1]] <- list(b = b, estimator = "qdid_ipw",
                                                reason = "convergence")
        }
        res
      },
      error = function(e) {
        na_log[[length(na_log) + 1]] <<- list(b = b, estimator = "qdid_ipw",
                                               reason = paste("error:", e$message))
        data.frame(tau = taus, qtt_hat = NA_real_)
      }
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

  # Print NA summary
  if (length(na_log) > 0) {
    na_df <- do.call(rbind, lapply(na_log, as.data.frame,
                                   stringsAsFactors = FALSE))
    cat(sprintf("    NA summary: %d failures across %d reps\n",
                nrow(na_df), B))
    reason_tbl <- table(na_df$reason)
    for (r in names(reason_tbl)) {
      cat(sprintf("      %s: %d\n", r, reason_tbl[r]))
    }
  }

  do.call(rbind, results)
}

#==============================================================================
# RUN DIAGNOSTICS (Step 1)
#==============================================================================

if (RUN_DIAGNOSTICS) {
  diagnose_weights()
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

summary_tbl <- results_full |>
  group_by(design, n, tau) |>
  summarise(
    bias_ipw  = mean(ipw_qtt - true_qtt, na.rm = TRUE),
    rmse_ipw  = sqrt(mean((ipw_qtt - true_qtt)^2, na.rm = TRUE)),
    bias_uw   = mean(uw_qtt  - true_qtt, na.rm = TRUE),
    rmse_uw   = sqrt(mean((uw_qtt  - true_qtt)^2, na.rm = TRUE)),
    bias_qd   = mean(qd_qtt  - true_qtt, na.rm = TRUE),
    rmse_qd   = sqrt(mean((qd_qtt  - true_qtt)^2, na.rm = TRUE)),
    n_valid_ipw = sum(!is.na(ipw_qtt)),
    n_valid_uw  = sum(!is.na(uw_qtt)),
    n_valid_qd  = sum(!is.na(qd_qtt)),
    .groups   = "drop"
  )

print(summary_tbl, n = Inf)
saveRDS(summary_tbl, file.path(out_dir, "summary_table.rds"))

# LaTeX table (Design 1 only for main output)
tbl_d1 <- summary_tbl |>
  filter(design == 1) |>
  select(n, tau, bias_ipw, rmse_ipw, bias_uw, rmse_uw, bias_qd, rmse_qd,
         n_valid_ipw) |>
  mutate(
    n          = as.character(n),
    tau        = sprintf("%.2f", tau),
    bias_ipw   = sprintf("%.3f", bias_ipw),
    rmse_ipw   = sprintf("%.3f", rmse_ipw),
    bias_uw    = sprintf("%.3f", bias_uw),
    rmse_uw    = sprintf("%.3f", rmse_uw),
    bias_qd    = sprintf("%.3f", bias_qd),
    rmse_qd    = sprintf("%.3f", rmse_qd),
    n_valid_ipw = as.character(n_valid_ipw)
  )

tbl_latex <- xtable::xtable(
  tbl_d1,
  caption = "Simulation results: IPW-DDiD-RIF vs.\\ unweighted DDiD-RIF vs.\\ QDiD-RIF (IPW) on Kim--Wooldridge DGP (Design 1, DDID satisfied).",
  label   = "tab:kw_sim",
  align   = "lrr|rr|rr|rr|r"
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

plot_dat <- results_full |>
  filter(design == 1, n == 500) |>
  group_by(tau) |>
  summarise(
    mean_ipw = mean(ipw_qtt, na.rm = TRUE),
    lo_ipw   = quantile(ipw_qtt, 0.10, na.rm = TRUE),
    hi_ipw   = quantile(ipw_qtt, 0.90, na.rm = TRUE),
    mean_uw  = mean(uw_qtt, na.rm = TRUE),
    mean_qd  = mean(qd_qtt, na.rm = TRUE),
    true_qtt = first(true_qtt),
    .groups  = "drop"
  )

fig <- ggplot(plot_dat, aes(x = tau)) +
  geom_ribbon(aes(ymin = lo_ipw, ymax = hi_ipw),
              fill = col_dark, alpha = 0.15) +
  geom_line(aes(y = mean_ipw, color = "IPW-DDiD-RIF", linetype = "IPW-DDiD-RIF"),
            linewidth = 0.8) +
  geom_point(aes(y = mean_ipw), color = col_dark, size = 2) +
  geom_line(aes(y = mean_uw, color = "DDiD-RIF (unweighted)", linetype = "DDiD-RIF (unweighted)"),
            linewidth = 0.8) +
  geom_point(aes(y = mean_uw), color = col_dark, size = 1.5, shape = 2) +
  geom_line(aes(y = mean_qd, color = "QDiD-RIF (IPW)", linetype = "QDiD-RIF (IPW)"),
            linewidth = 0.8) +
  geom_point(aes(y = mean_qd), color = col_dark, size = 1.5, shape = 4) +
  geom_line(aes(y = true_qtt, color = "True QTT", linetype = "True QTT"),
            linewidth = 0.8) +
  geom_point(aes(y = true_qtt), color = col_red, size = 1.5, shape = 17) +
  scale_color_manual(
    values = c("IPW-DDiD-RIF" = col_dark,
               "DDiD-RIF (unweighted)" = col_dark,
               "QDiD-RIF (IPW)" = col_dark,
               "True QTT" = col_red),
    name = NULL
  ) +
  scale_linetype_manual(
    values = c("IPW-DDiD-RIF" = "solid",
               "DDiD-RIF (unweighted)" = "dashed",
               "QDiD-RIF (IPW)" = "dotdash",
               "True QTT" = "solid"),
    name = NULL
  ) +
  scale_x_continuous(breaks = taus[taus %in% c(0.1, 0.25, 0.5, 0.75, 0.9)]) +
  annotate("text", x = min(plot_dat$tau), y = max(plot_dat$hi_ipw, na.rm = TRUE) + 0.05,
           label = "Design 1 (DDID satisfied), n = 500",
           hjust = 0, size = 5.5) +
  labs(x = "", y = "", color = NULL, linetype = NULL) +
  theme_diss() +
  theme(
    panel.grid.minor.x = element_line(color = "grey90"),
    panel.grid.major.y = element_line(color = "grey90"),
    legend.position = "bottom"
  )

ggsave(
  filename = file.path(fig_dir, "kw_dgp_qtt_d1_n500.pdf"),
  plot     = fig,
  width    = 8, height = 5.5
)
ggsave(
  filename = file.path(fig_dir, "kw_dgp_qtt_d1_n500.eps"),
  plot     = fig,
  width    = 8, height = 5.5,
  device   = cairo_ps
)
cat("Figure saved to:", file.path(fig_dir, "kw_dgp_qtt_d1_n500.pdf"), "\n")

cat("\nDone.\n")
