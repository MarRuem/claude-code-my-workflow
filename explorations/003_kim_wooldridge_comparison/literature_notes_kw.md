# Literature Notes — Exploration 003

**Scope:** Kim & Wooldridge (2025), Kim & Wooldridge supplemental appendix, Roth (2023 Econometrica).
**Cross-reference:** `../001_inference_derivation/literature_notes_inference.md` for Callaway & Li (2019),
Athey & Imbens (2006), Fernández-Val et al. (2024), Cattaneo (2010).

---

## 1. Kim, B. & Wooldridge, J.M. (2025)

**Full title:** "Difference-in-Differences Estimator of Quantile Treatment Effect on the Treated"
**Journal:** JBES (forthcoming / 2025)
**File:** `master_supporting_docs/supporting_papers/Difference-in-Differences Estimator of Quantile Treatment Effect on the Treated.pdf`
**SA file:** `master_supporting_docs/supporting_papers/kim_wooldridge_Quantile_DiD2024_SA.pdf`

---

### 1.1 Estimand

QTT at quantile τ ∈ (0,1):

```
Δ(τ) = F_{Y^1|11}^{-1}(τ) − F_{Y^0|11}^{-1}(τ)
```

where `F_{Y^0|11}^{-1}(τ)` is the counterfactual quantile of the treated group absent treatment.
This is identical to the estimand of DDiD-RIF.

---

### 1.2 Identifying Assumption

**Assumption 1 (Distributional DiD / DDID):** For all y ∈ ℝ and x ∈ spt(X):

```
F_{Y|x,1,1}(y) − F_{Y|x,1,0}(y) = F_{Y|x,0,1}(y) − F_{Y|x,0,0}(y)
```

This is the common trend in CDFs — identical to DDiD-RIF's identifying condition (paper eq. 3.4
plus conditional-on-x strengthening from v4 Appendix B).

**Assumption 2 (Overlap):** ∃ c > 0 such that c ≤ p_{dt}(x) ≤ 1 − c for all x.

**Sampling:** Repeated cross-sections; within period t, draws (Y_i, D_i, X_i) are iid. Mixture
distribution λ·t·P[·|T=1] + (1-λ)(1-t)·P[·|T=0].

---

### 1.3 Identification Result

Under Assumptions 1–2 and the sampling structure (Theorem 1 + proof):

```
F_{Y^0|11}(y) = E[p_{11}(X)/p_{11} · (F_{Y|x,10}(y) + F_{Y|x,01}(y) − F_{Y|x,00}(y))]
```

This is eq. (3) in the paper, which v4 Appendix B paraphrases and reformulates in terms of
reweighting factors ω_j(x) = [p_0(x)/p_j(x)] · [p_j/p_0].

**Comparison with DDiD-RIF:** The same identification result underlies both approaches. DDiD-RIF
applies a RIF linearisation to extract the QTT directly; Kim & Wooldridge invert the estimated CDF.

---

### 1.4 Estimator

**Two-stage procedure:**

Stage 1: Estimate propensity scores p_{dt}(x) via multinomial logit sieve:
```
log(p_{dt}(x)/p_{11}(x)) = R_K(x)' γ_{K,dt}
```
where R_K(x) is a K-dimensional vector of basis functions (polynomials/splines), K = n^η
with η = 1/5 (splines) or η = 1/(2j+1) (power series).

Stage 2: Plug ĥ_{dt}(x) into the IPW moment condition and solve for counterfactual CDF:
```
F̂_{Y^0|11}(y) = (1/n) Σ_i [I_{i,11}/p̂_{11} + p̂_{11}(x_i)/p̂_{11} ·
                (I_{i,10}/p̂_{10}(x_i) + I_{i,01}/p̂_{01}(x_i) − I_{i,00}/p̂_{00}(x_i)) · 1(y_i ≤ y)]
```

QTT estimator:
```
Δ̂(τ) = F̂_{Y|11}^{-1}(τ) − F̂_{Y^0|11}^{-1}(τ)
```
where F̂_{Y^0|11}^{-1}(τ) is the left-inverse (empirical quantile function) of the estimated CDF.

**Key feature:** No density estimation required. The estimator works directly with CDFs.

---

### 1.5 Asymptotic Theory

**Theorem 2 (Uniform consistency):**
||F̂_{Y^0|11}(·) − F_{Y^0|11}(·)||_∞ = o_P(1)

Under regularity conditions including: p_{dt}(x) K-times differentiable, x continuously
distributed with bounded support, K = n^η.

**Theorem 3 (Weak convergence):**
√n(F̂_{Y^0|11}(·) − F_{Y^0|11}(·)) ⟹ G(·) in L²

Gaussian process with covariance E[ψ(y₁)ψ(y₂)'] where ψ is the influence function for the
IPW moment condition (see §1.6 below and SA Appendix C.5–C.6).

**Corollary 3 (Weak convergence of QF):** Uniform consistency of F̂^{-1} on compact τ-intervals.

**Corollary 4 (Limiting distribution of QTT):**
√n(Δ̂(τ) − Δ(τ)) ⟹ G(τ) in L²

**Theorem 4 (Semiparametric efficiency):** The estimator achieves the semiparametric efficiency
bound. The efficient influence function is derived using Newey (1994)'s approach for estimated
nuisance parameters (propensity scores).

**Rate:** The estimator achieves the √n rate despite having a nonparametric first stage. The
sieve propensity score estimation contributes a term to the influence function (SA Appendix C.5)
but does not slow the overall rate.

**Contrast with DDiD-RIF:** DDiD-RIF achieves √n rate for γ̂ but requires density estimation
for the QTT ratio. The density converges at the slower √(nh) rate (FFL 2009 Supplement, Thm 3;
see Exploration 001, Issue 1). Kim & Wooldridge avoid density estimation entirely by working with
CDFs throughout.

---

### 1.6 Influence Function Structure

For the counterfactual CDF at y, the influence function of F̂_{Y^0|11}(y) is (SA App. C.5):

```
ψ_i(y) = g_i(F_0, p_0, y)
         + E[∂g_i/∂p_{11}](I_{i,11} − p_{0,11})
         + E[∂g_i/∂p_{−11}(x_i)|x_i](I_{i,−11} − p_{0,−11}(x_i))
```

where the last two terms are Newey (1994) corrections for the estimated propensity scores.
The correction is a generated-parameter adjustment (same conceptual structure as the Bahadur
representation correction in DDiD-RIF, Steps 2a–2g of Exploration 001 Theorem 3.1).

**Key insight for Exploration 001 Issue 6:** When DDiD-RIF uses WLS with estimated weights
ω̂_j(x), an analogous correction enters the influence function of the WLS estimator. Kim &
Wooldridge's SA Appendix C.5–C.6 provides the template for deriving this correction.

---

### 1.7 Monotonicity Testing (Section 3.4)

Three CCK tests (Chernozhukov, Chetverikov & Kato) for monotonicity of F̂_{Y^0|11}:

- **CCK1:** All pairs of grid points (best power, proposed by authors)
- **CCK2:** Adjacent pairs only, bootstrap
- **CCK3:** Adjacent pairs, analytic

DDID assumption implies monotonicity of F̂_{Y^0|11} in y — testable pre-condition.

---

### 1.8 Simulation Design (Section 4.2)

**DGP:** Histogram densities over three bins [0,1), [1,2), [2,3).
Treatment assignment: P(d=1|x) = 0.5 + 0.1x, x ∼ U[0,1].
Sample sizes: n ∈ {250, 500, 1000}, B = Monte Carlo reps.

**Design 1:** DDID assumption satisfied. Bin probabilities chosen so CDF shifts are equal across
groups.

**Design 2:** DDID assumption violated. First-bin density of control group is −0.1 − 0.1x for
some x (negative, hence unphysical — intended to stress-test the monotonicity test).

**Table 2 results (Design 1):** Bias decreases with n; RMSE ∈ [0.177, 0.825] across quantiles
and n; 95% coverage rates mostly > 93%. Method rejects zero QTT at higher percentiles.

**Relevance for our simulation:** Implement the DGP in R and run IPW-DDiD-RIF (v4 App. B)
rather than their two-stage sieve estimator. Goal: assess performance under a DGP designed for
a closely related estimator.

---

### 1.9 Connection to v4 Appendix B

v4 Appendix B (`paper/ARCHIVE_v4/sections/A2_reweighting_appendix.tex`) essentially paraphrases
Kim & Wooldridge (2021, earlier WP version = this paper's cite `kim2021`) and derives the WLS
reweighting scheme for DDiD-RIF. Key chain:

1. Identification result (eq. B.2) = Kim & Wooldridge Theorem 1
2. Reweighting factors ω_j(x) = [p_0(x)/p_j(x)] · [p_j/p_0] = reformulation of same IPW structure
3. IPW-DDiD-RIF = WLS with weights ω̂_j(x) in the distribution regression (eq. B.15)
4. Kernel density denominator f̂_{Y|11}(q̂_{τ|11}) unchanged (post-treatment treated group, no reweighting)

Missing in v4 App. B: asymptotic theory for the WLS estimator. → Issue 6 in Exploration 001.

---

## 2. Kim & Wooldridge — Supplemental Appendix (SA)

**File:** `master_supporting_docs/supporting_papers/kim_wooldridge_Quantile_DiD2024_SA.pdf`

Key sections:
- **SA Appendix C.1–C.4:** Proofs of main theorems (consistency, weak convergence)
- **SA Appendix C.5:** Influence function derivation for IPW moment condition
- **SA Appendix C.6:** Newey (1994) correction for sieve propensity score estimation
- **SA Appendix D:** Additional Monte Carlo results (extended Table 2)
- **SA Appendix E:** Extension to multiple periods / staggered adoption

**Template for Issue 6:** The structure of SA Appendix C.5–C.6 is the exact template needed to
derive the asymptotic theory for IPW-DDiD-RIF. The argument:
1. Write out the WLS estimating equation for γ̂^{WLS}
2. Linearize around true weights ω_j(x_0)
3. Show the correction term vanishes at rate o_P(n^{-1/2}) if propensity scores converge fast enough
4. Conclude γ̂^{WLS} has the same limiting distribution as the oracle WLS (with known weights),
   modulo a bias term that needs to be characterized

---

## 3. Roth, J. (2023, Econometrica)

**Full title:** "When Is Parallel Trends Sensitive to Functional Form?"
**Journal:** Econometrica 91(2):737–747
**File:** `master_supporting_docs/supporting_papers/Econometrica - 2023 - Roth - When Is Parallel Trends Sensitive to Functional Form.pdf`

**Note:** This is the paper Kim & Wooldridge critique (Section 2.3, Proposition 2). It is *not*
the Roth & Sant'Anna (2023) distributional DiD paper (which is a separate paper,
`roth_santanna_distrdid2022.pdf`).

---

### 3.1 Main Result (Relevant to Exploration 003)

Roth (2023) shows that parallel trends is **sensitive to functional form** in a precise sense:
if parallel trends holds for the outcome variable Y, it does NOT generally hold for a nonlinear
transformation g(Y) (e.g., log(Y)) — and vice versa.

The key result (relevant here): distributional parallel trends in CDFs F_{Y|dt} holds if and only
if the underlying population can be partitioned into subpopulations with *randomly assigned*
treatment status (loosely). This makes the distributional DiD assumption very strong in Roth's
framing.

---

### 3.2 Kim & Wooldridge's Critique (Section 2.3, Proposition 2)

Kim & Wooldridge argue Roth's characterization is too pessimistic. Their Proposition 2 shows:

**DDID holds if and only if** the net temporal changes in the Radon-Nikodym density are common
across groups:

```
dF_{Y|1,1}/dF_{Y|0,1} = dF_{Y|1,0}/dF_{Y|0,0}   (as measures)
```

This is a weaker and more interpretable condition than the "random assignment" characterization
in Roth. It does not require the population to partition into randomly-assigned subgroups; it
only requires the *ratio* of group-specific measures to be time-invariant.

**Practical implication:** DDID is more plausible than Roth's framing suggests. In particular,
it allows for compositional changes over time (groups can differ in covariate distributions
across periods) as long as the relative density ratio is stable.

---

### 3.3 Implications for this Paper's DGPs

| DGP | Roth (2023) framing | Kim/Wooldridge DDID | Notes |
|-----|--------------------|--------------------|-------|
| DGP 1 (mixture model, DDiD holds) | Might flag as requiring random assignment | DDID satisfied — Radon-Nikodym ratio is constant | ✓ |
| DGP 2 (rank-invariant, QDiD holds, DDiD violated) | DDID fails → distributional PT fails | DDID fails | ✓ consistent |
| DGP 3 (pure location shift, both hold) | Could be framed as random assignment | DDID satisfied (location shift preserves R-N ratio) | ✓ |
| DGP 4 (heteroskedastic, neither holds) | DDID fails | DDID fails | ✓ consistent |

**Working out this three-way comparison** (Roth conditions → K&W DDID → paper DGPs) is Part 1.3
of the analytical comparison in `comparison_notes.md`.

---

### 3.4 Link to This Paper's Positioning

The paper currently cites Roth & Sant'Anna in the context of functional form sensitivity. After
Exploration 003, a short paragraph should:

1. Acknowledge Roth (2023) and the concern about distributional parallel trends being "strong"
2. Cite Kim & Wooldridge Proposition 2 as a constructive counterpoint
3. Position DDiD-RIF's identifying assumption as the same DDID condition, with Proposition 2's
   Radon-Nikodym characterization providing the cleanest interpretation

---

## Summary Comparison Table

| Aspect | Kim & Wooldridge (2025) | DDiD-RIF (this paper) | Roth (2023) |
|--------|------------------------|-----------------------|-------------|
| Main contribution | Nonparametric QTT estimator + semiparametric efficiency | Regression-based QTT approximation + pooled RIF bias analysis | Sensitivity of PT to functional form |
| Identifying condition | DDID (CDF common trend) | DDID (same) | Distributional PT = random assignment (pessimistic) |
| Estimator | 2-stage IPW + CDF inversion | OLS/WLS on RIF-transformed outcomes | — |
| Rate | √n (efficient) | √n for γ̂, √(nh) for ratio | — |
| Density estimation | Not required | Required (f_{Y\|11} in denominator) | — |
| Approximation error | None (exact) | O(Δ²) first-order error | — |
| Computational cost | High | Low | — |
| Software | Stata (described in paper) | R (this paper) | — |
