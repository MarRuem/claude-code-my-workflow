###############################################################################
# 04_bootstrap.R — Bootstrap Inference
# Status: Exploration 001 (inference) — also used by EITC production
#
# Nonparametric bootstrap for the DDiD-RIF and QDiD-RIF estimators.
# Uses ddid_rif_fast() with raw vectors for non-clustered case to
# avoid data.frame overhead in the inner loop.
###############################################################################

#' Bootstrap SE for DDiD-RIF
#'
#' Resamples data (optionally by cluster), re-estimates DDiD-RIF per draw.
#'
#' @param data        data.frame with columns y_obs, treat, time
#' @param taus        quantile levels in (0,1)
#' @param B           number of bootstrap replications (default 500)
#' @param cluster_var optional name of cluster variable for cluster bootstrap
#' @param alpha       significance level for CIs (default 0.05)
#' @return data.frame with: tau, se_boot, ci_lo_boot, ci_hi_boot, qtt_hat
bootstrap_ddid_rif <- function(data, taus, B = 500, cluster_var = NULL,
                                alpha = 0.05) {
  # Original estimates
  orig <- ddid_rif(data, taus)

  n <- nrow(data)
  n_tau <- length(taus)
  boot_matrix <- matrix(NA, nrow = B, ncol = n_tau)

  if (is.null(cluster_var)) {
    # Fast bootstrap: work with raw vectors, avoid data.frame ops
    y  <- data$y_obs
    D  <- data$treat
    Tt <- data$time

    for (b in seq_len(B)) {
      idx <- sample(n, n, replace = TRUE)
      boot_qtt <- tryCatch(
        ddid_rif_fast(y[idx], D[idx], Tt[idx], taus),
        error = function(e) rep(NA, n_tau)
      )
      boot_matrix[b, ] <- boot_qtt
    }
  } else {
    # Cluster bootstrap: resample entire clusters
    clusters <- unique(data[[cluster_var]])
    n_clust <- length(clusters)

    for (b in seq_len(B)) {
      boot_clusters <- sample(clusters, n_clust, replace = TRUE)
      boot_data <- do.call(rbind, lapply(seq_along(boot_clusters), function(j) {
        d <- data[data[[cluster_var]] == boot_clusters[j], , drop = FALSE]
        d[[cluster_var]] <- j  # relabel to avoid duplicate cluster IDs
        d
      }))
      boot_qtt <- tryCatch(
        ddid_rif(boot_data, taus)$qtt_hat,
        error = function(e) rep(NA, n_tau)
      )
      boot_matrix[b, ] <- boot_qtt
    }
  }

  # Compute bootstrap SEs and percentile CIs
  se_boot <- apply(boot_matrix, 2, sd, na.rm = TRUE)
  ci_lo_perc <- apply(boot_matrix, 2, quantile,
                       probs = alpha / 2, na.rm = TRUE)
  ci_hi_perc <- apply(boot_matrix, 2, quantile,
                       probs = 1 - alpha / 2, na.rm = TRUE)

  # Normal-based CIs using bootstrap SE
  z_crit <- qnorm(1 - alpha / 2)
  ci_lo_norm <- orig$qtt_hat - z_crit * se_boot
  ci_hi_norm <- orig$qtt_hat + z_crit * se_boot

  data.frame(
    tau = taus,
    qtt_hat = orig$qtt_hat,
    se_boot = se_boot,
    ci_lo_perc = ci_lo_perc,
    ci_hi_perc = ci_hi_perc,
    ci_lo_norm = ci_lo_norm,
    ci_hi_norm = ci_hi_norm
  )
}

#' Bootstrap SE for QDiD-RIF
#'
#' @param data        data.frame with columns y_obs, treat, time
#' @param taus        quantile levels in (0,1)
#' @param B           number of bootstrap replications
#' @param cluster_var optional cluster variable
#' @param alpha       significance level
#' @return data.frame with: tau, se_boot, qtt_hat
bootstrap_qdid_rif <- function(data, taus, B = 500, cluster_var = NULL,
                                alpha = 0.05) {
  orig <- qdid_rif(data, taus)
  n <- nrow(data)
  n_tau <- length(taus)
  boot_matrix <- matrix(NA, nrow = B, ncol = n_tau)

  if (is.null(cluster_var)) {
    for (b in seq_len(B)) {
      idx <- sample(n, n, replace = TRUE)
      boot_data <- data[idx, , drop = FALSE]
      boot_qtt <- tryCatch(
        qdid_rif(boot_data, taus)$qtt_hat,
        error = function(e) rep(NA, n_tau)
      )
      boot_matrix[b, ] <- boot_qtt
    }
  } else {
    clusters <- unique(data[[cluster_var]])
    n_clust <- length(clusters)
    for (b in seq_len(B)) {
      boot_clusters <- sample(clusters, n_clust, replace = TRUE)
      boot_data <- do.call(rbind, lapply(seq_along(boot_clusters), function(j) {
        d <- data[data[[cluster_var]] == boot_clusters[j], , drop = FALSE]
        d[[cluster_var]] <- j
        d
      }))
      boot_qtt <- tryCatch(
        qdid_rif(boot_data, taus)$qtt_hat,
        error = function(e) rep(NA, n_tau)
      )
      boot_matrix[b, ] <- boot_qtt
    }
  }

  se_boot <- apply(boot_matrix, 2, sd, na.rm = TRUE)
  z_crit <- qnorm(1 - alpha / 2)

  data.frame(
    tau = taus,
    qtt_hat = orig$qtt_hat,
    se_boot = se_boot,
    ci_lo = orig$qtt_hat - z_crit * se_boot,
    ci_hi = orig$qtt_hat + z_crit * se_boot
  )
}
