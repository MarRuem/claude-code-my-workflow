###############################################################################
# 02_estimators.R — DDiD-RIF, QDiD-RIF, and Pooled RIF Estimators
# Status: Production (in paper since v4)
#
# All estimators take a data.frame with (y_obs, treat, time) and a vector of
# quantile levels taus in (0,1).
#
# Performance: Uses cell-mean DiD (equivalent to OLS interaction in saturated
# 2x2 model) instead of lm(). Bandwidth is computed once per subsample.
###############################################################################

#' DDiD-RIF estimator (Distribution-DiD via RIF)
#'
#' For each tau:
#'   1. q_hat = quantile(y | D=1, T=1, tau)
#'   2. f_hat = kernel density of y|D=1,T=1 at q_hat
#'   3. gamma_hat = DiD of cell means of I(y <= q_hat)
#'   4. QTT_hat = -gamma_hat / f_hat
#'
#' @param data  data.frame with columns y_obs, treat, time
#' @param taus  quantile levels in (0,1), e.g. seq(0.10, 0.90, by = 0.05)
#' @return data.frame with columns: tau, qtt_hat, q_hat, f_hat, gamma_hat
ddid_rif <- function(data, taus) {
  y  <- data$y_obs
  D  <- data$treat
  Tt <- data$time

  # Pre-compute cell indices (once)
  idx_11 <- which(D == 1 & Tt == 1)
  idx_10 <- which(D == 1 & Tt == 0)
  idx_01 <- which(D == 0 & Tt == 1)
  idx_00 <- which(D == 0 & Tt == 0)

  d11 <- y[idx_11]

  # Pre-compute bandwidth once for the (1,1) cell
  bw_11 <- compute_bw(d11)

  n_tau <- length(taus)
  out_qtt   <- numeric(n_tau)
  out_q     <- numeric(n_tau)
  out_f     <- numeric(n_tau)
  out_gamma <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    q_hat <- as.numeric(quantile(d11, probs = taus[j]))
    f_hat <- estimate_density(d11, q_hat, bw = bw_11)

    # DiD of cell means of I(y <= q_hat)
    # Equivalent to OLS interaction coef in saturated lm(ind ~ D * T)
    gamma_hat <- (mean(y[idx_11] <= q_hat) - mean(y[idx_10] <= q_hat)) -
                 (mean(y[idx_01] <= q_hat) - mean(y[idx_00] <= q_hat))

    out_q[j]     <- q_hat
    out_f[j]     <- f_hat
    out_gamma[j] <- gamma_hat
    out_qtt[j]   <- -gamma_hat / f_hat
  }

  data.frame(
    tau       = taus,
    qtt_hat   = out_qtt,
    q_hat     = out_q,
    f_hat     = out_f,
    gamma_hat = out_gamma
  )
}

#' Fast DDiD-RIF on raw vectors (avoids data.frame overhead in inner loops)
#'
#' @param y     numeric vector of outcomes
#' @param D     numeric vector of treatment indicators
#' @param Tt    numeric vector of time indicators
#' @param taus  quantile levels
#' @param bw_11 pre-computed bandwidth for (1,1) cell (if NULL, computed)
#' @return numeric vector of QTT estimates
ddid_rif_fast <- function(y, D, Tt, taus, bw_11 = NULL) {
  idx_11 <- which(D == 1 & Tt == 1)
  idx_10 <- which(D == 1 & Tt == 0)
  idx_01 <- which(D == 0 & Tt == 1)
  idx_00 <- which(D == 0 & Tt == 0)

  d11 <- y[idx_11]
  if (is.null(bw_11)) bw_11 <- compute_bw(d11)

  n_tau <- length(taus)
  qtt <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    q <- as.numeric(quantile(d11, probs = taus[j]))
    f <- estimate_density(d11, q, bw = bw_11)
    if (f < 1e-8) f <- 1e-8

    gamma <- (mean(y[idx_11] <= q) - mean(y[idx_10] <= q)) -
             (mean(y[idx_01] <= q) - mean(y[idx_00] <= q))
    qtt[j] <- -gamma / f
  }

  qtt
}

#' QDiD-RIF estimator (Quantile-DiD)
#'
#' For each tau:
#'   q_dt = quantile(y | D=d, T=t, tau) for all 4 cells
#'   QTT_hat = (q_11 - q_10) - (q_01 - q_00)
#'
#' @param data  data.frame with columns y_obs, treat, time
#' @param taus  quantile levels in (0,1)
#' @return data.frame with columns: tau, qtt_hat, q_11, q_10, q_01, q_00
qdid_rif <- function(data, taus) {
  # Split by cell (once)
  y11 <- data$y_obs[data$treat == 1 & data$time == 1]
  y10 <- data$y_obs[data$treat == 1 & data$time == 0]
  y01 <- data$y_obs[data$treat == 0 & data$time == 1]
  y00 <- data$y_obs[data$treat == 0 & data$time == 0]

  n_tau <- length(taus)
  out <- data.frame(
    tau     = taus,
    qtt_hat = numeric(n_tau),
    q_11    = numeric(n_tau),
    q_10    = numeric(n_tau),
    q_01    = numeric(n_tau),
    q_00    = numeric(n_tau)
  )

  for (j in seq_len(n_tau)) {
    q11 <- as.numeric(quantile(y11, probs = taus[j]))
    q10 <- as.numeric(quantile(y10, probs = taus[j]))
    q01 <- as.numeric(quantile(y01, probs = taus[j]))
    q00 <- as.numeric(quantile(y00, probs = taus[j]))

    out$qtt_hat[j] <- (q11 - q10) - (q01 - q00)
    out$q_11[j] <- q11
    out$q_10[j] <- q10
    out$q_01[j] <- q01
    out$q_00[j] <- q00
  }

  out
}

#' Pooled RIF estimator
#'
#' For each tau:
#'   1. q_pool = quantile(y_obs, tau) from pooled distribution
#'   2. f_pool = density(y_obs) at q_pool
#'   3. RIF_i = q_pool + (tau - I(y_i <= q_pool)) / f_pool
#'   4. DiD of cell means of RIF values
#'   5. QTT_hat = (mean_11 - mean_10) - (mean_01 - mean_00) of RIF
#'
#' @param data  data.frame with columns y_obs, treat, time
#' @param taus  quantile levels in (0,1)
#' @return data.frame with columns: tau, qtt_hat
pooled_rif <- function(data, taus) {
  y  <- data$y_obs
  D  <- data$treat
  Tt <- data$time

  idx_11 <- which(D == 1 & Tt == 1)
  idx_10 <- which(D == 1 & Tt == 0)
  idx_01 <- which(D == 0 & Tt == 1)
  idx_00 <- which(D == 0 & Tt == 0)

  # Pre-compute pooled bandwidth once
  bw_pool <- compute_bw(y)

  n_tau <- length(taus)
  out_qtt <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    tau <- taus[j]
    q_pool <- as.numeric(quantile(y, probs = tau))
    f_pool <- estimate_density(y, q_pool, bw = bw_pool)

    # RIF values
    rif_vals <- q_pool + (tau - as.numeric(y <= q_pool)) / f_pool

    # DiD of cell means — equivalent to OLS interaction coefficient
    out_qtt[j] <- (mean(rif_vals[idx_11]) - mean(rif_vals[idx_10])) -
                  (mean(rif_vals[idx_01]) - mean(rif_vals[idx_00]))
  }

  data.frame(tau = taus, qtt_hat = out_qtt)
}
