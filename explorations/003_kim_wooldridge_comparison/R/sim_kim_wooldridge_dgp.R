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
taus      <- c(0.01, 0.05, 0.1, 0.2, 0.25, 0.3, 0.4, 0.50, 0.6, 0.7, 0.75, 0.8, 0.9, 0.95)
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
generate_kw_dgp <- function(n, design, p_treat_fn = NULL) {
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

  # Bin probabilities for each (d, t, x) cell
  # Design 1: no d*t interaction → DDID holds
  # Design 2: control post gets violation term
  p1 <- 0.4 + 0.05 * d + 0.05 * t
  p2 <- 0.4 + 0.05 * d - 0.05 * t

  if (design == 2) {
    p1 <- p1 - 0.10 * (1 - d) * t * x
  }

  # Clip probabilities to valid simplex
  p1 <- pmax(pmin(p1, 1), 0.01)
  p2 <- pmax(pmin(p2, 1 - p1 - 0.01), 0.01)
  p3 <- pmax(1 - p1 - p2, 0.01)

  # Renormalize
  total <- p1 + p2 + p3
  p1 <- p1 / total
  p2 <- p2 / total
  p3 <- p3 / total

  # Draw bin membership and uniform within bin
  bin <- sapply(seq_len(n), function(i) {
    sample(1:3, 1, prob = c(p1[i], p2[i], p3[i]))
  })
  u <- runif(n)
  y <- bin - 1 + u   # uniform within [bin-1, bin)

  # Treatment effect: location shift of 0.3 for treated post
  y[d == 1 & t == 1] <- y[d == 1 & t == 1] + 0.3

  data.frame(y_obs = y, treat = d, time = t, x = x)
}

#' Oracle QTT for the Kim & Wooldridge DGP
#' Under the location shift treatment, QTT(tau) = 0.3 for all tau
oracle_qtt_kw <- function(tau) rep(0.3, length(tau))

#==============================================================================
# SHARED: MULTINOMIAL LOGIT + OMEGA COMPUTATION
#==============================================================================

#' Estimate propensity scores and compute omega weights
#'
#' Shared by ipw_ddid_rif() and qdid_rif_ipw() to avoid duplicated code.
#'
#' @param data  data.frame with columns: y_obs, treat, time, x, cell, cell_f
#' @return list(omega, probs, p_marg, converged, min_cell_size)
estimate_omega <- function(data) {
  n <- nrow(data)

  # Check cell sizes
  cell_sizes <- table(data$cell)
  min_cell <- min(cell_sizes)

  # Multinomial logit with increased maxit for robustness
  mnl_fit <- nnet::multinom(cell_f ~ x, data = data, trace = FALSE,
                            maxit = 300)

  # Check convergence
  converged <- mnl_fit$convergence == 0

  # Predicted probabilities
  probs <- predict(mnl_fit, type = "probs")
  colnames(probs) <- paste0("p", 0:3)

  # Marginal cell probabilities
  p_marg <- colMeans(probs)

  # Reweighting factors: omega_j(x) = [p_0(x) / p_j(x)] * [p_j / p_0]
  p0_x    <- probs[, "p0"]
  p_marg0 <- p_marg["p0"]

  omega <- numeric(n)
  for (j in 1:3) {
    idx_j   <- which(data$cell == j)
    pj_x    <- probs[idx_j, paste0("p", j)]
    pj_marg <- p_marg[paste0("p", j)]
    omega[idx_j] <- (p0_x[idx_j] / pj_x) * (pj_marg / p_marg0)
  }
  omega[data$cell == 0] <- 1

  # Clip extreme weights (numerical stability)
  omega_raw <- omega
  omega[is.na(omega) | is.infinite(omega)] <- 1
  omega <- pmin(omega, 50)
  omega <- pmax(omega, 1 / 50)
  n_clipped <- sum(omega != omega_raw)

  list(omega = omega, probs = probs, p_marg = p_marg,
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

    ind_leq <- as.numeric(y <= q)

    # Weighted cell means: sum(omega * I) / sum(omega) per cell
    cells    <- data$cell
    wt_means <- numeric(4)
    for (cc in 0:3) {
      idx_cc <- which(cells == cc)
      if (length(idx_cc) == 0) {
        wt_means[cc + 1] <- NA_real_
      } else if (cc == 0) {
        wt_means[cc + 1] <- mean(ind_leq[idx_cc])
      } else {
        wt_means[cc + 1] <- sum(omega[idx_cc] * ind_leq[idx_cc]) /
                            sum(omega[idx_cc])
      }
    }

    if (any(is.na(wt_means))) {
      qtt_hat[j] <- NA_real_
      gamma_hat[j] <- NA_real_
    } else {
      mu_11 <- wt_means[1]
      mu_00 <- wt_means[2]
      mu_01 <- wt_means[3]
      mu_10 <- wt_means[4]
      gamma <- (mu_11 - mu_10) - (mu_01 - mu_00)
      gamma_hat[j] <- gamma
      qtt_hat[j]   <- -gamma / f
    }

    q_hat[j] <- q
    f_hat[j] <- f
  }

  data.frame(tau = taus, qtt_hat = qtt_hat, gamma_hat = gamma_hat,
             f_hat = f_hat, q_hat = q_hat)
}

#==============================================================================
# QDiD-RIF WITH REWEIGHTING
#==============================================================================

#' QDiD-RIF with IPW reweighting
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
    wq <- function(cell_id) {
      idx <- which(cells == cell_id)
      if (length(idx) < 2) return(NA_real_)
      if (cell_id == 0) {
        as.numeric(quantile(y[idx], probs = taus[j]))
      } else {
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
  true_qtt <- oracle_qtt_kw(taus)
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
  geom_hline(yintercept = 0.3, color = col_red, linewidth = 0.8) +
  scale_color_manual(
    values = c("IPW-DDiD-RIF" = col_dark,
               "DDiD-RIF (unweighted)" = col_dark,
               "QDiD-RIF (IPW)" = col_dark),
    name = NULL
  ) +
  scale_linetype_manual(
    values = c("IPW-DDiD-RIF" = "solid",
               "DDiD-RIF (unweighted)" = "dashed",
               "QDiD-RIF (IPW)" = "dotdash"),
    name = NULL
  ) +
  scale_x_continuous(breaks = c(0.25, 0.50, 0.75)) +
  annotate("text", x = 0.25, y = max(plot_dat$hi_ipw) + 0.05,
           label = "Design 1 (DDID satisfied), n = 500",
           hjust = 0, size = 5.5) +
  annotate("text", x = 0.75, y = 0.3 + 0.03,
           label = "True QTT = 0.3", color = col_red,
           hjust = 1, size = 4) +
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
