# LEGACY_v4 — Reference Summary of v4 Paper

**File:** `ARCHIVE_v4/RIF_DiD_v4_PaperVersion.tex`
**Status:** FROZEN baseline — do not edit
**Compiled:** 2026-04-03, 74 pages

This document is a quick-access reference summary of all content in v4, for use in future sessions without needing to reread the full .tex files.

---

## Paper Overview

**Title:** Combining difference-in-differences and recentered influence functions to estimate quantile treatment effects — pitfalls and remedies

**Author:** Marian Rümmele (University of Tübingen, School of Business and Economics)

**Core contribution:** Identifies a structural flaw in the "pooled RIF-DiD" approach and proposes two corrected estimators.

### The Three Estimators

| Estimator | Label | Identifying assumption | Key formula |
|-----------|-------|----------------------|-------------|
| Pooled RIF-DiD | (baseline, flawed) | (wrong — uses pooled quantile) | `-γ̂_τ^{m} / f̂_{Y^m}(q_τ^m)` |
| DDiD-RIF | ✓ corrected | Common trend in CDFs (DDiD) | `-γ̂_τ^{DR} / f̂_{Y\|11}(q̂_{τ\|11})` |
| QDiD-RIF | ✓ corrected | Common trend in quantiles (QDiD) | `γ_τ = (q_{τ\|11} - q_{τ\|10}) - (q_{τ\|01} - q_{τ\|00})` |

### Abstract (v4)

Evaluates combining RIF with DiD to estimate unconditional quantile treatment effects. Identifies conceptual limitations of pooled RIF in the simplest 2×2 case: wrong reference quantile (pooled vs. treated post-period distribution). Proposes DDiD-RIF and QDiD-RIF linked to their underlying identifying assumptions. Validates via Monte Carlo. EITC empirical application shows non-negligible differences.

---

## Section-by-Section Summary

### Section 1 — Introduction (`01_Introduction.tex`)

**Narrative:** Surveys empirical literature using RIF-DiD (Mogstad 2015, Gregory 2022, Bossler 2020, 2024) without formal justification. Identifies the gap: no formal examination of whether pooled RIF-DiD can estimate the QTT. Answer: NO — structural mismatch.

**Three contributions:**
1. Pooled RIF-DiD is structurally biased (wrong quantile reference point)
2. Correct identifying assumptions for RIF-DiD are common trend in *population shares* (not quantiles — contra Kottelenberg 2017)
3. Two implementable solutions: DDiD-RIF (DDiD assumption) and QDiD-RIF (QDiD assumption)

**Key references:** Firpo et al. (2009), Borgen et al. (2022), Rios (2022), Sloczynski (2022), Chaisemartin & D'Haultfœuille (2020)

---

### Section 2 — RIF Methodology (`02_RIF_method_intro.tex`)

**Narrative:** Introduces influence functions (IF) as Gateaux derivatives measuring impact of distribution perturbations on distributional statistics. RIFs = recentered IFs with expected value equal to the statistic itself.

**Key equations:**
- **(2.1)** IF definition: `IF(y; v, F_Y) = lim_{t→0} [v(F_{(1-t)F_Y + tΔ_y}) - v(F_Y)] / t`
- **(2.2)** RIF: `RIF(y; v, F_Y) = v(F_Y) + IF(y; v, F_Y)`
- **(2.3)** Key property: `E[RIF(Y; v, F_Y)] = v(F_Y)`
- **(2.4)** RIF for τ-th quantile: `RIF(y; q_τ, F_Y) = q_τ + (τ - 1[y ≤ q_τ]) / f_Y(q_τ)`
- **(2.6)** Translation: `β_{k,τ} = -γ_{k,τ} / f_Y(q_τ)` — coefficient in terms of distribution regression

**Critical insight for DiD:** RIF requires pre-specification of which distribution quantile effects are measured for. Misspecification of this is the core problem of pooled RIF-DiD.

**Graphical:** Figure 1 (`intuition_rif_general.tex`) shows the triangular formula translating vertical (population share) shifts to horizontal (quantile) shifts via density.

---

### Section 3 — Distributional DiD Methods (`03_distr_DiD_methods.tex`)

**Notation:** D∈{0,1} treatment; T∈{0,1} time; sub-population (d,t); F_{Y|dt}(y)

**Key estimands:**
- **(3.1)** QTT: `QTT(τ) = F^{-1}_{Y|11}(τ) - F^{-1}_{Y^0|11}(τ)`
- **(3.2)** DTT: `DTT(y) = F_{Y|11}(y) - F_{Y^0|11}(y)`

**QDiD identifying assumption (3.3):** Common trend in quantiles:
`F^{-1}_{Y^0|11}(τ) = F^{-1}_{Y|10}(τ) + [F^{-1}_{Y|01}(τ) - F^{-1}_{Y|00}(τ)]`
Requires: `U ⊥ (D,T)` (random assignment, ranks preserved across groups)

**DDiD identifying assumption (3.4):** Common trend in CDFs:
`F_{Y^0|11}(y) = F_{Y|10}(y) + [F_{Y|01}(y) - F_{Y|00}(y)]`
Sufficient condition (3.5): mixture `F_{Y^0|dt}(y) = θ·G_t(y) + (1-θ)·H_d(y)`

**Key result:** DDiD does NOT imply QDiD (law of iterated expectations fails for quantiles — proved in Appendix A1).

---

### Section 4 — RIF and Distributional DiD (`04_RIF_and_distr_DiD.tex`)

**The problem — pooled RIF-DiD:**
- **(4.2)** Uses pooled quantile q_τ^m ≠ q_{τ|11}
- **(4.4)** `QTT̃_τ^pooled = -γ̂_τ^{DR,m} / f̂_{Y^m}(q_τ^m)` — approximates at wrong quantile
- Three bias sources: quantile mismatch, density slope distortion, composition bias

**DDiD-RIF (first solution):**
- **(4.6)** Adjusted RIF centered at q_{τ|11}: `E[RIF(Y; q_{τ|11}, F_{Y|11})|D=1,T=1]`
- **(4.7)** Estimand: `QTT̃_τ^DDiD = -γ_τ^{DR} / f_{Y|11}(q_{τ|11})`
- **(4.8)** Distribution regression first stage: `1[Y_i ≤ q_{τ|11}] = α + βD + δT + γ(D×T) + ε`
- Identifying assumption: DDiD (3.4); can also estimate QTE_1 (Appendix A1.3)

**QDiD-RIF (second solution):**
- **(4.9-4.10)** Compound RIF using sub-population-specific quantiles and densities
- **(4.12)** `QTT̃_τ^QDiD = γ_τ = (q_{τ|11} - q_{τ|10}) - (q_{τ|01} - q_{τ|00})`
- Identifying assumption: QDiD (3.3); cannot estimate QTE_1

**Figures:** Figure 2 (`intuition_ddid_rif.tex`) for DDiD-RIF; Figure 3 (`intuition_qdid_rif.tex`) for QDiD-RIF.

---

### Section 5 — Monte Carlo Simulation (`05_MC_sim.tex`)

**DGP — mixture lognormal:**
- **(5.4-5.6)** `F_{Y^0|dt} = 0.5·Lognormal(2+c·1[T=1], 1) + 0.5·Lognormal(3+c·1[D=1], 1)`
- Common trend intensity: `c ∈ {0.1, 0.25, 0.5, 0.75}`
- Treatment effect (5.7): `Y(1,1) = Y^0(1,1) + r·[R + R²/2 + R³/3]` (rank-dependent, convex)
  - `r ∈ {2.5, 5, 7.5}`; oracle QTT: `r·[τ + τ²/2 + τ³/3]`
- N=50,000 balanced; satisfies DDiD by construction, violates QDiD

**Key results:**
- **Pooled RIF-DiD:** U-shaped bias (negative at lower quantiles, positive at upper); driven by both c and r
- **DDiD-RIF:** Reverse-U bias only at high r (approximation error from convex treatment); immune to c
- **QDiD-RIF:** Bias driven only by c (identifying assumption violation); immune to r
- DDiD-RIF consistently lower RMSE than pooled; slight variance cost from smaller subsample for density

**Bias decomposition (5.1-5.3):** Separates structural bias (wrong counterfactual) from approximation error (RIF first-order Taylor)

---

### Section 6 — Empirical Application (`06_emp_app.tex`)

**Setting:** OBRA93 EITC expansion replication (Hoynes & Patel, JHR 2018)
- Treatment: single mothers with 1+ children; control: single mothers without children
- Pre: 1992-93; post: 1994-99; outcome: income-to-poverty ratio
- Data: PSID (cleaned by Hoynes & Patel)

**Specification (6.1):** `1[Y_it > k] = α + β(post_t×treat_c) + η_{st} + γ_c + X_it Φ + ε_it`
- State-by-year FE, child-count dummies, socioeconomic controls

**Key finding at 65th percentile:**
- Pooled 65th percentile: 177 income-to-poverty; marginal (1,1) 65th percentile: 156
- Pooled RIF-DiD at 65th: ≈5, not significant
- DDiD-RIF at 65th: ≈7.8, significant at 5% — aligned with distribution regression benchmark
- QDiD-RIF at 65th: ≈8.6, significant at 5%
- Relative underestimation by pooled: 30-36% at middle-to-upper quantiles
- Lower quantiles (0-50th): approaches agree (distributions less divergent)

---

### Section 7 — Conclusion (`07_conclusion.tex`)

- Pooled RIF-DiD: "structurally ill-suited for estimating QTTs" due to wrong quantile reference
- DDiD-RIF: valid under DDiD; bias immune to common trend intensity, sensitive only to large r
- QDiD-RIF: valid under QDiD; bias driven only by common trend intensity
- Practical recommendation: never use pooled; prefer DDiD-RIF (more commonly satisfied assumption)
- EITC application confirms non-negligible bias in practice

---

### Appendix A1 — Formal Appendix (`A1_formal_appendix.tex`)

**QDiD formal structure:**
- Potential outcomes: `Y^0(d,t) = h(U,d,t)` with `U ⊥ (D,T)`
- Additivity: `h(u,d,t) = h^D(u,d) + h^T(u,t)` enables differencing

**DDiD formal structure:**
- Mixture: `θ` fraction with `U ⊥ D|T` + `(1-θ)` fraction with `U ⊥ T|D`

**DDiD ≠> QDiD (central result):**
- Under mixture DDiD, quantile of mixture ≠ weighted average of component quantiles
- `F^{-1}_{Y^0|dt}(u) ≠ θ·F^{-1}_{Y_θ^0|dt}(u) + (1-θ)·F^{-1}_{Y_{1-θ}^0|dt}(u)`
- Exception: θ∈{0,1} (explains MC result: QDiD-RIF works at small c where DGP near boundary)

**QTE_1 via DDiD-RIF (A1.3):** Replace q_{τ|11} with q_{τ|1} throughout; feasible because law of iterated expectations applies to E[1[Y≤q]]

---

### Appendix A2 — Reweighting Appendix (`A2_reweighting_appendix.tex`)

**Conditional DDiD assumption (A2.1):** Common trend holds within covariate cells X
**Overlap (A2.2):** `c < P(D=d,T=t|X=x) < 1-c`

**Counterfactual via reweighting (A2.3):**
`F_{Y^0|11}(y) = E[(p_{11}(x)/p_{11})·(F_{Y|x,10} + F_{Y|x,01} - F_{Y|x,00})(y)]`

**Reweighting factor (A2.4):** `ω_j(x) = p_0(x)/p_j(x) · p_j/p_0` — same form as DFL (1996)

**Implementation:** Multinomial logit for propensities → WLS distribution regression (DDiD-RIF) or reweighted compound RIF regression (QDiD-RIF)

---

## Key Notation Reference

| Symbol | Meaning |
|--------|---------|
| `q_{τ\|dt}` | τ-th quantile of outcome in sub-population (d,t) |
| `q_τ^m` | τ-th quantile of pooled distribution (4 cells combined) |
| `F_{Y\|dt}(y)` | CDF of Y in sub-population (d,t) |
| `f_{Y\|dt}(y)` | PDF of Y in sub-population (d,t) |
| `γ_τ^{DR}` | DiD coefficient from distribution regression on `1[Y ≤ q_{τ\|11}]` |
| `γ_τ^{DR,m}` | Same but using pooled quantile `q_τ^m` |
| `QTT̃_τ^{DDiD}` | DDiD-RIF QTT approximation |
| `QTT̃_τ^{QDiD}` | QDiD-RIF QTT approximation |
| `QTE_1` | QTE for entire post-treatment population (not just treated) |
| `EX[·]` | `E[·]` (expected value) |
| `Prob[·]` | `P[·]` (probability) |
| `c` | Common trend intensity (MC parameter) |
| `r` | Treatment intensity (MC parameter) |
| `θ` | Mixture weight in DDiD DGP |

---

## Propositions & Theorems (v4)

| Result | Label | One-line description |
|--------|-------|---------------------|
| Theorem 3.1 | (implicit) | Asymptotic normality of DDiD-RIF estimator |
| Corollary 3.1 | (implicit) | Consistent variance estimator for DDiD-RIF |
| Lemma 3.1 | (implicit) | Cluster-robust inference for DDiD-RIF |
| Proposition 3.4 | (implicit) | RIF approximation error bound |

*(Note: full proof of Theorem 3.1 is in `explorations/001_inference_derivation/tex/inference_derivation_detailed.tex`)*

---

## Figures in v4

| Figure | File | Content |
|--------|------|---------|
| Fig. 1 | `figures/intuition_rif_general.tex` | RIF approximation intuition: vertical→horizontal shift via density tangent |
| Fig. 2 | `figures/intuition_ddid_rif.tex` | DDiD-RIF: 4 CDFs (upper panel, vertical effect γ_τ^DR) + translation mechanism (lower panel) |
| Fig. 3 | `figures/intuition_qdid_rif.tex` | QDiD-RIF: 4 CDFs, horizontal comparison of sub-population quantiles, γ_τ indicator |

All figures use gnuplot CDFs — requires `-shell-escape` and gnuplot in PATH (`C:\Program Files\gnuplot\bin`).

---

## Data & Output Paths

| Resource | Path |
|----------|------|
| EITC data | `data/APPLICATION_EITC_poverty/dataverse_files/data_working/own_analysis.dta` |
| R estimators | `scripts/R/R/02_estimators.R` |
| R DGPs | `scripts/R/R/01_dgp.R` |
| R master runner | `scripts/R/00_run_all.R` (add `--quick` for fast mode) |
| Output figures | `scripts/R/output/figures/` |
| Output tables | `scripts/R/output/tables/` |
| Generated tables | `paper/tables/` |
| TikZ figures | `paper/figures/` |
