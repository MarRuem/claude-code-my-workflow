###############################################################################
# 03_analytical_se.R — Analytical Variance Estimator (Corollary 1)
# Status: Exploration 001 (inference) — graduates to paper with P-11
#
# Implements the variance formula from Corollary 1 (Theorem 3.1 in Exploration 001):
#   V_hat = (1/f_hat_11^2) * (1/n) * sum(psi_i^2)
# See: explorations/001_inference_derivation/tex/inference_derivation_detailed.tex
# where psi_i = psi_i^{OLS} + psi_i^{adj}
#
# Also includes clustered variance (Lemma 3.1 in Exploration 001).
#
# Performance: analytical_variance_multi() pre-computes W, (W'W)^{-1},
# cell bandwidths, and cell shares once, then loops over taus efficiently.
###############################################################################

#' Analytical variance for DDiD-RIF across multiple quantile levels
#'
#' Pre-computes shared quantities (W, Sigma_W_inv, cell bandwidths) once
#' and loops over taus efficiently. Use this instead of calling
#' analytical_variance() per tau in a loop.
#'
#' @param data    data.frame with columns y_obs, treat, time
#' @param taus    quantile levels in (0,1)
#' @param q_hats  estimated quantiles of (1,1) cell at each tau
#' @param f_hats  estimated densities of (1,1) cell at each q_hat
#' @return list with: se (vector of SEs), V_hat (vector of variances)
analytical_variance_multi <- function(data, taus, q_hats, f_hats) {
  n  <- nrow(data)
  D  <- data$treat
  Tt <- data$time
  y  <- data$y_obs

  # --- Pre-compute shared quantities (invariant across taus) ---
  DT <- D * Tt
  W  <- cbind(1, D, Tt, DT)
  Sigma_W     <- crossprod(W) / n          # (1/n) W'W
  Sigma_W_inv <- solve(Sigma_W)

  # e4' Sigma_W_inv — 4th row of Sigma_W_inv (reused for all taus)
  e4_SWi <- Sigma_W_inv[4, ]

  # e4' Sigma_W_inv W_i for each observation i (n-vector, precomputed)
  e4_SWi_Wi <- as.numeric(W %*% e4_SWi)

  # Cell indicators and shares
  is_11 <- (D == 1 & Tt == 1)
  is_10 <- (D == 1 & Tt == 0)
  is_01 <- (D == 0 & Tt == 1)
  is_00 <- (D == 0 & Tt == 0)

  p_11 <- mean(is_11)
  p_10 <- mean(is_10)
  p_01 <- mean(is_01)
  p_00 <- mean(is_00)

  # Cell-specific data and bandwidths (computed once)
  y_11 <- y[is_11]; y_10 <- y[is_10]; y_01 <- y[is_01]; y_00 <- y[is_00]
  bw_11 <- compute_bw(y_11)
  bw_10 <- compute_bw(y_10)
  bw_01 <- compute_bw(y_01)
  bw_00 <- compute_bw(y_00)

  # mu_dt = E[W_i | D=d, T=t] (fixed for 2x2 design)
  mu_00 <- c(1, 0, 0, 0)
  mu_01 <- c(1, 0, 1, 0)
  mu_10 <- c(1, 1, 0, 0)
  mu_11 <- c(1, 1, 1, 1)

  # Indicator for (1,1) cell as numeric (for psi_q)
  is_11_num <- as.numeric(is_11)

  # --- Loop over taus ---
  n_tau  <- length(taus)
  se_vec <- numeric(n_tau)
  V_vec  <- numeric(n_tau)

  for (j in seq_len(n_tau)) {
    q_hat <- q_hats[j]
    f_11  <- f_hats[j]
    tau   <- taus[j]

    # Indicator I(y <= q_hat)
    ind_y <- as.numeric(y <= q_hat)

    # OLS coefficients: theta = (W'W)^{-1} W' ind_y
    theta_hat <- as.numeric(Sigma_W_inv %*% (crossprod(W, ind_y) / n))

    # Residuals
    resid <- ind_y - as.numeric(W %*% theta_hat)

    # psi_OLS_i = e4' Sigma_W_inv W_i * resid_i
    psi_ols <- e4_SWi_Wi * resid

    # Cell densities at q_hat (using cached bandwidths)
    f_00 <- estimate_density(y_00, q_hat, bw = bw_00)
    f_01 <- estimate_density(y_01, q_hat, bw = bw_01)
    f_10 <- estimate_density(y_10, q_hat, bw = bw_10)
    # f_11 already provided

    # Correction vector A = sum_{d,t} p_dt * f_dt * mu_dt
    A <- p_00 * f_00 * mu_00 + p_01 * f_01 * mu_01 +
         p_10 * f_10 * mu_10 + p_11 * f_11 * mu_11

    # Correction scalar = e4' Sigma_W_inv A
    correction_scalar <- sum(e4_SWi * A)

    # psi_q_i = I(D=1,T=1) / p_11 * (tau - I(y <= q)) / f_11
    psi_q <- is_11_num / p_11 * (tau - ind_y) / f_11

    # psi_adj = correction_scalar * psi_q
    psi_adj <- correction_scalar * psi_q

    # Total influence function
    psi_total <- psi_ols + psi_adj

    # Variance: V = (1/f_11^2) * mean(psi^2)
    V_hat <- mean(psi_total^2) / f_11^2
    V_vec[j]  <- V_hat
    se_vec[j] <- sqrt(V_hat / n)
  }

  list(se = se_vec, V_hat = V_vec)
}

#' Analytical variance for a single tau
#'
#' Returns full influence function components (needed by placebo_ddid_rif
#' for cross-quantile covariance).
#'
#' @param data    data.frame with columns y_obs, treat, time
#' @param tau     quantile level in (0,1)
#' @param q_hat   estimated quantile of (1,1) cell at tau
#' @param f_hat   estimated density of (1,1) cell at q_hat (f_{Y|11}(q_hat))
#' @return list with: se, V_hat, psi_total, psi_ols, psi_adj
analytical_variance <- function(data, tau, q_hat, f_hat) {
  n  <- nrow(data)
  D  <- data$treat
  Tt <- data$time
  y  <- data$y_obs

  # Design matrix W = (1, D, T, D*T)
  DT <- D * Tt
  W  <- cbind(1, D, Tt, DT)

  Sigma_W     <- crossprod(W) / n
  Sigma_W_inv <- solve(Sigma_W)

  # e4' Sigma_W_inv
  e4_SWi <- Sigma_W_inv[4, ]
  e4_SWi_Wi <- as.numeric(W %*% e4_SWi)

  # Indicator variable
  ind_y <- as.numeric(y <= q_hat)

  # OLS coefficients
  theta_hat <- as.numeric(Sigma_W_inv %*% (crossprod(W, ind_y) / n))

  # Residuals
  resid <- ind_y - as.numeric(W %*% theta_hat)

  # psi_i^{OLS}
  psi_ols <- e4_SWi_Wi * resid

  # Cell shares
  is_11 <- (D == 1 & Tt == 1)
  p_11 <- mean(is_11)
  p_10 <- mean(D == 1 & Tt == 0)
  p_01 <- mean(D == 0 & Tt == 1)
  p_00 <- mean(D == 0 & Tt == 0)

  # Cell densities at q_hat (with cached bandwidth per cell)
  y_00 <- y[D == 0 & Tt == 0]; bw_00 <- compute_bw(y_00)
  y_01 <- y[D == 0 & Tt == 1]; bw_01 <- compute_bw(y_01)
  y_10 <- y[D == 1 & Tt == 0]; bw_10 <- compute_bw(y_10)

  f_00 <- estimate_density(y_00, q_hat, bw = bw_00)
  f_01 <- estimate_density(y_01, q_hat, bw = bw_01)
  f_10 <- estimate_density(y_10, q_hat, bw = bw_10)
  f_11 <- f_hat  # already computed

  # mu_dt
  mu_00 <- c(1, 0, 0, 0); mu_01 <- c(1, 0, 1, 0)
  mu_10 <- c(1, 1, 0, 0); mu_11 <- c(1, 1, 1, 1)

  # Correction vector A
  A <- p_00 * f_00 * mu_00 + p_01 * f_01 * mu_01 +
       p_10 * f_10 * mu_10 + p_11 * f_11 * mu_11

  correction_scalar <- sum(e4_SWi * A)

  # psi_q
  is_11_num <- as.numeric(is_11)
  psi_q   <- is_11_num / p_11 * (tau - ind_y) / f_11
  psi_adj <- correction_scalar * psi_q

  # Total
  psi_total <- psi_ols + psi_adj

  # Variance
  V_hat <- mean(psi_total^2) / f_11^2
  se    <- sqrt(V_hat / n)

  list(se = se, V_hat = V_hat, psi_total = psi_total,
       psi_ols = psi_ols, psi_adj = psi_adj)
}

#' Analytical variance with clustering
#'
#' V_hat^{cl} = (1/f_11^2) * (C/(C-1)) * ((n-1)/(n-4)) * (1/n) * sum_c Psi_c^2
#' where Psi_c = sum_{i in cluster c} psi_i
#'
#' @param data        data.frame with columns y_obs, treat, time, cluster
#' @param tau         quantile level in (0,1)
#' @param q_hat       estimated quantile
#' @param f_hat       estimated density
#' @param cluster_var name of cluster variable in data
#' @return list with: se, V_hat
analytical_variance_clustered <- function(data, tau, q_hat, f_hat, cluster_var) {
  # First get non-clustered influence function
  res <- analytical_variance(data, tau, q_hat, f_hat)
  psi_total <- res$psi_total
  f_11 <- f_hat

  n <- nrow(data)
  clusters <- data[[cluster_var]]
  unique_clusters <- unique(clusters)
  C <- length(unique_clusters)

  # Compute cluster-level influence function sums
  Psi_c <- tapply(psi_total, clusters, sum)

  # HC1-type correction
  # Note: must divide by n (total obs), NOT by C (number of clusters).
  # mean(Psi_c^2) would divide by C, inflating the SE by sqrt(n/C).
  V_hat_cl <- (C / (C - 1)) * ((n - 1) / (n - 4)) *
              sum(Psi_c^2) / n / f_11^2

  se_cl <- sqrt(V_hat_cl / n)

  list(se = se_cl, V_hat = V_hat_cl)
}

#' Combined DDiD-RIF estimator with analytical SE
#'
#' Wraps ddid_rif estimation + analytical_variance into one call.
#' Uses efficient multi-tau computation for non-clustered case.
#'
#' @param data  data.frame with columns y_obs, treat, time
#' @param taus  quantile levels in (0,1)
#' @param cluster_var  optional name of cluster variable
#' @return data.frame with tau, qtt_hat, se_ana, q_hat, f_hat
ddid_rif_with_se <- function(data, taus, cluster_var = NULL) {
  # Get DDiD-RIF estimates (fast, cell-mean approach)
  est <- ddid_rif(data, taus)

  if (is.null(cluster_var)) {
    # Efficient multi-tau analytical SE
    se_res <- analytical_variance_multi(data, taus, est$q_hat, est$f_hat)
    est$se_ana <- se_res$se
  } else {
    # Clustered SE (per-tau, uses single-tau version with psi_total)
    se_vec <- numeric(length(taus))
    for (j in seq_along(taus)) {
      se_vec[j] <- tryCatch(
        analytical_variance_clustered(
          data, taus[j], est$q_hat[j], est$f_hat[j], cluster_var
        )$se,
        error = function(e) NA
      )
    }
    est$se_ana <- se_vec
  }

  est
}
