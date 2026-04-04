# Exploration 003 — Analytical Comparison Notes

**DDiD-RIF vs. Kim & Wooldridge (2025)**
**Created:** 2026-04-04

---

## Part 1 — Identifying Assumptions: Are They the Same?

### 1.1 Kim & Wooldridge's DDID Assumption

Kim & Wooldridge (2025, Assumption 1): For all y ∈ ℝ, x ∈ spt(X):

```
F_{Y|x,1,1}(y) − F_{Y|x,1,0}(y) = F_{Y|x,0,1}(y) − F_{Y|x,0,0}(y)        (KW-DDID)
```

The conditional CDF shift from pre- to post-period is common across groups, for every covariate
value x.

### 1.2 DDiD-RIF's Assumption (Paper)

The paper's unconditional DDiD assumption (eq. 3.4):

```
F_{Y^0|1,1}(y) − F_{Y^0|1,0}(y) = F_{Y^0|0,1}(y) − F_{Y^0|0,0}(y)         (DDiD)
```

The v4 Appendix B conditional version (eq. B.1):

```
F_{Y^0|x,1,1}(y) − F_{Y^0|x,1,0}(y) = F_{Y^0|x,0,1}(y) − F_{Y^0|x,0,0}(y)  (cDDiD)
```

### 1.3 Comparison

The conditional version (cDDiD) is term-for-term identical to (KW-DDID), except:

- Kim & Wooldridge write Y (observed outcome, no superscript) because under the repeated
  cross-sections structure, Y = Y^0 for untreated observations at t=0 and for control groups
  at both periods. Under the usual no-anticipation assumption, Y^0 = Y for the pre-treatment
  period treated group as well.
- Both assume away any anticipation effects.

**Conclusion:** The identifying assumptions are equivalent. Both papers invoke the same condition:
the change in the conditional CDF from pre- to post-period is common across treated and control
groups, for all x.

The unconditional DDiD (paper eq. 3.4) is the marginal version, obtained by integrating (cDDiD)
over x against the marginal distribution of X|D=1,T=1. The marginal version is weaker (implied
by the conditional version) and sufficient for the unweighted DDiD-RIF.

---

## Part 2 — DDiD-RIF as First-Order Approximation

### 2.1 Setup

Both estimators target:

```
QTT(τ) = F_{Y^1|11}^{-1}(τ) − F_{Y^0|11}^{-1}(τ)
```

Kim & Wooldridge estimate F_{Y^0|11} nonparametrically, then invert.
DDiD-RIF exploits a linearisation to extract QTT directly from a regression.

### 2.2 The RIF Linearisation

The quantile functional Q[F] = F^{-1}(τ) is Hadamard differentiable at F with derivative:

```
DQ_F[h] = −h(F^{-1}(τ)) / f(F^{-1}(τ))    [von Mises 1947, Fernández-Val et al. 2024]
```

where h is a perturbation of F. The RIF for the quantile is exactly:

```
RIF(y; q_τ, F_Y) = q_τ − DQ_{F_Y}[1{y ≤ ·} − F_Y(·)]
                 = q_τ + (τ − 1{y ≤ q_τ}) / f_Y(q_τ)
```

This linearises the quantile map around F_Y: for a small perturbation δF of the distribution,

```
Q[F_Y + δF] ≈ Q[F_Y] + E[RIF(Y; q_τ, F_Y) · δF]
```

### 2.3 Why the DiD Estimator of E[RIF] Recovers an Approximation to QTT

Under the conditional DDID assumption (cDDiD), the counterfactual distribution satisfies:

```
F_{Y^0|11}(y) = E[p_{11}(X)/p_{11} · (F_{Y|x,10}(y) + F_{Y|x,01}(y) − F_{Y|x,00}(y))]
```

Applying the Hadamard derivative to this expression:

```
QTT(τ) = F_{Y^1|11}^{-1}(τ) − F_{Y^0|11}^{-1}(τ)
        ≈ −(F_{Y^1|11}(q_τ|11) − F_{Y^0|11}(q_τ|11)) / f_{Y^0|11}(q_τ|11)
```

where the approximation is the first-order Taylor expansion in the CDF difference
ΔF(y) = F_{Y^1|11}(y) − F_{Y^0|11}(y).

The DDiD-RIF estimator computes γ̂ = DiD-in-means of 1{Y ≤ q̂_{τ|11}}, which consistently
estimates:

```
γ_τ = F_{Y^1|11}(q_{τ|11}) − F_{Y^0|11}(q_{τ|11})    [population-level DiD in CDFs]
```

So the DDiD-RIF formula QTT̂ = −γ̂ / f̂_{Y|11} estimates:

```
QTT̂ → −γ_τ / f_{Y|11}(q_{τ|11})
     = −(F_{Y^1|11}(q_{τ|11}) − F_{Y^0|11}(q_{τ|11})) / f_{Y^0|11}(q_{τ|11})
     ≈ QTT(τ)                                                             (*)
```

where (*) is the first-order Taylor expansion. The approximation error is:

```
QTT(τ) − QTT̂_∞ = O(ΔF²)
```

where ΔF = sup_y |F_{Y^1|11}(y) − F_{Y^0|11}(y)| characterizes the size of the CDF shift.

### 2.4 When is the Approximation Exact?

The approximation (*) is exact (not just first-order) in two special cases:

1. **Pure location shift:** F_{Y^0|11}(y) = F_{Y^1|11}(y − δ) for constant δ. Then
   QTT(τ) = δ for all τ, and ΔF = sup_y |F_{Y^0|11}(y) − F_{Y^0|11}(y − δ)| = O(δ·f).
   For small δ, the approximation error is O(δ²·f) = O(ΔF²/f).

2. **Zero treatment effect:** QTT(τ) = 0 for all τ. Then F_{Y^1|11} = F_{Y^0|11},
   γ_τ = 0, and QTT̂ = 0 exactly.

The approximation degrades when:
- The treatment effect is large (large ΔF)
- The density f_{Y|11} is flat or has mass points (large denominator uncertainty)
- The CDF shift is non-monotone or highly nonlinear

### 2.5 Practical Implication

DDiD-RIF provides:
- **Fast computation:** one regression, all quantiles simultaneously
- **Direct regression output:** standard errors from OLS theory (before density division)
- **Interpretability:** γ̂ is a familiar DiD-in-proportions estimate

at the cost of:
- **Approximation error:** O(ΔF²) relative to the exact KW estimator
- **Density estimation:** f̂_{Y|11} must be computed and adds estimation noise
- **Slower inference rate:** √(nh) rather than √n for the ratio (Exploration 001, Issue 1)

---

## Part 3 — DGP Critique: Roth (2023) and Kim & Wooldridge's Proposition 2

### 3.1 The Concern

Roth (2023, Econometrica, Section 4) shows that if parallel trends holds in levels, it does not
automatically hold for nonlinear transformations, and characterizes when distributional parallel
trends is possible. His framing suggests that distributional DiD requires a very strong condition
akin to random assignment of treatment within each covariate cell.

Kim & Wooldridge (Section 2.3, Proposition 2) push back: the DDID condition has an equivalent
formulation in terms of the Radon-Nikodym derivative that is interpretable without invoking
random assignment.

### 3.2 Kim & Wooldridge Proposition 2

DDID holds if and only if the Radon-Nikodym density of the treated-to-control CDF ratio is
time-invariant:

```
dF_{Y|1,1}/dF_{Y|0,1} = dF_{Y|1,0}/dF_{Y|0,0}   (as measures, for a.e. y)
```

Intuition: the *relative* density of treated vs. control outcomes does not change from pre to post
period (beyond what is explained by the treatment effect). This does not require the treated
group to look like a randomly-assigned subsample; it only requires the relative distributional
shape to be stable over time.

### 3.3 Implications for the Paper's DGPs

**DGP 1 — Mixture model (DDiD holds, QDiD violated):**
```
F_{Y|dt}(y) = θ · G_t(y) + (1−θ) · H_d(y)
```
where G_t is time-varying and H_d is group-varying. The CDF shift from t=0 to t=1 is:
```
F_{Y|d,1}(y) − F_{Y|d,0}(y) = θ · (G_1(y) − G_0(y))   [same for both d=0,1]
```
The CDF shift is identical across groups (it equals θ · ΔG(y)) — DDID holds exactly.
The Radon-Nikodym condition: dF_{Y|1,1}/dF_{Y|0,1} = (θ · dG_1 + (1−θ) · dH_1) /
(θ · dG_1 + (1−θ) · dH_0) which is time-varying if H_1 ≠ H_0 — BUT this is the ratio of
treated to control, not the time-differenced ratio. The DDID condition (time difference of ratio)
still holds because the CDF shifts cancel. ✓ DDID holds.

**DGP 2 — Rank-invariant model (QDiD holds, DDiD violated):**
The DGP imposes a rank-preserving structure: Y^0(d,t) = h(U, d, t) with h strictly monotone in
U. This makes quantiles portable across groups: Q_{Y|d,t}(τ) = h(τ, d, t). But the interaction
term c·d·t·log(1 + F^{-1}(U)) makes the CDF shift group-specific → DDID violated.
The Radon-Nikodym ratio changes over time because the functional form of h introduces
group-time interactions in the CDF. ✗ DDID violated, consistent with paper design.

**DGP 3 — Pure location shift (both hold):**
F_{Y|dt}(y) = F_ε(y − μ_dt) with μ_dt = 2 + c·t + 0.5·d (additive, no interaction).
CDF shift: F_{Y|d,1}(y) − F_{Y|d,0}(y) = F_ε(y − μ_d1) − F_ε(y − μ_d0) = Δ(y; d,c).
For this to satisfy DDID: the shift must be equal for d=0,1. With μ_dt additive (no d·t
interaction), F_{Y|1,1}(y) − F_{Y|1,0}(y) = F_ε(y − 2 − c − 0.5) − F_ε(y − 2 − 0 − 0.5)
= F_{Y|0,1}(y) − F_{Y|0,0}(y) = F_ε(y − 2 − c) − F_ε(y − 2). These differ by 0.5 in
argument — so actually DDID fails if d enters additively with 0.5! ← Note: requires that
μ_dt = μ_t only (no group effect in the CDF shift). For pure location shift with d entering
in the level (not the shift): μ_{d,1} − μ_{d,0} = c for all d → DDID holds. The DGP satisfies
this since the shift is c·t, same for treated and control. ✓ DDID holds.

**DGP 4 — Heteroskedastic (neither holds):**
Y^0(d,t) ∼ LogN(μ_dt, σ²_dt) with σ²_dt = 1 + 0.3·d·t (group-time-specific variance).
The CDF shift involves both location and scale changes: Δσ ≠ 0 for (d=1,t=1) vs. others.
Specifically, F_{Y|1,1}(y) = Φ((log(y) − μ_{11})/σ_{11}) ≠ F_{Y|0,1}(y) + same shift as
control. The variance interaction 0.3·d·t enters the CDF asymmetrically. ✗ DDID violated.

### 3.4 Summary: Three-Way Comparison

| DGP | Roth (2023) concern applies? | K&W DDID (Prop. 2) | DDiD-RIF valid? |
|-----|-----------------------------|--------------------|-----------------|
| 1 (mixture, time-varying G) | Low — CDF shift is from common time component G | ✓ holds | ✓ yes |
| 2 (rank-invariant, d·t interaction in h) | High — functional form introduces interaction | ✗ fails | ✗ no (biased) |
| 3 (pure location shift, no d·t interaction) | Low — location shift trivially satisfies DDID | ✓ holds | ✓ yes |
| 4 (heteroskedastic, d·t interaction in σ) | High — variance interaction violates R-N condition | ✗ fails | ✗ no (biased) |

---

## Part 4 — Positioning and Covariates

### 4.1 How to Position DDiD-RIF Relative to Kim & Wooldridge

The paper should frame DDiD-RIF as a **computationally accessible regression-based alternative**:

- **Same identification:** Both rely on DDID (eq. 3.4 = KW Assumption 1).
- **Different trade-offs:** Exact nonparametric estimation (KW) vs. first-order approximation
  with OLS-friendly computation (DDiD-RIF).
- **Complementarity:** DDiD-RIF is ideal for applied work that wants easy implementation in
  standard regression software; KW is ideal when the approximation error O(ΔF²) is a concern
  (large treatment effects, mass points in the distribution).
- **Contribution of this paper beyond KW:** (a) identifies LHS misspecification in pooled RIF-DiD
  (a diagnostic for existing practice), (b) provides QDiD-RIF as a second corrected estimator
  under a different identifying assumption, (c) derives asymptotic theory for the regression-based
  approach.

### 4.2 Covariates: Parallel Structures

Both papers handle covariates via propensity-score IPW:

| Step | Kim & Wooldridge | IPW-DDiD-RIF (v4 App. B) |
|------|-----------------|--------------------------|
| Propensity score model | Multinomial logit sieve R_K(x) | Multinomial logit (parametric or sieve) |
| Score definition | p_{dt}(x) = P(D=d,T=t|X=x) | Same; uses j indexing (j=0 = treated post) |
| Reweighting factor | 1/p̂_{dt}(x) in IPW moment | ω_j(x) = [p̂_0(x)/p̂_j(x)] · [p̂_j/p̂_0] |
| How used in estimator | Reweights CDF estimation | WLS in distribution regression |
| Density denominator | Not needed | f_{Y|11}(q_{τ|11}) — unaffected by reweighting |
| Asymptotic theory | Derived (SA App. C.5–C.6) | Not derived → Issue 6 in Exploration 001 |

The IPW-DDiD-RIF approach uses exactly the same propensity score estimation as Kim & Wooldridge;
the only difference is what is estimated with those weights (CDF moment condition vs. WLS
regression).

---

## Open Items

- [ ] Formalize the approximation error bound (Part 2.3) as a proposition with proof
      → This becomes Proposition X in the paper / tex document
- [ ] Work out the Radon-Nikodym condition for DGP 1 more carefully (Part 3.3, DGP 1 note)
- [ ] Verify the three-way comparison table (Part 3.4) against actual DGP code in `01_dgp.R`
- [ ] Draft the positioning paragraph for P-01/P-02 (Part 4.1)
