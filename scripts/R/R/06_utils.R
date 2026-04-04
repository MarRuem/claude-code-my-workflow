###############################################################################
# 06_utils.R — Helper Functions
# Status: Production (in paper since v4)
# Oracle QTT, density estimation, trimming
###############################################################################

#' Oracle QTT for DGP 1
#' Treatment effect: r * (R + 0.5*R^2 + (1/3)*R^3) where R = rank ~ tau
#' So QTT(tau) = r * (tau + 0.5*tau^2 + (1/3)*tau^3)
#' @param tau  quantile level(s) in (0,1)
#' @param r    treatment intensity
oracle_qtt <- function(tau, r) {
  r * (tau + 0.5 * tau^2 + (1/3) * tau^3)
}

#' Kernel density estimation at a single evaluation point
#' Uses Gaussian kernel with Sheather-Jones (SJ) bandwidth.
#' Pass a pre-computed bandwidth via `bw` to avoid redundant computation.
#'
#' @param y          numeric vector of observations
#' @param eval_point point at which to evaluate density
#' @param bw         pre-computed bandwidth (if NULL, computed via bw.SJ)
#' @return estimated density f_hat(eval_point)
estimate_density <- function(y, eval_point, bw = NULL) {
  if (is.null(bw)) {
    bw <- tryCatch(bw.SJ(y), error = function(e) bw.nrd0(y))
  }
  f_hat <- mean(dnorm((eval_point - y) / bw)) / bw
  return(f_hat)
}

#' Compute bandwidth for a vector (cached helper)
#' @param y numeric vector
#' @return scalar bandwidth
compute_bw <- function(y) {
  tryCatch(bw.SJ(y), error = function(e) bw.nrd0(y))
}

#' Trimming check: verify density is above threshold
#' Rule: f_hat > c_trim * n^{-1/3}
#' @param f_hat   estimated density
#' @param n       sample size
#' @param c_trim  trimming constant (default 0.05)
#' @return logical TRUE if density passes trimming check
trimming_check <- function(f_hat, n, c_trim = 0.05) {
  f_hat > c_trim * n^(-1/3)
}

#' Pretty tau labels for plotting
tau_labels <- function(taus) paste0(taus, "th")

#' Format number for LaTeX table output
fmt <- function(x, digits = 3) formatC(x, digits = digits, format = "f")

#' Common ggplot theme for dissertation figures
theme_diss <- function(base_size = 13) {
  theme_bw(base_size = base_size) +
    theme(
      panel.grid.minor = element_blank(),
      strip.background = element_rect(fill = "grey90"),
      legend.position = "bottom",
      plot.title = element_text(face = "bold", size = base_size + 1)
    )
}
