###############################################################################
# sim_descriptives.R — DGP Descriptives Table
#
# Produces: MC_dgp_descriptives2_N40000_1.tex
# Replicates the Stata MC_descriptives.do output format.
#
# MC loop over 500 reps for 6 (c,r) combinations.
# For each rep: compute cell quantiles, population shares, temporal
# differences, oracle TE, and DiD estimates at tau = {0.10, 0.50, 0.90}.
###############################################################################

cat("=== sim_descriptives.R: DGP descriptives table ===\n")

# ---- Parameters ----
N_desc   <- 50000     # 12.5K per cell
MC_desc  <- 500
cr_pairs <- list(
  c(0.1, 2.5), c(0.1, 7.5),
  c(0.5, 2.5), c(0.5, 7.5),
  c(0.75, 2.5), c(0.75, 7.5)
)
desc_taus <- c(0.10, 0.50, 0.90)

if (exists("QUICK_TEST") && QUICK_TEST) {
  N_desc  <- 10000
  MC_desc <- 10
}

n_tau <- length(desc_taus)

# ---- MC simulation ----
cat(sprintf("  Parameters: N=%d, MC=%d, %d (c,r) pairs\n",
    N_desc, MC_desc, length(cr_pairs)))

# Set up parallel cluster
use_parallel <- requireNamespace("parallel", quietly = TRUE) &&
                parallel::detectCores() > 1
cl <- NULL

# Single MC replication for descriptives
one_rep_desc <- function(m, N, cc, r_val, taus) {
  set.seed(m)
  dat <- dgp1(N = N, cc = cc, r = r_val)

  n_cell <- N %/% 4
  y00    <- dat$y_obs[dat$treat == 0 & dat$time == 0]
  y01    <- dat$y_obs[dat$treat == 0 & dat$time == 1]
  y10    <- dat$y_obs[dat$treat == 1 & dat$time == 0]
  y11    <- dat$y_obs[dat$treat == 1 & dat$time == 1]
  y11_cf <- dat$y_cf[dat$treat == 1 & dat$time == 1]

  n_tau <- length(taus)

  # Output: one row per tau
  out <- data.frame(
    m = rep(m, n_tau), cc = cc, r = r_val, tau = taus,
    # Quantiles
    q_11c = numeric(n_tau), q_11 = numeric(n_tau),
    q_10 = numeric(n_tau), q_01 = numeric(n_tau), q_00 = numeric(n_tau),
    # Temporal differences
    delta_t_d1 = numeric(n_tau), delta_t_d0 = numeric(n_tau),
    # Oracle TE
    oracle_te = numeric(n_tau),
    # DiD estimate
    did_est = numeric(n_tau),
    # Population shares: F_{Y|dt}(q_{tau|11})
    pop_11c = numeric(n_tau), pop_11 = numeric(n_tau),
    pop_10 = numeric(n_tau), pop_01 = numeric(n_tau), pop_00 = numeric(n_tau),
    # Population share DiD
    pop_oracle = numeric(n_tau), pop_did = numeric(n_tau)
  )

  for (j in seq_len(n_tau)) {
    tau_j <- taus[j]

    # Cell quantiles
    q11c <- as.numeric(quantile(y11_cf, probs = tau_j))
    q11  <- as.numeric(quantile(y11,    probs = tau_j))
    q10  <- as.numeric(quantile(y10,    probs = tau_j))
    q01  <- as.numeric(quantile(y01,    probs = tau_j))
    q00  <- as.numeric(quantile(y00,    probs = tau_j))

    out$q_11c[j] <- q11c
    out$q_11[j]  <- q11
    out$q_10[j]  <- q10
    out$q_01[j]  <- q01
    out$q_00[j]  <- q00

    # Temporal differences on counterfactuals
    out$delta_t_d1[j] <- q11c - q10       # Delta_t Y^0_{D=1}
    out$delta_t_d0[j] <- q01  - q00       # Delta_t Y_{D=0}

    # Oracle TE (q_11 - q_11^0 from actual data)
    out$oracle_te[j] <- q11 - q11c

    # DiD estimate
    out$did_est[j] <- (q11 - q10) - (q01 - q00)

    # Population shares: F_{Y|dt}(q_{tau|11})
    out$pop_11c[j] <- mean(y11_cf <= q11)
    out$pop_11[j]  <- mean(y11    <= q11)  # should be ≈ tau
    out$pop_10[j]  <- mean(y10    <= q11)
    out$pop_01[j]  <- mean(y01    <= q11)
    out$pop_00[j]  <- mean(y00    <= q11)

    # Population share oracle and DiD
    out$pop_oracle[j] <- mean(y11 <= q11) - mean(y11_cf <= q11)
    out$pop_did[j]    <- (mean(y11 <= q11) - mean(y10 <= q11)) -
                         (mean(y01 <= q11) - mean(y00 <= q11))
  }

  out
}

if (use_parallel) {
  n_cores <- max(1, parallel::detectCores() - 1)
  cat(sprintf("  Using %d cores for parallelization\n", n_cores))
  cl <- parallel::makeCluster(n_cores)
  parallel::clusterExport(cl, c(
    "dgp1", "one_rep_desc"
  ), envir = environment())
}

all_desc <- list()
idx <- 1

for (cr in cr_pairs) {
  cc_val <- cr[1]
  r_val  <- cr[2]
  cat(sprintf("  Config: c=%.2f, r=%.1f\n", cc_val, r_val))

  if (use_parallel) {
    res_list <- parallel::parLapply(cl, 1:MC_desc, one_rep_desc,
      N = N_desc, cc = cc_val, r_val = r_val, taus = desc_taus)
  } else {
    res_list <- lapply(1:MC_desc, one_rep_desc,
      N = N_desc, cc = cc_val, r_val = r_val, taus = desc_taus)
  }

  all_desc[[idx]] <- do.call(rbind, res_list)
  idx <- idx + 1
  cat(sprintf("    Done. %d reps completed.\n", MC_desc))
}

if (!is.null(cl)) parallel::stopCluster(cl)

desc_results <- do.call(rbind, all_desc)

# Save raw results
saveRDS(desc_results, file.path(output_dir, "sim_descriptives_raw.rds"))

# ---- Aggregate across MC reps ----
# Average all statistics
agg_desc <- aggregate(
  cbind(q_11c, q_11, q_10, q_01, q_00,
        delta_t_d1, delta_t_d0, oracle_te, did_est,
        pop_11c, pop_11, pop_10, pop_01, pop_00,
        pop_oracle, pop_did) ~ cc + r + tau,
  data = desc_results,
  FUN = mean
)

# Compute bias and RMSE per (cc, r, tau)
bias_vals <- numeric(nrow(agg_desc))
rmse_vals <- numeric(nrow(agg_desc))
pop_bias_vals <- numeric(nrow(agg_desc))
pop_rmse_vals <- numeric(nrow(agg_desc))

for (i in seq_len(nrow(agg_desc))) {
  sub <- desc_results[desc_results$cc == agg_desc$cc[i] &
                      desc_results$r == agg_desc$r[i] &
                      abs(desc_results$tau - agg_desc$tau[i]) < 1e-6, ]
  diff <- sub$did_est - sub$oracle_te
  bias_vals[i] <- mean(diff)
  rmse_vals[i] <- sqrt(mean(diff^2))

  pop_diff <- sub$pop_did - sub$pop_oracle
  pop_bias_vals[i] <- mean(pop_diff)
  pop_rmse_vals[i] <- sqrt(mean(pop_diff^2))
}

agg_desc$bias <- bias_vals
agg_desc$rmse <- rmse_vals
agg_desc$pop_bias <- pop_bias_vals
agg_desc$pop_rmse <- pop_rmse_vals

# ---- Generate LaTeX table ----
cat("  Generating LaTeX table...\n")

f3 <- function(x) formatC(x, digits = 3, format = "f", width = 6)

tex <- c(
  "\\begin{table}",
  "\\setstretch{1.1}",
  "\\caption{Data generating process -- Effects for varying common trend and treatment intensities}",
  "\\label{tab: table for dgp and did effects varying ct and treat}",
  "\\vspace{-.5cm}",
  "{\\scriptsize{",
  "\\begin{center}",
  "\\begin{tabular}{l c c c c c c c c c c c}",
  "\\toprule",
  "\\midrule",
  "& $ Y_{11}^0 $ & $ Y_{11} $ & $ Y_{10} $ & $ Y_{01} $ & $ Y_{00} $ & $ \\Delta_t Y_{D=1}^0$ & $ \\Delta_t Y_{D=0} $ & $\\psi_{0}$ & $\\psi_{DiD}$ & Bias & RMSE  \\\\ \\cmidrule(l){2-12}"
)

first_block <- TRUE
for (cr in cr_pairs) {
  cc_val <- cr[1]
  r_val  <- cr[2]

  # Double midrule between major c-value groups
  if (!first_block) {
    # Check if c-value changed from previous block
    tex <- c(tex, "\\midrule")
  }
  first_block <- FALSE

  # Section header
  cc_disp <- sprintf("%.1f", cc_val)
  if (cc_val == 0.1) cc_disp <- "0.1"
  r_disp  <- sprintf("%.1f", r_val)
  tex <- c(tex, sprintf("c = %s, r = %s & & & & & & & & &  \\\\ \\cmidrule(l){1-1}",
                         cc_disp, r_disp))

  sub <- agg_desc[agg_desc$cc == cc_val & agg_desc$r == r_val, ]
  sub <- sub[order(sub$tau), ]

  # Quantile rows (q_10, q_50, q_90)
  tau_labels <- c("q_{10}", "q_{50}", "q_{90}")
  for (j in seq_along(desc_taus)) {
    row <- sub[j, ]
    tex <- c(tex, sprintf(
      "\\hspace{.25cm} $ %s $   & %s & %s & %s & %s & %s & %s & %s & %s & %s & %s & %s \\\\",
      tau_labels[j],
      f3(row$q_11c), f3(row$q_11), f3(row$q_10), f3(row$q_01), f3(row$q_00),
      f3(row$delta_t_d1), f3(row$delta_t_d0),
      f3(row$oracle_te), f3(row$did_est),
      f3(row$bias), f3(row$rmse)
    ))
  }

  # Population share rows
  pop_labels <- c("F_{Y \\given DT}(q_{10 \\given 11})",
                   "F_{Y \\given DT}(q_{50 \\given 11})",
                   "F_{Y \\given DT}(q_{90 \\given 11})")
  for (j in seq_along(desc_taus)) {
    row <- sub[j, ]
    # For population shares: delta_t is difference of pop shares
    pop_delta_d1 <- row$pop_11c - row$pop_10  # F(q|11^0) - F(q|10)
    pop_delta_d0 <- row$pop_01  - row$pop_00  # F(q|01) - F(q|00)

    tex <- c(tex, sprintf(
      "\\hspace{.25cm} $ %s $ & %s & %s & %s & %s & %s & %s & %s & %s & %s & %s & %s \\\\",
      pop_labels[j],
      f3(row$pop_11c), f3(row$pop_11), f3(row$pop_10), f3(row$pop_01), f3(row$pop_00),
      f3(pop_delta_d1), f3(pop_delta_d0),
      f3(row$pop_oracle), f3(row$pop_did),
      f3(row$pop_bias), f3(row$pop_rmse)
    ))
  }
}

tex <- c(tex,
  "\\midrule",
  "\\bottomrule",
  "\\end{tabular}",
  "\\end{center}",
  "}}",
  "\\vspace{-0.4cm}",
  "\\captionsetup{justification=justified,singlelinecheck=false}",
  sprintf("\\caption*{\\scriptsize \\textit{Notes}: The data is generated according to the data generating process on which the MC simulation is based, as defined in \\eqref{eq: dgp DDiD} and \\eqref{eq: dgp DDiD MC treatment}, with $ N= $ %s, sampled %d times. Hence, unless stated otherwise, the indicated values refer to averages over all %d MC repetitions. The table contains statistics for the 10th, 50th, and 90th percentiles, as well as the population shares evaluated at the relevant quantile for the QTT, i.e., $ q_{\\tau \\given 11} $, of each of the four sub-populations (including the counterfactual values for the sub-population $ (D,T) = (1,1)$). Besides the actual values, the temporal differences for potential outcomes of the treated observations and the control group observations are displayed for each of the statistics. Furthermore, the true (oracle) treatment effects on the treated, $ \\psi_0(\\varphi) $, alongside a non-parametric double-difference DiD estimator, $ \\psi_{DiD}(\\varphi)$, for the parameter $ \\varphi $ are displayed, with $ \\varphi $ referring to either the quantiles or population share, respectively. Additionally, the two last columns refer to $ Bias = (\\frac{1}{M}\\sum_m^M \\widehat{\\psi}_{m,DiD}(\\varphi) - \\psi_{m,0}(\\varphi)) $ and $ RMSE = \\sqrt{\\frac{1}{M} \\sum_m^M ( \\widehat{\\psi}_{m,DiD}(\\varphi) - \\psi_{m,0}(\\varphi))^2} $, with $ M $ referring to the %d MC repetitions. $ \\psi_{m,0}(\\varphi)$ is the true oracle treatment effect in the $ m $ th MC repetition, $ \\widehat{\\psi}_{m,DiD} $ is the DiD estimation obtained in the $ m $ th MC repetition. Note that the oracle effects for quantile effects can be exactly computed and hence are the same for each MC repetition, this is not possible for the population share effect. Following \\citet[][p.473]{firpopinto2016}, the displayed value in column 9 hence refer to the median value across the %d MC simulations.}",
    format(N_desc, big.mark = ","), MC_desc, MC_desc, MC_desc, MC_desc),
  "\\end{table}"
)

writeLines(tex, file.path(tab_dir,
                          sprintf("MC_dgp_descriptives2_N%d_1.tex", N_desc)))

cat("sim_descriptives.R completed.\n")
