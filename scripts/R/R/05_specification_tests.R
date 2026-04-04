###############################################################################
# 05_specification_tests.R — KS tests & Wald test
# Status: Exploration 001 (inference) — graduates to paper with P-11
#
# Implements:
# - KS test for DDiD pre-trends (Proposition 4 in paper)
# - KS test for QDiD pre-trends (Proposition 5 in paper)
# - Joint Wald test
# See: explorations/001_inference_derivation/tex/inference_derivation_detailed.tex
#
# Requires pre-treatment data with two sub-periods T* in {0*, 1*}.
###############################################################################

#' KS test for DDiD parallel trends (distributional)
#'
#' Tests H0: sup_y |(F_{Y|1,1*}(y) - F_{Y|1,0*}(y)) -
#'                   (F_{Y|0,1*}(y) - F_{Y|0,0*}(y))| = 0
#'
#' @param data      data.frame with columns y_obs, treat, time
#'                  where time encodes the two pre-treatment sub-periods (0, 1)
#' @param B_boot    number of bootstrap replications for critical values
#' @return list with: ks_stat, p_value, boot_stats
ks_test_ddid <- function(data, B_boot = 999) {
  n <- nrow(data)

  # Compute the observed KS statistic
  ks_stat_obs <- compute_ks_ddid(data)

  # Bootstrap for critical values: resample within each (D, T*) cell
  boot_stats <- numeric(B_boot)
  cells <- interaction(data$treat, data$time)
  cell_levels <- levels(cells)

  for (b in seq_len(B_boot)) {
    # Resample within each cell
    boot_data <- do.call(rbind, lapply(cell_levels, function(cl) {
      idx <- which(cells == cl)
      boot_idx <- sample(idx, length(idx), replace = TRUE)
      data[boot_idx, , drop = FALSE]
    }))
    boot_stats[b] <- compute_ks_ddid(boot_data)
  }

  p_value <- mean(boot_stats >= ks_stat_obs)

  list(ks_stat = ks_stat_obs, p_value = p_value, boot_stats = boot_stats)
}

#' Compute DDiD KS statistic
#' @param data data.frame with y_obs, treat, time
#' @return scalar KS statistic
compute_ks_ddid <- function(data) {
  n <- nrow(data)

  # Evaluate on a common grid
  y_grid <- sort(unique(data$y_obs))

  # Empirical CDFs for each cell
  ecdf_11 <- ecdf(data$y_obs[data$treat == 1 & data$time == 1])
  ecdf_10 <- ecdf(data$y_obs[data$treat == 1 & data$time == 0])
  ecdf_01 <- ecdf(data$y_obs[data$treat == 0 & data$time == 1])
  ecdf_00 <- ecdf(data$y_obs[data$treat == 0 & data$time == 0])

  # DDiD difference: (F_11 - F_10) - (F_01 - F_00)
  ddid_diff <- abs(
    (ecdf_11(y_grid) - ecdf_10(y_grid)) -
    (ecdf_01(y_grid) - ecdf_00(y_grid))
  )

  sqrt(n) * max(ddid_diff)
}

#' KS test for QDiD parallel trends (quantile)
#'
#' Tests H0: sup_tau |(q_{tau|1,1*} - q_{tau|1,0*}) -
#'                     (q_{tau|0,1*} - q_{tau|0,0*})| = 0
#'
#' @param data      data.frame with columns y_obs, treat, time
#' @param tau_range range of quantile indices (default c(0.10, 0.90))
#' @param n_tau     number of grid points (default 81)
#' @param B_boot    number of bootstrap replications
#' @return list with: ks_stat, p_value, boot_stats
ks_test_qdid <- function(data, tau_range = c(0.10, 0.90),
                          n_tau = 81, B_boot = 999) {
  taus <- seq(tau_range[1], tau_range[2],
              length.out = n_tau)
  n <- nrow(data)

  ks_stat_obs <- compute_ks_qdid(data, taus)

  # Bootstrap
  cells <- interaction(data$treat, data$time)
  cell_levels <- levels(cells)
  boot_stats <- numeric(B_boot)

  for (b in seq_len(B_boot)) {
    boot_data <- do.call(rbind, lapply(cell_levels, function(cl) {
      idx <- which(cells == cl)
      boot_idx <- sample(idx, length(idx), replace = TRUE)
      data[boot_idx, , drop = FALSE]
    }))
    boot_stats[b] <- compute_ks_qdid(boot_data, taus)
  }

  p_value <- mean(boot_stats >= ks_stat_obs)

  list(ks_stat = ks_stat_obs, p_value = p_value, boot_stats = boot_stats)
}

#' Compute QDiD KS statistic
#' @param data data.frame with y_obs, treat, time
#' @param taus quantile grid
#' @return scalar KS statistic
compute_ks_qdid <- function(data, taus) {
  n <- nrow(data)

  y11 <- data$y_obs[data$treat == 1 & data$time == 1]
  y10 <- data$y_obs[data$treat == 1 & data$time == 0]
  y01 <- data$y_obs[data$treat == 0 & data$time == 1]
  y00 <- data$y_obs[data$treat == 0 & data$time == 0]

  qdid_diff <- abs(
    (quantile(y11, taus) - quantile(y10, taus)) -
    (quantile(y01, taus) - quantile(y00, taus))
  )

  sqrt(n) * max(qdid_diff)
}

#' Joint Wald test across quantiles
#'
#' W_J = gamma_placebo' Omega^{-1} gamma_placebo ~ chi^2(J)
#'
#' @param gamma_placebo  J-vector of placebo DDiD-RIF coefficients
#' @param Omega_hat      J x J covariance matrix of gamma_placebo
#' @return list with: W_stat, df, p_value
wald_test_joint <- function(gamma_placebo, Omega_hat) {
  J <- length(gamma_placebo)
  # Regularize if needed
  Omega_inv <- tryCatch(
    solve(Omega_hat),
    error = function(e) {
      # Add small ridge if singular
      solve(Omega_hat + 1e-8 * diag(J))
    }
  )
  W_stat <- as.numeric(t(gamma_placebo) %*% Omega_inv %*% gamma_placebo)
  p_value <- 1 - pchisq(W_stat, df = J)

  list(W_stat = W_stat, df = J, p_value = p_value)
}

#' Compute placebo DDiD-RIF estimates and their covariance
#'
#' Runs DDiD-RIF on pre-treatment data and computes cross-quantile
#' covariance from influence functions.
#'
#' @param data  pre-treatment data with y_obs, treat, time
#' @param taus  quantile grid
#' @return list with: gamma_placebo, Omega_hat, results
placebo_ddid_rif <- function(data, taus) {
  n <- nrow(data)
  d11 <- data$y_obs[data$treat == 1 & data$time == 1]

  # Collect placebo estimates and influence functions
  gammas <- numeric(length(taus))
  psi_matrix <- matrix(0, nrow = n, ncol = length(taus))

  for (j in seq_along(taus)) {
    tau <- taus[j]
    q_hat <- as.numeric(quantile(d11, probs = tau))
    f_hat <- estimate_density(d11, q_hat)
    if (f_hat < 1e-8) f_hat <- 1e-8

    # Indicator
    ind <- as.numeric(data$y_obs <= q_hat)

    # Distribution regression
    model <- lm(ind ~ treat * time, data = data)
    gamma_hat <- unname(coef(model)["treat:time"])
    gammas[j] <- gamma_hat

    # Get influence function for this tau
    se_res <- analytical_variance(data, tau, q_hat, f_hat)
    psi_matrix[, j] <- se_res$psi_total
  }

  # Cross-quantile covariance: Omega = (1/n) * Psi' Psi
  # where Psi is n x J
  Omega_hat <- crossprod(psi_matrix) / n

  list(gamma_placebo = gammas, Omega_hat = Omega_hat,
       results = data.frame(tau = taus, gamma = gammas))
}
