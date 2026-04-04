###############################################################################
# 01_dgp.R — Data Generating Processes (DGP 1--4)
# Status: Production (in paper since v4)
#
# Each DGP returns a data.frame in long format with columns:
#   y_obs  — observed outcome (includes treatment for D=1,T=1)
#   y_cf   — counterfactual Y^0 for D=1,T=1 cell (equals y_obs for other cells)
#   treat  — treatment indicator D_i
#   time   — time period indicator T_i
#
# Reuses mixture-distribution logic from sim_data_forstata.R for DGP 1.
# DGPs 2-4 follow the paper text (see IDEA-C in explorations/IDEAS_BACKLOG.md).
###############################################################################

#' DGP 1: Baseline (DDiD holds)
#'
#' Mixture: F_{Y^0|dt}(y) = theta * G_t(y) + (1-theta) * H_d(y)
#' with G_t ~ LN(2 + c*t, 1), H_d ~ LN(3 + c*d, 1)
#' Treatment effect (D=1,T=1 only): r * (R + 0.5*R^2 + (1/3)*R^3)
#' where R is the rank of Y^0 in the (1,1) cell.
#'
#' @param N      sample size per cell
#' @param cc     common trend intensity
#' @param r      treatment effect intensity
#' @param theta  mixture weight (default 0.5)
dgp1 <- function(N, cc, r, theta = 0.5) {
  n_cell <- N %/% 4

  # Sample from mixture: theta * LN(2+c*t, 1) + (1-theta) * LN(3+c*d, 1)
  sample_mixture <- function(n, t_val, d_val) {
    # For each obs, draw from G_t with prob theta, from H_d with prob (1-theta)
    component <- rbinom(n, 1, theta)  # 1 = G_t, 0 = H_d
    y <- ifelse(component == 1,
                rlnorm(n, meanlog = 2 + cc * t_val, sdlog = 1),
                rlnorm(n, meanlog = 3 + cc * d_val, sdlog = 1))
    return(y)
  }

  y00 <- sample_mixture(n_cell, t_val = 0, d_val = 0)
  y01 <- sample_mixture(n_cell, t_val = 1, d_val = 0)
  y10 <- sample_mixture(n_cell, t_val = 0, d_val = 1)
  y11_cf <- sample_mixture(n_cell, t_val = 1, d_val = 1)

  # Rank-based treatment for (1,1) cell
  ranks <- rank(y11_cf) / length(y11_cf)
  te <- r * (ranks + 0.5 * ranks^2 + (1/3) * ranks^3)
  y11_obs <- y11_cf + te

  data.frame(
    y_obs = c(y00, y01, y10, y11_obs),
    y_cf  = c(y00, y01, y10, y11_cf),
    treat = c(rep(0, n_cell), rep(0, n_cell), rep(1, n_cell), rep(1, n_cell)),
    time  = c(rep(0, n_cell), rep(1, n_cell), rep(0, n_cell), rep(1, n_cell))
  )
}

#' DGP 2: QDiD holds, DDiD violated (rank-invariant model)
#'
#' h(u, d, t) = F_{LN(2+c*t+0.5*d, 1)}^{-1}(u) + c*d*t*log(1 + F_{LN(3,1)}^{-1}(u))
#' Treatment: same rank-based as DGP 1
#'
#' @param N   sample size per cell
#' @param cc  common trend intensity
#' @param r   treatment effect intensity
dgp2 <- function(N, cc, r) {
  n_cell <- N %/% 4

  # Generate Y^0 from rank-invariant model
  sample_dgp2 <- function(n, t_val, d_val) {
    u <- runif(n)
    # Quantile function of LN(2 + c*t + 0.5*d, 1)
    part1 <- qlnorm(u, meanlog = 2 + cc * t_val + 0.5 * d_val, sdlog = 1)
    # Interaction term: c*d*t*log(1 + F_{LN(3,1)}^{-1}(u))
    part2 <- cc * d_val * t_val * log(1 + qlnorm(u, meanlog = 3, sdlog = 1))
    return(part1 + part2)
  }

  y00 <- sample_dgp2(n_cell, t_val = 0, d_val = 0)
  y01 <- sample_dgp2(n_cell, t_val = 1, d_val = 0)
  y10 <- sample_dgp2(n_cell, t_val = 0, d_val = 1)
  y11_cf <- sample_dgp2(n_cell, t_val = 1, d_val = 1)

  # Rank-based treatment for (1,1) cell
  ranks <- rank(y11_cf) / length(y11_cf)
  te <- r * (ranks + 0.5 * ranks^2 + (1/3) * ranks^3)
  y11_obs <- y11_cf + te

  data.frame(
    y_obs = c(y00, y01, y10, y11_obs),
    y_cf  = c(y00, y01, y10, y11_cf),
    treat = c(rep(0, n_cell), rep(0, n_cell), rep(1, n_cell), rep(1, n_cell)),
    time  = c(rep(0, n_cell), rep(1, n_cell), rep(0, n_cell), rep(1, n_cell))
  )
}

#' DGP 3: Both DDiD and QDiD hold (location shift)
#'
#' Y^0 = mu_dt + sigma * eps, eps ~ LN(0,1) - E[LN(0,1)] (centered)
#' mu_dt = 2 + c*t + 0.5*d, sigma = 1
#' This is a pure location shift, so both assumptions hold.
#'
#' @param N   sample size per cell
#' @param cc  common trend intensity
#' @param r   treatment effect intensity
dgp3 <- function(N, cc, r) {
  n_cell <- N %/% 4

  # E[LN(0,1)] = exp(0.5) for centering
  mu_ln <- exp(0.5)

  sample_dgp3 <- function(n, t_val, d_val) {
    mu_dt <- 2 + cc * t_val + 0.5 * d_val
    eps <- rlnorm(n, meanlog = 0, sdlog = 1) - mu_ln
    return(mu_dt + eps)
  }

  y00 <- sample_dgp3(n_cell, t_val = 0, d_val = 0)
  y01 <- sample_dgp3(n_cell, t_val = 1, d_val = 0)
  y10 <- sample_dgp3(n_cell, t_val = 0, d_val = 1)
  y11_cf <- sample_dgp3(n_cell, t_val = 1, d_val = 1)

  # Rank-based treatment for (1,1) cell
  ranks <- rank(y11_cf) / length(y11_cf)
  te <- r * (ranks + 0.5 * ranks^2 + (1/3) * ranks^3)
  y11_obs <- y11_cf + te

  data.frame(
    y_obs = c(y00, y01, y10, y11_obs),
    y_cf  = c(y00, y01, y10, y11_cf),
    treat = c(rep(0, n_cell), rep(0, n_cell), rep(1, n_cell), rep(1, n_cell)),
    time  = c(rep(0, n_cell), rep(1, n_cell), rep(0, n_cell), rep(1, n_cell))
  )
}

#' DGP 4: Neither DDiD nor QDiD holds
#'
#' Y^0 ~ LN(mu_dt, sigma_dt^2) with
#' mu_dt = 2 + c*t + 0.5*d and sigma_dt^2 = 1 + 0.3*d*t
#' The interaction in the variance violates both assumptions.
#'
#' @param N   sample size per cell
#' @param cc  common trend intensity
#' @param r   treatment effect intensity
dgp4 <- function(N, cc, r) {
  n_cell <- N %/% 4

  sample_dgp4 <- function(n, t_val, d_val) {
    mu_dt <- 2 + cc * t_val + 0.5 * d_val
    sigma_dt <- sqrt(1 + 0.3 * d_val * t_val)
    rlnorm(n, meanlog = mu_dt, sdlog = sigma_dt)
  }

  y00 <- sample_dgp4(n_cell, t_val = 0, d_val = 0)
  y01 <- sample_dgp4(n_cell, t_val = 1, d_val = 0)
  y10 <- sample_dgp4(n_cell, t_val = 0, d_val = 1)
  y11_cf <- sample_dgp4(n_cell, t_val = 1, d_val = 1)

  # Rank-based treatment for (1,1) cell
  ranks <- rank(y11_cf) / length(y11_cf)
  te <- r * (ranks + 0.5 * ranks^2 + (1/3) * ranks^3)
  y11_obs <- y11_cf + te

  data.frame(
    y_obs = c(y00, y01, y10, y11_obs),
    y_cf  = c(y00, y01, y10, y11_cf),
    treat = c(rep(0, n_cell), rep(0, n_cell), rep(1, n_cell), rep(1, n_cell)),
    time  = c(rep(0, n_cell), rep(1, n_cell), rep(0, n_cell), rep(1, n_cell))
  )
}

#' Compute oracle QTT from simulated counterfactuals
#' Uses the actual y_cf and y_obs in the (1,1) cell to get the true QTT
#' @param data  data.frame from any DGP function
#' @param taus  quantile levels in (0,1)
#' @return numeric vector of true QTT at each tau
compute_oracle_qtt <- function(data, taus) {
  d11 <- data[data$treat == 1 & data$time == 1, ]
  q_obs <- quantile(d11$y_obs, probs = taus, names = FALSE)
  q_cf  <- quantile(d11$y_cf,  probs = taus, names = FALSE)
  q_obs - q_cf
}
