# Ideas Backlog

Pre-exploration ideas — not yet assigned an exploration number. When an idea is picked up,
create `explorations/00N_name/`, move or copy the relevant content there, and delete the
entry from this file (or mark it `→ moved to 00N`).

---

## Priority 1

### IDEA-A: Validate asymptotic inference in practice (simulations for DDiD-RIF)

**Paper task:** P-09 in [`paper/PAPER_PLAN.md`](../paper/PAPER_PLAN.md)

**Status:** Blocked — Exploration 001 has open derivation fixes (see Blockers below)

**What:** Use the asymptotic theory derived in Exploration 001 (Theorem 3.1 + Corollary 3.1 + Lemma 3.1) to build a simulation study that checks whether the asymptotics work in practice.

**Concrete deliverables:**
- Coverage probability plots: does the nominal 95% CI actually achieve 95% coverage across quantiles, sample sizes, and DGP parameterizations?
- CI width comparisons: analytical SE (Corollary 3.1) vs. nonparametric bootstrap — are they close? Does either dominate?
- Sensitivity to bandwidth choice in the kernel density estimator (enters through $\hat{f}_{Y|11}$).
- Cluster-robust SEs (Lemma 3.1): does the cluster sandwich maintain coverage when group sizes are small?

**Starting point:** `explorations/001_inference_derivation/tex/inference_derivation_detailed.tex` — the full asymptotic proof is there (has red annotations marking issues). The simulation structure follows `scripts/R/sims/sim_inference.R` (already implements coverage/CI-width tracking for the current DGP).

**Blockers (must fix before proceeding with simulation validation):**

1. **Issue 1 (MAJOR) — Convergence rate derivation** — Step 3b in `inference_derivation_detailed.tex` uses an incorrect Slutsky argument. Replace with test-inversion justification (Remedy R1 recommended). The CI formula is correct; the derivation path needs fixing. See red annotations in .tex.
   - Decision point: Three options available (R1, R2, R3). User should confirm choice.

2. **Issue 2 (MEDIUM) — Bandwidth assumption** — Strengthen Assumption 4 with undersmoothing condition `nh^5 -> 0` and bounded second derivative `f''`. Currently too weak.

3. **Issue 3 (MINOR) — iid assumption** — Flag that iid is restrictive for panel DiD; note extension to repeated cross-sections is immediate, panel extension requires more work.

4. **Issue 4 (MEDIUM) — Counterfactual density** — Clarify `f_{Y|11}` vs `f_{Y^0|11}` in Proposition 3.4. Under non-zero treatment effects these differ; the approximation error bound should use the counterfactual density.

5. **Issue 5 (MEDIUM) — Pointwise inference** — Add paragraph noting that inference is pointwise (one τ at a time); cite Chernozhukov et al. (2013) for bootstrap-based uniform confidence bands.

**Key questions to answer (after blockers cleared):**
1. At what $N$ does the asymptotic normality kick in for DDiD-RIF?
2. Does the analytical SE consistently under- or over-cover at extreme quantiles where $f_{Y|11}$ is harder to estimate?
3. How does cluster count (not cluster size) affect coverage of the cluster-robust SE?

**Dependency:** Exploration 001 (inference derivation blockers) must be resolved first.

---

### IDEA-B: Kim & Wooldridge (2025) — complementarity and DDiD-RIF as add-on

**Status:** → In Progress: **Exploration 003** (`explorations/003_kim_wooldridge_comparison/`)

**Paper tasks:** P-01, P-02 in [`paper/PAPER_PLAN.md`](../paper/PAPER_PLAN.md)

**Reference:** Kim, B. & Wooldridge, J.M. (2025). *Difference-in-Differences Estimator of Quantile Treatment Effect on the Treated.*
File: `master_supporting_docs/supporting_papers/Difference-in-Differences Estimator of Quantile Treatment Effect on the Treated.pdf`

**What:** Read and map Kim/Wooldridge's DDiD estimator against the paper's framework. Explore whether the two approaches are complementary and whether DDiD-RIF can be positioned as a computationally lighter add-on to their estimator.

**Concrete questions:**
1. What identifying assumption does Kim/Wooldridge's DDiD use? Is it the same DDiD assumption (common trend in CDFs, equation 3.4 in the paper) or a different one?
2. Their estimator estimates the full QTT function — does it also deliver the approximation shortcut that DDiD-RIF provides (single regression, no quantile-by-quantile computation)?
3. Can the DGPs from Kim/Wooldridge's Monte Carlo be used to validate DDiD-RIF? If their DGP satisfies the DDiD assumption, DDiD-RIF should perform well there.
4. Is there a theoretical sense in which DDiD-RIF is a first-order approximation to their estimator? If yes, the paper can frame DDiD-RIF as the "regression-based shortcut" and their estimator as the "exact" benchmark.
5. Positioning: does the paper need to explicitly compare against Kim/Wooldridge, or is the comparison implicit through the DDiD assumption?

**Concrete deliverables to explore:**
- A structured comparison table: Kim/Wooldridge DDiD vs. DDiD-RIF (identifying assumption, estimand, computation, inference, software availability).
- A simulation using their DGP with both estimators applied side by side.
- A paragraph or section positioning DDiD-RIF relative to their work.

**Note:** This idea has upstream implications — if DDiD-RIF is framed as a complement to Kim/Wooldridge, the paper's positioning in the introduction changes. Explore before finalizing the introduction.

---

## Priority 2

*(These ideas depend partly on the outcomes of IDEA-B and the DGP comparison below.)*

### IDEA-C: Full DGP comparison — four DGPs spanning the identifying assumption space

**Exploration:** 002 — `explorations/002_dgp_comparison/`
**Paper task:** P-07 in [`paper/PAPER_PLAN.md`](../paper/PAPER_PLAN.md)

**What:** The current simulation only uses DGP 1, under which the DDiD parallel trends assumption holds by construction. A natural extension evaluates all three estimators (Pooled RIF, DDiD-RIF, QDiD-RIF) under four DGPs that span the space of identifying assumptions.

**The four DGPs:**

**DGP 1 — DDiD holds, QDiD violated (baseline; currently in the paper)**
- Mixture model: $F_{Y|dt}^0 = \theta \cdot G_{it} + (1-\theta) \cdot H_{id}$ with
  $G_{it} \sim \text{LogN}(2 + c \cdot t,\, 1)$, $H_{id} \sim \text{LogN}(3 + c \cdot d,\, 1)$, $\theta = 0.5$.
- Roth/Sant'Anna (2023, Example 3): identical CDF change for treated and control → DDiD holds.
- Non-separability in mixture weights violates common trends in quantiles → QDiD violated.

**DGP 2 — QDiD holds, DDiD violated**
- Rank-invariant model: $Y_i^0(d,t) = h(U_i, d, t)$ with $U_i \sim \text{Uniform}(0,1)$
  independent of $(D_i, T_i)$, $h$ strictly monotone in $U_i$.
- Functional form:
  $$h(u, d, t) = F_{\text{LN}(2 + c \cdot t + 0.5 \cdot d,\, 1)}^{-1}(u)
    + c \cdot d \cdot t \cdot \log\!\bigl(1 + F_{\text{LN}(3,1)}^{-1}(u)\bigr)$$
- The interaction term $c \cdot d \cdot t$ is monotone in $u$ (preserves ranks) but not
  additive in the CDF → violates DDiD while preserving QDiD.
- Under this DGP, QDiD-RIF is valid; DDiD-RIF is misspecified.

**DGP 3 — Both DDiD and QDiD hold (pure location shift)**
- $Y_i^0(d,t) = \mu_{dt} + \sigma \cdot \varepsilon_i$ with $\varepsilon_i \sim \text{LogN}(0,1)$,
  $\varepsilon_i \perp\!\!\!\perp (D_i, T_i)$, $\mu_{dt} = 2 + c \cdot t + 0.5 \cdot d$.
- A pure location shift simultaneously satisfies common trends in CDFs and quantiles.
- Serves as a "both valid" benchmark: neither estimator is artificially favored.

**DGP 4 — Neither DDiD nor QDiD holds (heteroskedastic)**
- $Y_i^0(d,t) \sim \text{LogN}(\mu_{dt}, \sigma_{dt}^2)$ with
  $\mu_{dt} = 2 + c \cdot t + 0.5 \cdot d$, $\sigma_{dt}^2 = 1 + 0.3 \cdot d \cdot t$.
- Group-time-specific variance → non-parallel trends in both CDFs and quantiles.
- Both estimators are misspecified. Natural setting for sensitivity analysis (Proposition on
  sensitivity bounds): bounds calibrated with $\bar\delta = \hat\delta_{\text{pre}}$ should cover the true QTT.

**Treatment rule (identical across all DGPs):**
$$Y_i(1,1) = Y_i^0(1,1) + r \cdot \bigl[R_i + \tfrac{1}{2}R_i^2 + \tfrac{1}{3}R_i^3\bigr]$$
Oracle QTT: $\text{QTT}_\tau = r \cdot (\tau + \tfrac{1}{2}\tau^2 + \tfrac{1}{3}\tau^3)$.

**What the comparison shows:**

| DGP | DDiD-RIF | QDiD-RIF | Pooled RIF |
|-----|----------|----------|------------|
| 1 (DDiD holds, QDiD violated) | Low bias | Bias ~ f(c) | Bias (pooling) |
| 2 (QDiD holds, DDiD violated) | Misspecified | Low bias | Bias (pooling) |
| 3 (both hold) | Low bias | Low bias | Bias (pooling) |
| 4 (neither holds) | Misspecified | Misspecified | Bias (pooling) |

Validates: (a) each estimator has low bias when its identifying assumption holds, (b)
misspecification under the wrong DGP inflates bias, (c) sensitivity bounds are informative under DGP 4.

**Note:** Code scaffolding for DGPs 2–4 may already exist in `scripts/R/R/01_dgp.R` (check). The sim runner structure in `scripts/R/sims/sim_dgp_comparison.R` may cover some of this already.

---

### IDEA-D: Varying sample sizes for bias/RMSE + SE calibration across DGPs

**Paper tasks:** P-08, P-09 in [`paper/PAPER_PLAN.md`](../paper/PAPER_PLAN.md)

**What (Part 1 — varying N):** Current bias/RMSE figures use fixed $N = 50{,}000$. Add $N \in \{5{,}000;\, 10{,}000;\, 50{,}000\}$ to separate:

- **RIF approximation bias** (DDiD-RIF "secant behavior"): should be approximately constant in $N$ — it is a first-order approximation error, not a finite-sample artifact.
- **Variance component of RMSE**: should shrink as $N$ increases.
- **Pooled RIF bias** (distributional mismatch): also approximately constant in $N$.

This transparently decomposes bias from variance and shows convergence properties.

**What (Part 2 — SE calibration across DGPs):** Compare analytical vs. bootstrap SEs across all four DGPs:

- **DGP 3** (location shift, both valid): analytical SE should yield correct coverage.
- **DGP 2** (QDiD holds, DDiD violated): DDiD-RIF is biased; does the SE formula correctly capture the spread of the biased estimator? (CI may achieve nominal coverage despite bias because it is centered on the wrong estimand.)
- **DGP 4** (neither holds): SEs may be systematically wrong if $f_{Y|11}(q_{\tau|11})$ is harder to estimate when the DDiD assumption is violated.

**Dependency:** Requires IDEA-C (four DGPs implemented) first.

---

## Completed / Moved

*(Move entries here when an idea gets assigned an exploration number.)*

| Former idea | Exploration | Date |
|-------------|-------------|------|
| Asymptotic inference derivation (detailed proof) | 001 | 2026-04-03 |
