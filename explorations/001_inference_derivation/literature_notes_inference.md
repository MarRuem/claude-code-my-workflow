# Literature Notes — Asymptotic Inference for Distributional DiD
## Extraction for DDiD-RIF Inference Derivation

**Compiled:** 2026-04-04
**Purpose:** Detailed mathematical notes on inference results from four key papers, extracted for use in the DDiD-RIF asymptotic theory appendix (Exploration 001).
**Papers covered:**
1. Callaway & Li (2019, QE) — `callaway_li_qte.pdf`
2. Athey & Imbens (2006, Econometrica) — `athey2006.pdf`
3. Fernández-Val et al. (2024, IZA DP 17078) — `vella_etal2024_distr_DiD.pdf`
4. Cattaneo (2010, JE) — `cattaneo_2010.pdf`

---

## 0. The DDiD-RIF Estimator (Reference Point)

The DDiD-RIF estimator estimates the quantile treatment effect on the treated (QTT) at quantile τ:

```
QTT_τ = -γ_τ^DR / f_{Y|11}(q_{τ|11})
```

where:
- `q_{τ|11}` = τ-th quantile of Y in the treated post-period group (G=1, T=1), estimated as the sample quantile `q̂_{τ|11}` — a **generated regressor**
- `γ_τ^DR` = DiD coefficient from OLS of `1[Y_i ≤ q̂_{τ|11}]` on (1, D_i, T_i, D_i·T_i)
- `f_{Y|11}(q_{τ|11})` = density of Y in group (1,1) evaluated at the quantile, estimated by kernel density `f̂_{Y|11}`

The central theoretical questions are:
1. What assumptions are needed for identification and `√n`-consistency?
2. How does the density `f_{Y|11}(q_{τ|11})` enter the asymptotic variance?
3. How does the generated regressor `q̂_{τ|11}` create first-step estimation error propagation?
4. Is a uniform (functional) CLT needed, or is pointwise sufficiency enough?
5. What variance estimator and bootstrap procedure are valid?

---

## 1. Callaway & Li (2019, Quantitative Economics)

### 1.1 Setting

- **Data:** Panel (same units observed in t-1 and t); two groups D ∈ {0,1}; two periods t-1, t
- **Treatment:** Only D=1 group treated in period t
- **Estimand:** `QTT(τ) = F_{Y_1t|D=1}^{-1}(τ) - F_{Y_0t|D=1}^{-1}(τ)` — quantile of treated potential outcome minus quantile of untreated counterfactual potential outcome, both for the treated group in period t

### 1.2 Identifying Assumption

**Assumption 2.1 — Distributional Difference in Differences:**
```
F_{ΔY_0t|D=0}(δ) = F_{ΔY_0t|D=1}(δ)  for all δ ∈ ℝ
```
where `ΔY_0t = Y_0t - Y_0,t-1` is the change in untreated potential outcomes.

**Interpretation:** Parallel trends at the level of the **distribution of changes** in untreated outcomes. Both groups would have experienced the same distribution of changes from t-1 to t in the absence of treatment.

**Comparison to DDiD-RIF assumption:**
- DDiD-RIF assumes: `F_{Y_0|11}(y) - F_{Y_0|10}(y) = F_{Y_0|01}(y) - F_{Y_0|00}(y)` for all y — parallel trends in the **level distribution** of untreated outcomes (CDF of Y levels, not CDF of changes ΔY)
- Callaway-Li is **neither stronger nor weaker** than DDiD-RIF parallel trends
- They are identified from different data structures: Callaway-Li uses the serial correlation structure of panel data (changes within treated units), while DDiD-RIF uses cross-group comparisons of level distributions
- Key difference: Callaway-Li Assumption 2.1 involves `ΔY`; DDiD uses `Y` levels

**Copula Stability Assumption (used with panel data, for a richer model):**
```
C_{ΔY_0t, Y_0,t-1|D=1}(u,v) = C_{ΔY_0t-1, Y_0,t-2|D=1}(u,v)
```
The copula between the period-t change and the lagged outcome level is stable over time for the treated group. This allows identification of the full counterfactual distribution using only data on the treated group's serial dependence structure.

### 1.3 Two-Step Estimator

**Step 1:** Construct pseudo-observations of the counterfactual untreated outcome for treated units in period t:
```
Ỹ_{it} = F_{ΔY_{t-1}|D=1}^{-1}(F_{ΔY_0t|D=0}(ΔY_0t,i)) + F_{Y_{t-1}|D=1}^{-1}(F_{Y_0,t-2|D=1}(Y_i,t-2))
```
This uses:
- `F_{ΔY_0t|D=0}` — CDF of control-group changes in period t (estimated from controls)
- `F_{ΔY_{t-1}|D=1}^{-1}` — quantile function of treated-group changes in period t-1
- `F_{Y_{t-1}|D=1}^{-1}` — quantile function of treated-group period t-1 levels
- `F_{Y_0,t-2|D=1}` — CDF of treated-group period t-2 levels

**Step 2:** Counterfactual CDF: `F̂_{Y_0t|D=1}(y) = (1/N_1) Σ_{D_i=1} 1{Ỹ_{it} ≤ y}`

**Step 3:** `QTT̂(τ) = F̂_{Y_1t|D=1}^{-1}(τ) - F̂_{Y_0t|D=1}^{-1}(τ)` — difference of sample quantiles.

### 1.4 Main Asymptotic Result

**Theorem 2 — Uniform Gaussian Process Convergence:**
```
√n (QTT̂(τ) - QTT(τ))  →_d  G̃_1(τ) - G̃_0(τ)   in ℓ^∞(T)
```
where T is a compact interval of quantile levels, and:
```
G̃_1(τ) = G_1(F_{Y_1t|D=1}^{-1}(τ)) / f_{Y_1t|D=1}(F_{Y_1t|D=1}^{-1}(τ))
G̃_0(τ) = G_0(F_{Y_0t|D=1}^{-1}(τ)) / f_{Y_0t|D=1}(F_{Y_0t|D=1}^{-1}(τ))
```
G_1 and G_0 are zero-mean Gaussian processes. The limiting process is a Brownian bridge scaled by density. Note:

**The density `f_{Y_0t|D=1}` of the treated group's counterfactual untreated outcome appears in the denominator of the limiting process.** This is the analogue of `f_{Y|11}` in DDiD-RIF (since `F_{Y_0t|D=1}` is the counterfactual distribution for the treated group).

**Convergence mode:** UNIFORM over τ ∈ T — this is stronger than pointwise normality and is needed for inference on QTT curves, confidence bands, and specification tests.

### 1.5 Proof Structure and Key Lemmas

**Proof route:** Proposition 3 (functional CLT for observed empirical processes) → Lemmas B.1–B.4 (Hadamard differentiability of composed maps) → Proposition 4 (joint Gaussian process for observed and counterfactual treated-group outcomes, accounting for pseudo-observation estimation error) → Theorem 2 (apply Hadamard differentiability of quantile map).

**Lemma B.1 — Hadamard differentiability of quantile map under composition:**
The map `Ψ: (F_3, F_4) → F_3^{-1} ∘ F_4` is Hadamard differentiable at `(F_30, F_40)` (tangentially to continuous functions). The derivative at direction `(ψ_1, ψ_2)` is:
```
Ψ'_{(F_30,F_40)}(ψ_1, ψ_2) = (ψ_2 - ψ_1 ∘ F_30^{-1} ∘ F_40) / (f_30 ∘ F_30^{-1} ∘ F_40)
```
**This is the key formula:** the density `f_30` of the reference distribution appears in the denominator. For DDiD-RIF, `F_30 = F_{Y_0t|D=1}` (counterfactual) and the derivative gives the density-division term.

**Lemma B.4 — Hadamard differentiability of the full pseudo-observation map:**
The map `φ(F) = P(F_1^{-1}(F_2(U_2)) + F_3^{-1}(F_4(U_4)) ≤ y)` is Hadamard differentiable — the density `f_{U_2|U_4}` and the group densities all appear in the derivative, capturing the generated-regressor correction.

**Standard Hadamard differentiability of quantile inversion (van der Vaart & Wellner 1996, Lemma 3.9.23(ii)):**
`F → F^{-1}(τ)` is Hadamard differentiable at F in direction ψ with derivative `-ψ(F^{-1}(τ)) / f(F^{-1}(τ))`. This is the fundamental result used in all four papers.

### 1.6 Generated Regressor Handling

The pseudo-observations `Ỹ_{it}` are constructed from estimated CDFs. The estimation error propagates into `F̂_{Y_0t|D=1}`. The full correction enters through:
- The Hadamard derivative of `φ` (Lemma B.4), which involves `f_{ΔY_{t-1}|D=1}` and `f_{Y_0,t-2|D=1}` evaluated at the relevant quantiles
- The second term in G_0 in Theorem 2

The key insight is that because all estimated CDFs converge at rate `√n` (Donsker), and the quantile map is Hadamard differentiable, the first-step uncertainty propagates into the limit at the same `√n` rate — there is no slower-rate contamination.

### 1.7 Bootstrap

**Theorem 3 — Bootstrap Validity:**
```
√n (QTT̂*(τ) - QTT̂(τ))  →_d*  G̃_0(τ) - G̃_1(τ)   in probability
```
Proof uses: (a) Donsker property of the indicator class (VdV&W 3.6.1 — bootstrap for Donsker classes), (b) fact that all maps involved are Hadamard differentiable, (c) continuous mapping theorem. The empirical bootstrap (resample units with replacement) is valid. No special correction needed for the pseudo-observation step.

### 1.8 Relevance for DDiD-RIF

- The density `f_{Y_0t|D=1}(q_{τ|D=1})` in Lemma B.1 corresponds exactly to `f_{Y|11}(q_{τ|11})` in DDiD-RIF
- The Hadamard differentiability argument of the quantile map is directly applicable to the DDiD-RIF ratio estimator
- The Donsker argument for the indicator `1[Y_i ≤ q]` class applies verbatim to the DDiD-RIF distribution regression step
- The uniform (not pointwise) convergence is needed if DDiD-RIF is used to estimate QTT curves across τ ∈ T

---

## 2. Athey & Imbens (2006, Econometrica)

### 2.1 Setting

- **Data:** Repeated cross-sections or panel; two groups G ∈ {0,1}; two periods T ∈ {0,1}; four cells (g,t) ∈ {(0,0), (0,1), (1,0), (1,1)}
- **Structural model:** `Y = h(U, T)` where h is strictly increasing in U (monotone production function) and U is independent of T conditional on G
- **Estimands:** Mean CIC effect `τ^CIC = E[Y_{11}] - E[h(U,1)|G=1]`; quantile CIC effect `τ_q^CIC = F_{Y_{11}}^{-1}(q) - F_{Y^N,11}^{-1}(q)`

### 2.2 Identifying Assumptions (Continuous CIC)

**Assumption 3.1 — Monotonicity:** h(u,t) strictly increasing in u.

**Assumption 3.2 — Time Invariance:** `U ⊥ T | G` — the distribution of the unobserved component U is the same in both periods within each group.

**Assumption 3.3 — Support:** `Support(Y_{10}) ⊆ Support(Y_{00})` — the support of treated baseline outcomes is contained in the support of control baseline outcomes.

**Assumption 3.4 (for nonparametric identification):** h and G are such that F_{Y_{10}} is absolutely continuous with strictly positive density on its support.

**Comparison to DDiD-RIF:**
- CIC assumptions are fundamentally different from DDiD parallel trends. CIC allows arbitrary heterogeneity in h(u,t) across groups and times; it only requires U ⊥ T|G and monotonicity
- CIC assumptions are **invariant to monotone transformations of Y** — this is a key advantage over DDiD-RIF, whose parallel trends assumption in CDFs is sensitive to the scale of Y
- CIC is strictly more general than the standard mean-linear DiD model
- However, CIC requires the monotone production function structure, which is not needed in DDiD-RIF

**Counterfactual identification:**
```
F_{Y^N_{11}}(y) = F_{Y_{10}}(F_{Y_{00}}^{-1}(F_{Y_{01}}(y)))
```
The control group's CDF change maps the treated baseline distribution to the treated counterfactual. The counterfactual quantile is:
```
k^CIC(Y_{10}) = F_{Y_{01}}^{-1}(F_{Y_{00}}(Y_{10}))
```

### 2.3 Estimator

**Mean CIC:** `τ̂^CIC = (1/N_{11}) Σ Y_{11,i} - (1/N_{10}) Σ F̂_{Y_{01}}^{-1}(F̂_{Y_{00}}(Y_{10,i}))`

**Quantile CIC:** `τ̂_q^CIC = F̂_{Y_{11}}^{-1}(q) - F̂_{Y_{01}}^{-1}(F̂_{Y_{00}}(F̂_{Y_{10}}^{-1}(q)))`

Empirical CDFs used throughout; density estimated by difference quotient (Footnote 31):
```
f̂_{Y,gt}(y) = [F̂_{Y,gt}(y + N^{-1/3}) - F̂_{Y,gt}(y)] / N^{-1/3}
```
This achieves uniform consistency without requiring kernel bandwidth selection.

### 2.4 Main Asymptotic Results

**Theorem 5.1 — Asymptotic normality of mean CIC:**
```
√N (τ̂^CIC - τ^CIC) →_d N(0, V^p/α_00 + V^q/α_01 + V^r/α_10 + V^s/α_11)
```
where α_{gt} = lim N_{gt}/N (group-time proportions).

**Four variance components from four cells:**

The estimator has an asymptotically linear representation:
```
τ̂^CIC = τ^CIC + (1/N_00) Σ p(Y_{00,i}) + (1/N_01) Σ q(Y_{01,i})
         + (1/N_10) Σ r(Y_{10,i}) + (1/N_11) Σ s(Y_{11,i}) + o_p(N^{-1/2})
```

**Influence functions (equations 37-40 from Section 5):**
```
P(y,z) = [1{y ≤ z} - F_{Y,00}(z)] / f_{Y,01}(F_{Y,01}^{-1}(F_{Y,00}(z)))
Q(y,z) = -[1{F_{Y,01}(y) ≤ F_{Y,00}(z)} - F_{Y,00}(z)] / f_{Y,01}(F_{Y,01}^{-1}(F_{Y,00}(z)))
p(y)   = E[P(Y_{10}, y)]  (integrate out Y_{10})
q(y)   = E[Q(Y_{01}, y)]  (integrate out Y_{01})
r(y)   = F_{Y,01}^{-1}(F_{Y,00}(y)) - E[F_{Y,01}^{-1}(F_{Y,10}(Y_{10}))]
s(y)   = y - E[Y_{11}]
```

**Key observation:** `f_{Y,01}` — the density of the CONTROL POST-PERIOD distribution — appears in P and Q because it is the denominator of the Hadamard derivative of the quantile map `F_{Y,01}^{-1}`. This is the denominator in the counterfactual CDF inversion. In DDiD-RIF, the analogous quantity is `f_{Y|11}` — the density of the TREATED POST-PERIOD distribution.

**Theorem 5.3 — Asymptotic normality of quantile CIC:**
```
√N (τ̂_q^CIC - τ_q^CIC) →_d N(0, V_q^p/α_00 + V_q^q/α_01 + V_q^r/α_10 + V_q^s/α_11)
```

**Influence functions for quantile CIC (equation 41-44):**
```
p_q(y) = [1{y ≤ F_{Y,10}^{-1}(q)} - F_{Y,00}(F_{Y,10}^{-1}(q))]
          / f_{Y,01}(F_{Y,01}^{-1}(F_{Y,00}(F_{Y,10}^{-1}(q))))
r_q(y) = -[f_{Y,00}(F_{Y,10}^{-1}(q)) / (f_{Y,01}(F_{Y,01}^{-1}(F_{Y,00}(F_{Y,10}^{-1}(q)))) · f_{Y,10}(F_{Y,10}^{-1}(q)))]
          × (1{F_{Y,10}(y) ≤ q} - q)
s_q(y) = -(1/f_{Y,11}(F_{Y,11}^{-1}(q))) × (1{y ≤ F_{Y,11}^{-1}(q)} - q)
```

**Key observation for DDiD-RIF:**
- `s_q(y)` is the **standard quantile influence function** — identical to the Bahadur representation influence function for the sample quantile of the Y_{11} group. This is exactly the IF for the numerator of DDiD-RIF's denominator (the `f_{Y|11}` term)
- `r_q(y)` shows how the density `f_{Y,10}` of the treated baseline group enters via the quantile map applied to the treated baseline — analogous to how `q̂_{τ|11}` is estimated from the treated post-period sample
- **The density `f_{Y,11}(F_{Y,11}^{-1}(q))` in `s_q` is exactly `f_{Y|11}(q_{τ|11})` — the term in DDiD-RIF's denominator**

**Panel data (Theorem 5.5):** Additional cross-terms `C^{pq}` and `C^{rs}` appear due to within-unit correlation. `C^{rs} = Covar(k(Y_{10}), Y_{11}) = E[r(Y_{10}) · s(Y_{11})]`. For repeated cross-sections (DDiD-RIF's standard case), these cross-terms vanish and the four variance components are additive.

### 2.5 Proof Structure (Appendix A, now fully read)

**Lemma A.2:** `sup_y N^δ |F̂_Y(y) - F_Y(y)| →_p 0` for any δ < 1/2 — uniform convergence of empirical CDF at rate faster than n^{-1/2}.

**Lemma A.3:** `sup_q N^δ |F̂_Y^{-1}(q) - F_Y^{-1}(q)| →_p 0` for any δ < 1/2 — uniform convergence of quantile function at same rate. Proof uses Lemma A.2 and the Stute (1982) oscillation bound.

**Lemma A.4 (Stute 1982):** Controls the modulus of continuity of the empirical process:
```
ω(a) = sup_{0≤y≤1, 0≤x≤a, x+y≤1} N^{1/2} |[F̂_Y(y+x) - F̂_Y(y)] - [F_Y(y+x) - F_Y(y)]|
```
This bounds increments of the empirical process — essential for showing that replacing `F_{Y,00}(y)` by `F̂_{Y,00}(y)` in the argument of `F_{Y,01}^{-1}(·)` introduces only o_p(1) error.

**Lemma A.5 — Uniform Convergence:** For 0 < η < 3/4 and δ > max(2η-1, η/2):
```
sup_{y∈Y, x≤N^{-δ}, x+y∈Y} N^η |[F̂_Y(y+x) - F̂_Y(y)] - [F_Y(y+x) - F_Y(y)]| →_p 0
```

**Lemma A.6 — Asymptotic Linearity of Quantile Estimator:** For 0 < η < 5/7:
```
sup_{q∈[0,1]} N^η |F̂_Y^{-1}(q) - F_Y^{-1}(q) + (1/f_Y(F_Y^{-1}(q)))(F̂_Y(F_Y^{-1}(q)) - q)| →_p 0
```
This is the **Bahadur representation at the uniform rate** — the key linearisation result. The density `f_Y(F_Y^{-1}(q))` appears explicitly as the denominator of the first-order approximation. This is the Athey-Imbens analogue of the standard Bahadur representation.

**Lemma A.8 — Consistency and Asymptotic Linearity:**
```
(1/N_{10}) Σ F̂_{Y,01}^{-1}(F̂_{Y,00}(Y_{10,i})) →_p E[F_{Y,01}^{-1}(F_{Y,00}(Y_{10}))]
```
and the asymptotic linear representation:
```
N^{1/2}[(1/N_{10}) Σ F̂_{Y,01}^{-1}(F̂_{Y,00}(Y_{10,i})) - E[F_{Y,01}^{-1}(F_{Y,00}(Y_{10}))] - μ̂^p - μ̂^q - μ̂^r] = o_p(1)
```
The proof decomposes the error into three terms (A.5), (A.6), (A.7) and shows each is o_p(1). Term (A.6) is bounded using Lemma A.6 (Bahadur linearisation) — the density `f_{Y,01}(F_{Y,01}^{-1}(F_{Y,00}(y)))` appears in the denominator throughout.

**Lemma A.9 — Asymptotic Normality:**
```
√N [(1/N_{10}) Σ F̂_{Y,01}^{-1}(F̂_{Y,00}(Y_{10,i})) - E[F_{Y,01}^{-1}(F_{Y,10}(Y_{10}))]]
→_d N(0, V^p/α_00 + V^q/α_01 + V^r/α_10)
```
Follows from Lemma A.8 + CLT applied to the three independent sample averages μ̂^p, μ̂^q, μ̂^r.

**Proof of Theorem 5.1:** Apply Lemmas A.8 and A.9 for the counterfactual term; independence of Y_{11} from the rest gives the additional V^s/α_11 term.

**Proof of Theorem 5.2 (Variance estimator consistency):** Three steps:
1. Uniform consistency of `f̂_{Y,gt}(y)` (difference quotient estimator) — uses Lemma A.5 and continuity of the derivative of f
2. Uniform consistency of `P̂(y_00, y_10)` — uses Lemma A.11 (composition of uniformly convergent functions with continuous derivative)
3. Consistency of `V̂^p` — uses LLN applied to `(1/N_00) Σ P̂(Y_{00,i}, Y_{10,j})^2`

### 2.6 Key Technical Observations

**Proof does NOT use Donsker/VdV&W:** Unlike Callaway-Li, the Athey-Imbens proof uses the Stute (1982) oscillation bound + Bahadur linearisation (Lemma A.6) + CLT. The proof is self-contained and does not invoke the abstract empirical process theory from van der Vaart & Wellner (1996). Both approaches are valid; the Callaway-Li/VdV&W approach is more elegant; the Athey-Imbens/Bahadur approach is more explicit.

**The density enters via Lemma A.6** (the uniform Bahadur representation), which shows that `F̂^{-1}(q) - F^{-1}(q) ≈ -(1/f(F^{-1}(q)))(F̂(F^{-1}(q)) - q)`. This is the linearisation that makes the density appear in the influence functions.

**The generated-regressor problem is resolved** by showing (in Lemma A.8) that the combined estimator `F̂_{Y,01}^{-1}(F̂_{Y,00}(Y_{10,i}))` has an asymptotically linear representation with three components — one from each of the three groups used in estimation. The error from plugging in `F̂_{Y,00}` instead of `F_{Y,00}` in the argument of `F̂_{Y,01}^{-1}` is controlled using Lemma A.5 (uniform continuity bound on empirical increments).

### 2.7 Multiple Groups and Periods (Section 6)

**Theorem 6.2:** With J groups and multiple time periods, the stacked estimator `k̂_J = (k̂_{g_0,g_1,t_0,t_1})` satisfies:
```
√N (k̂_J - κ_J) →_d N(0, V_J)
```
Each component has the same four-group variance decomposition as in the 2×2 case. The covariance between different components of k̂_J (25 cases listed in Appendix B) involves cross-products of the influence functions.

**Theorem 6.3 — Combined estimator:**
```
√N (τ̂_I^CIC - τ_I^CIC) →_d N(0, (A'V_J^{(-)} A)^{-1})
```
where A is the matrix mapping the κ_J vector into τ_I^CIC. The Moore-Penrose inverse V_J^{(-)} is used because V_J may be rank-deficient.

---

## 3. Fernández-Val, Hull, Laage & Vella (2024, IZA DP 17078)

### 3.1 Setting and Estimator

- **Data:** Repeated cross-sections; two groups (treated, control); two periods (pre, post); standard 2×2 DiD setup
- **Estimator:** Distribution Regression DiD (DR-DiD)

**Distribution regression model:**
```
F_{Y_0|G,T}(y|g,t) = Λ(α(y) + β(y)t + γ(y)g + δ(y)gt)
```
where Λ is an invertible CDF link function (identity, logit, or probit).

**Fitted at each threshold y** by (logit/probit) MLE for the saturated model; counterfactual identified by:
```
F̂_{Y_0|G,T}(y|1,1) = Λ[Λ^{-1}(F̂_{Y|G,T}(y|1,0)) + Λ^{-1}(F̂_{Y|G,T}(y|0,1)) - Λ^{-1}(F̂_{Y|G,T}(y|0,0))]
```

### 3.2 Identifying Assumption

**Assumption 1 [No-interaction]:** `δ(y) = 0` for all y ∈ ℝ in the saturated model.

**Written as parallel trends in Λ^{-1}(F) space:**
```
Λ^{-1}(F_{Y_0|G,T}(y|1,1)) - Λ^{-1}(F_{Y_0|G,T}(y|1,0))
= Λ^{-1}(F_{Y_0|G,T}(y|0,1)) - Λ^{-1}(F_{Y_0|G,T}(y|0,0))
```

**Comparison to DDiD-RIF:**
- With **identity link** (Λ = identity): this reduces exactly to `F_{Y_0|11}(y) - F_{Y_0|10}(y) = F_{Y_0|01}(y) - F_{Y_0|00}(y)` — which IS the DDiD-RIF parallel trends assumption. So DDiD-RIF is the identity-link special case of DR-DiD
- With **logit/probit link**: the assumption is invariant to monotone transformations of Y — a stronger invariance property than the identity-link assumption. DDiD-RIF's parallel trends assumption (in CDFs with identity link) is NOT transformation-invariant
- Roth & Sant'Anna (2023): the standard parallel trends `F_{Y_0|11}(y) - F_{Y_0|10}(y) = F_{Y_0|01}(y) - F_{Y_0|00}(y)` is DIFFERENT from the DR no-interaction assumption with nonlinear links. The authors argue for nonlinear links to avoid tail problems with the linear probability model

### 3.3 Inference

**Bootstrap only** (Algorithm 3 — Bayesian/weighted bootstrap):
1. Draw i.i.d. weights `W_i ~ Exp(1)` for each unit i (or cluster)
2. Use the same weight for all observations of the same unit (panel structure)
3. Refit the full DR model with these weights
4. Repeat B times; use empirical quantiles of bootstrap distribution for CIs

**No formal asymptotic normality theorem is derived for the DR-DiD estimator.** The paper relies on bootstrap for inference, noting that the bootstrap is expected to be valid under standard regularity conditions for MLE-based estimators.

**Density division:** Not directly addressed as a theoretical issue. The QTE is obtained by inversion of the estimated CDFs; density only enters implicitly through the quantile inversion (as in all papers). The authors sidestep the density estimation problem by using the bootstrap.

### 3.4 Relation to CIC and DDiD-RIF

- **CIC (Athey-Imbens) vs DR-DiD (Vella et al.):** The CIC assumptions imply specific restrictions on the DR model coefficients. DR-DiD is simpler to implement because it does not require estimating the transformation φ.
- **DDiD-RIF vs DR-DiD:** DDiD-RIF is exactly the DR-DiD with identity link, evaluated at a single threshold y = q̂_{τ|11}. The ratio structure `-γ̂_τ^DR / f̂_{Y|11}(q̂_{τ|11})` converts the distribution effect to a quantile effect via the delta method (density division = Hadamard derivative of the quantile inversion map).
- **Tail problems with identity link:** When y is in the tails, the linear probability model can produce fitted probabilities outside [0,1]. Nonlinear links (logit/probit) avoid this. This is a practical argument for the DR-DiD over DDiD-RIF for extreme quantiles.

---

## 4. Cattaneo (2010, Journal of Econometrics)

### 4.1 Setting

- **Data:** Cross-section; multi-valued treatment T ∈ {0, 1, ..., J} under selection on observables
- **Assignment ignorability:** `Y(t) ⊥ T | X` (conditional independence given covariates X)
- **Estimands:**
  - MMTE: `μ_t = E[Y(t)]` — marginal mean treatment effect
  - MQTE: `q_t(τ) = F_{Y(t)}^{-1}(τ)` — marginal quantile treatment effect

### 4.2 Moment Condition for MQTE

The MQTE q_t*(τ) is defined by the moment condition:
```
E[m(Y(t); q_t*(τ))] = 0   where   m(Y(t); q) = 1{Y(t) ≤ q} - τ
```

This is a non-smooth moment condition (indicator function is not differentiable in q) — the same non-smoothness that appears in DDiD-RIF.

### 4.3 Efficient Influence Function and SPEB

**Theorem 1 — EIF and SPEB:**
The efficient influence function for β* (vector including all q_t*(τ)) is:
```
Ψ(y,t,x; β*, p*, e*(β*)) = -(Γ*' V*^{-1} Γ*')^{-1} Γ*' V*^{-1} ψ(y,t,x; β*, p*, e*(β*))
```
where ψ is the (uncentered) moment function and Γ* is the gradient matrix.

**Gradient matrix for MQTE:**
By Leibniz's rule, differentiating the moment condition `E[m(Y(t); q)] = 0` with respect to q:
```
Γ*_t = ∂/∂q E[m(Y(t); q)] |_{q=q_t*} = f_{Y(t)}(q_t*(τ))
```
**The density f_{Y(t)} evaluated at the quantile is the gradient** — this is why density appears in the SPEB. It is not an artifact of estimation; it is the fundamental mathematical content of the quantile moment condition.

**SPEB for MQTE (diagonal elements, i.e., variance for estimating q_t*(τ)):**
```
V*_{q(τ),[i,i]} = E[σ_t^2(X;τ) / (f_{Y(i)}^2(q_i*(τ)) p_i*(X))] + [E[q_t(X;τ) / f_{Y(i)}(q_i*(τ))]]^2
```
where `σ_t^2(X;τ) = Var(1{Y(t) ≤ q_t*(τ)}|X)` and `q_t(X;τ) = E[1{Y(t) ≤ q_t*(τ)} - τ|X]`.

**Key structure:**
- The **diagonal term** contains `f_{Y(t)}^{-2}` — density squared in the denominator — this is the fundamental source of efficiency loss at thin tails
- The **off-diagonal cross-term** contains `f_{Y(i)}^{-1} f_{Y(j)}^{-1}` — density in denominator for both estimands, arising from the joint gradient matrix

**For DDiD-RIF:** The density `f_{Y|11}(q_{τ|11})` plays the role of `f_{Y(t)}(q_t*(τ))` in the denominator. The SPEB structure implies:
- Variance grows as f^{-2} near thin tails (small density) — DDiD-RIF inference will be less precise for extreme quantiles
- The density must be estimated consistently for variance estimation — kernel density at rate `(n·h_n)^{-1/2}` does NOT achieve `√n` consistency for f̂, but this is harmless (the density enters the variance estimator, not the estimator itself)

### 4.4 Generated First-Step (GPS) Correction

**Setup:** The propensity score `p_t*(X) = P(T=t|X)` is typically estimated nonparametrically. The estimated GPS `p̂_t(X)` enters the IPWE or EIFE.

**Key condition (Theorem 4):** `||p̂ - p*||_∞ = o_p(n^{-1/4})`

**This condition is trivially satisfied for q̂_{τ|11}:** The sample quantile converges at rate `n^{-1/2}`, which is faster than `n^{-1/4}`. Therefore, the DDiD-RIF's generated regressor `q̂_{τ|11}` satisfies the Cattaneo condition for the first-step not to contaminate √n consistency of the overall estimator.

**Formal result:** Under Assumptions 1-8 (including the o_p(n^{-1/4}) rate condition), both IPWE and EIFE are:
```
√n (q̂_t(τ) - q_t*(τ)) →_d N(0, V*_{q(τ)})
```
where V* is the SPEB.

**The GPS correction term in the EIF** enters through `α(T,X; p*, e*(β*))` — an additional component that corrects for the first-step GPS estimation. For DDiD-RIF, the analogue is the correction for `q̂_{τ|11}` — the Bahadur-type term `-(F̂_{Y|11}(q_{τ|11}) - τ) / f_{Y|11}(q_{τ|11})` that propagates the first-step estimation error.

### 4.5 Nonparametric Rate Conditions

**Assumption 8:** The GPS and conditional expectation are s-times continuously differentiable with `s/d_x > 5η/2 + 1/2` — standard smoothness condition that ensures series/sieve estimators achieve the o_p(n^{-1/4}) rate.

**Theorem 8:** Series estimators with `K = n^v` terms satisfy the rate conditions when `4s/d_x > 1/v > 4η + 2`.

**For DDiD-RIF:** The distribution regression step uses OLS of `1[Y_i ≤ q̂_{τ|11}]` on (1, D, T, D·T) — a four-parameter parametric model. There is no nonparametric series estimation in the primary step. The kernel density for `f̂_{Y|11}` is used only in the variance estimator, not in the estimator itself. Therefore, the Cattaneo nonparametric conditions are not needed — the DDiD-RIF estimator is semiparametric with a parametric distribution regression step.

---

## 5. Synthesis: Density Division in All Four Papers

All four papers face the same mathematical structure — the density of the outcome distribution appears in the asymptotic variance because the quantile map `F^{-1}(τ)` has Hadamard derivative `-ψ(F^{-1}(τ)) / f(F^{-1}(τ))`. This is a fundamental mathematical fact, not an artifact of any particular estimator.

| Paper | Context | Density that appears | Where it enters |
|-------|---------|---------------------|-----------------|
| Callaway-Li | QTT for treated group | `f_{Y_0t\|D=1}(q_{τ\|D=1})` | Gaussian process limit (Lemma B.1 Hadamard derivative) |
| Athey-Imbens | CIC quantile effect | `f_{Y,01}(F_{Y,01}^{-1}(F_{Y,00}(z)))`, `f_{Y,11}(q)` | Influence functions P, Q, s_q (Lemma A.6 Bahadur rep.) |
| Vella et al. | DR-DiD QTE | Implicit via quantile inversion | Bootstrap only; no explicit formula |
| Cattaneo | MQTE under ignorability | `f_{Y(t)}(q_t*(τ))` | SPEB diagonal (Leibniz rule on moment condition) |
| **DDiD-RIF** | QTT via distribution regression | **`f_{Y\|11}(q_{τ\|11})`** | Denominator of estimator + delta method for ratio |

**The DDiD-RIF case is the most direct:** the density `f_{Y|11}(q_{τ|11})` appears *explicitly* in the estimator formula (not just in the asymptotic variance), because DDiD-RIF explicitly inverts the quantile via the ratio `-γ̂_τ^DR / f̂_{Y|11}(q̂_{τ|11})`. In the other papers, the density only appears in the limit (as the Hadamard derivative). This makes DDiD-RIF's density sensitivity more transparent but also creates a separate challenge: the density estimator `f̂_{Y|11}` is in the denominator of the ratio, so its convergence rate directly affects the estimator's behavior.

---

## 6. Generated Regressor Problem: Summary Across Papers

The DDiD-RIF estimator has a generated regressor `q̂_{τ|11}` — the sample quantile estimated in a first step, used as the threshold in the distribution regression second step. How do the papers handle analogous generated regressors?

| Paper | First-step generated quantity | Rate | Does it affect √n limit? |
|-------|------------------------------|------|--------------------------|
| Callaway-Li | Pseudo-observations `Ỹ_{it}` (estimated from CDFs) | √n | Yes — correction via Lemma B.4 (Hadamard derivative accounts for it) |
| Athey-Imbens | `F̂_{Y,00}` plugged into `F̂_{Y,01}^{-1}` | √n | Yes — correction via Lemma A.8 (three μ̂ terms); controlled by Lemma A.5 |
| Cattaneo | GPS `p̂_t(X)` (nonparametric) | n^{-1/4} or faster | Yes — correction via EIF; condition: `||p̂ - p*||_∞ = o_p(n^{-1/4})` |
| **DDiD-RIF** | **`q̂_{τ|11}` (sample quantile)** | **√n** | **Yes — Bahadur correction: `-ψ_{τ|11} / f_{Y|11}(q_{τ|11})`** |

**Conclusion for DDiD-RIF:** The generated regressor `q̂_{τ|11}` converges at rate `√n` (Bahadur representation). Because it is used as the threshold in a distribution regression, its effect on the second-step OLS coefficients can be characterized via a first-order Taylor expansion — the standard approach in generated regressors theory (Pagan 1984). The Bahadur representation `q̂_{τ|11} - q_{τ|11} ≈ -(F̂_{Y|11}(q_{τ|11}) - τ) / f_{Y|11}(q_{τ|11})` provides the explicit correction term. Since this converges at rate `√n`, it satisfies the o_p(n^{-1/4}) condition of Cattaneo — so the overall estimator remains `√n`-consistent.

The correction term that enters the variance (from the generated regressor) involves:
```
∂γ̂_τ^DR / ∂q̂_{τ|11} × (q̂_{τ|11} - q_{τ|11}) ≈ f_{Y|11}(q_{τ|11}) × [-(F̂_{Y|11}(q_{τ|11}) - τ) / f_{Y|11}(q_{τ|11})]
= -(F̂_{Y|11}(q_{τ|11}) - τ)
```
The density cancels in the first-order expansion — the generated regressor correction does NOT add an additional density term to the variance. This is a key simplification specific to the DDiD-RIF structure.

---

## 7. Bootstrap Validity: Summary

| Paper | Bootstrap type | Validity result | Key condition |
|-------|---------------|-----------------|---------------|
| Callaway-Li | Empirical bootstrap (Theorem 3) | Formal — VdV&W 3.6.1 | Donsker property of indicator class |
| Athey-Imbens | Implied (Lemma 6.2: V̂_J consistent) | Indirect — consistent variance estimator | Uniform consistency of density estimator |
| Vella et al. | Bayesian/weighted bootstrap (Algorithm 3) | Informal — standard MLE bootstrap | Exp(1) weights, same weight per unit |
| Cattaneo | Implied (Proposition 2: asymptotic normality) | Bootstrap follows from AN + consistent V̂* | Series estimator rate conditions |
| **DDiD-RIF (recommended)** | **Nonparametric bootstrap** | **Valid by Donsker + Hadamard differentiability** | **Indicator class is Donsker; quantile map Hadamard differentiable** |

For DDiD-RIF with clustered data (e.g., state-level treatment), the cluster bootstrap (resample clusters with replacement) is recommended. With few clusters (e.g., C=51 states in EITC), CR2 correction or wild cluster bootstrap may be preferable — see Cameron & Miller (2015).

---

## 8. Implications for the DDiD-RIF Appendix

### 8.1 Which proof route to follow?

**Recommended:** Athey-Imbens route (Bahadur + uniform convergence) rather than Callaway-Li route (Donsker + VdV&W). Reasons:
1. Athey-Imbens is self-contained and explicit — referees can follow without empirical process theory background
2. The Bahadur representation is already written out in the existing `inference_derivation_detailed.tex`
3. The uniform Bahadur lemma (Athey-Imbens Lemma A.6) is the key tool needed

**Alternative:** State the result citing Callaway-Li Lemma B.1 (Hadamard differentiability of the quantile map) and noting that the indicator class is Donsker (VdV&W Example 2.10.23). This is more elegant but requires citing external results.

### 8.2 Density appearance in the variance

From Athey-Imbens influence function `s_q(y) = -(1/f_{Y,11}(F_{Y,11}^{-1}(q))) × (1{y ≤ F_{Y,11}^{-1}(q)} - q)`:

The asymptotic variance of the TREATED POST-PERIOD quantile term is:
```
V^s/α_11 = (1/f_{Y,11}(q)^2) × τ(1-τ) / α_11
```
This is exactly the standard formula for the variance of a sample quantile. In DDiD-RIF, this corresponds to the treated post-period sample `(G=1, T=1)`, so `f_{Y,11} = f_{Y|11}` and `q = q_{τ|11}`.

The CONTROL and BASELINE terms also contribute density terms from the distribution regression step (the γ coefficient), but these involve `f_{Y|10}`, `f_{Y|01}`, and `f_{Y|00}` evaluated at `q_{τ|11}` — different densities.

### 8.3 Density estimation for variance

From Athey-Imbens (Footnote 31), consistent density estimation using difference quotient:
```
f̂_{Y,gt}(y) = [F̂_{Y,gt}(y + N^{-1/3}) - F̂_{Y,gt}(y)] / N^{-1/3}
```
This avoids bandwidth selection for kernel density. However, for the DDiD-RIF denominator `f̂_{Y|11}(q̂_{τ|11})`, the kernel density estimator is already used in the estimator itself (not just in variance estimation), so consistency of the kernel density estimator at the bandwidth rate `(n·h_n)^{-1/2}` is needed anyway.

### 8.4 What the Cattaneo SPEB adds

Cattaneo's SPEB formula shows that:
1. The DDiD-RIF estimator (based on OLS distribution regression = IPWE without GPS) is generally NOT semiparametrically efficient
2. A doubly robust version incorporating propensity score weighting (like Sant'Anna & Zhao 2020's DR estimator for the mean) would achieve a lower variance
3. However, for the purpose of the paper, this is a second-order concern — the primary contribution is showing bias of pooled RIF-DiD and deriving the corrected estimators

---

## 9. References with Short Descriptors

- **Callaway & Li (2019, QE):** QTT for panel data; Distributional DiD assumption; Copula Stability; Gaussian process limit; Donsker bootstrap. Theorem 2 and Lemmas B.1, B.4.
- **Athey & Imbens (2006, Econometrica):** CIC identification; mean and quantile CIC; four-group influence functions; Stute oscillation + Bahadur; difference-quotient density estimator. Theorems 5.1, 5.3; Lemmas A.6, A.8, A.9.
- **Fernández-Val, Hull, Laage & Vella (2024, IZA DP 17078):** DR-DiD with nonlinear links; no-interaction assumption; bootstrap inference only; comparison to CIC. Algorithm 3.
- **Cattaneo (2010, JE):** Multi-valued treatment; SPEB for MQTE; density via Leibniz on moment condition; GPS generated regressor; o_p(n^{-1/4}) rate condition. Theorem 1, Proposition 2.
- **van der Vaart & Wellner (1996):** Hadamard differentiability Lemma 3.9.23(ii); bootstrap for Donsker classes Theorem 3.6.1. The canonical reference for the functional delta method.
- **Stute (1982):** Oscillation bound for empirical processes — Lemma A.4 in Athey-Imbens. Annals of Probability, 10, 86–107.
