# Exploration 001 — Inference Derivation

**Status:** First thoughts
**Target:** New appendix in `paper/Ruemmele2026_RIF_DiD.tex`
**Companion .tex:** `tex/inference_derivation_detailed.tex`
**Created:** 2026-04-03

---

## The Idea

Add a detailed, self-contained derivation of the asymptotic theory for the **DDiD-RIF estimator** as a new appendix to the main paper. The derivation fills in every intermediate step that is necessarily compressed in the body of the paper, making the paper more self-contained for econometrics referees.

**Proposed placement:** Appendix C — *Detailed Proof of Theorem 3.1* (or relabelled according to final appendix structure of `Ruemmele2026_RIF_DiD.tex`).

---

## What Already Exists

The file `tex/inference_derivation_detailed.tex` contains a fully written, standalone derivation. It covers:

### Building Blocks (Sections 2–4 of the .tex)

1. **Influence Functions and the RIF** (Section 2)
   - Gateaux derivative definition; role of IF in semiparametric efficiency theory
   - RIF for unconditional quantiles: `RIF(y; q_τ, F_Y) = q_τ + (τ - 1[y ≤ q_τ]) / f_Y(q_τ)`
   - Bahadur representation connecting sample quantile to empirical CDF

2. **Bahadur Representation of Sample Quantiles** (Section 3)
   - Linearisation of the sample quantile `q̂_τ` around `q_τ`
   - Rate: `q̂_τ - q_τ = -(F_n(q_τ) - τ) / f_Y(q_τ) + o_p(n^{-1/2})`
   - Role in correcting for the generated-regressor problem

3. **Donsker-Class Empirical Process Theory** (Section 4)
   - Why needed: indicator `1[Y ≤ q]` is non-differentiable in `q`
   - Donsker property of VC classes; uniform CLT for empirical processes
   - Enables asymptotic analysis despite non-smoothness

### Main Results (Section 5–8 of the .tex)

4. **Full Proof of Theorem 3.1** (Section 5) — Asymptotic normality of DDiD-RIF
   - Three complications: (a) generated regressor correction, (b) slower kernel density convergence `(n·h_n)^{1/2}`, (c) non-differentiable indicator → Donsker argument
   - Final result: `√n (QTT̃_τ^DDiD - QTT_τ) →_d N(0, V_τ)`

5. **Variance Estimation** (Section 6) — Corollary 3.1
   - Consistent estimator `V̂_τ` for the asymptotic variance `V_τ`
   - Plug-in estimator using sample analogs of all components

6. **Cluster-Robust Inference** (Section 7) — Lemma 3.1
   - Extension to clustered sampling; cluster-robust sandwich estimator
   - Conditions on cluster sizes relative to total sample

7. **Approximation Error Bound** (Section 8) — Proposition 3.4
   - Characterisation of the RIF first-order approximation error
   - Bound in terms of treatment effect size and distribution shape change

---

## Integration Decisions to Make

Before including this in the paper, the following need to be resolved:

1. **Verbatim vs. compressed:** The .tex is written for a standalone companion document (67 KB, ~30 pages). For a journal appendix, some compression is needed. Decide which sections go verbatim and which get compressed.

2. **Notation alignment:** The .tex uses notation from a "Chapter 3" structure (theorem labels like Theorem 3.1, Corollary 3.1). These need to match the final numbering in `Ruemmele2026_RIF_DiD.tex`.

3. **Cross-references:** All references to "the main paper", "Section 3", "equation (3.1)" need to point to the correct labels in the new paper.

4. **QDiD-RIF analogue:** The existing derivation covers DDiD-RIF only. Decide whether to also add asymptotic theory for QDiD-RIF (simpler — just asymptotic normality of sample quantile differences) or leave this for a separate exploration.

5. **Placement:** Appendix C (after formal appendix A and reweighting appendix B)? Or a separate supplementary document?

---

## Open Questions

- Should inference for QDiD-RIF also be included here, or in a separate exploration?
- What level of compression is appropriate for the journal audience?
- Should approximation error results (Proposition 3.4) be in the main text or stay in appendix?

### On the `(n-1)/(n-4)` HC1 cluster correction (verified 2026-04-04)

The cluster-robust variance formula in Lemma 3.1 (eq. 3.31 in the .tex, line 233 in `03_analytical_se.R`) uses `C/(C-1) * (n-1)/(n-4)`. This was verified to match the **Stata-style HC1 convention** — the same correction applied by Stata's `cluster()` option and R's `sandwich::vcovCL(type="HC1")`. See Cameron & Miller (2015, "A Practitioner's Guide to Cluster-Robust Inference").

**Points to address when writing this up for the paper:**

1. **k=4 is a convention, not uniquely defined.** The distribution regression has 4 parameters (α, β, δ, γ), so k=4 is natural. But the full DDiD-RIF estimator also involves density estimation and a ratio — the IF-based approach accounts for these asymptotically, so the df correction is strictly a finite-sample heuristic applied on top. The paper should state this explicitly.

2. **The correction is negligible for large n.** With n=50,000 (simulations) or n≈50,000 (EITC application), `(n-1)/(n-4) ≈ 1.00006`. The cluster correction `C/(C-1)` matters far more when C is small (e.g., C=51 states in EITC → factor of 1.02).

3. **For few clusters, HC1 may not suffice.** Cameron & Miller (2015) recommend CR2 or wild cluster bootstrap when C < 50. The EITC application (C=51) is borderline. Consider:
   - Adding a wild cluster bootstrap robustness check in the application (paper task P-10)
   - Discussing the few-clusters caveat in the inference appendix (paper task P-11)

4. **Alternative: drop the df correction entirely.** Since the IF-based variance is asymptotically valid without any finite-sample correction, one could argue for using just `C/(C-1) * (1/n) * sum(Psi_c^2) / f_11^2` and noting that the HC1 adjustment is optional. This is cleaner theoretically but less familiar to applied readers who expect Stata-matching SEs.

---

## Literature Review Completed (2026-04-04)

Deep-read of four key papers completed. Notes saved to `literature_notes_inference.md`.

**Papers read:** Callaway & Li (2019 QE), Athey & Imbens (2006 Econometrica), Fernández-Val et al. (2024 IZA DP), Cattaneo (2010 JE).

**Key finding — density appears unavoidably:**
All four papers confirm that `f_{Y|11}(q_{τ|11})` enters the asymptotic variance as the Hadamard derivative of the quantile inversion map. In DDiD-RIF it also appears explicitly in the denominator of the estimator.

**Key finding — generated regressor does NOT add a density term:**
The first-order Taylor expansion of the distribution regression coefficient in `q̂_{τ|11}` shows that the density cancels: the correction is `-(F̂_{Y|11}(q_{τ|11}) - τ)`, which is pure empirical CDF minus quantile level — no additional density factor.

**Recommended proof route:** Athey-Imbens (Bahadur + Stute oscillation) rather than Callaway-Li (Donsker + VdV&W). More self-contained; matches existing `inference_derivation_detailed.tex` structure.

**Callaway-Li Assumption 2.1 vs DDiD parallel trends:** NOT equivalent. Callaway-Li imposes parallel trends for the CDF of CHANGES ΔY; DDiD-RIF imposes parallel trends for the CDF of LEVELS Y. Different data structures, different assumptions, neither implies the other.

## Next Steps

1. ~~Read through `tex/inference_derivation_detailed.tex` in full — compare to `literature_notes_inference.md` findings~~ ✅ Done (2026-04-04)
2. Address Issue 1 (convergence rate) — choose remedy and rewrite Step 3b
3. Address Issue 2 (bandwidth) — strengthen Assumption 4
4. Address Issue 4 (counterfactual density) — clarify f_{Y|11} vs f_{Y⁰|11}
5. Decide on compression strategy and placement
6. Update status → "Thought through" when decisions are made
7. Implement in `paper/Ruemmele2026_RIF_DiD.tex` and update status → "Included"

---

## Review: Literature-Informed Assessment (2026-04-04)

Constructive review of `tex/inference_derivation_detailed.tex` based on deep reading of ~15 supporting papers. Red `\textcolor{red}{...}` annotations have been placed directly in the .tex file at each relevant location.

### Issues

| # | Severity | Location | Summary |
|---|----------|----------|---------|
| 1 | **MAJOR** | Step 3b (Slutsky for density) | Convergence rate error: √n normalization invalid for QTT̂ when γ ≠ 0. FFL (2009 Supplement, Thm 3) shows ratio γ̂/f̂ converges at √(Nh), not √N. Sasaki et al. (2022 QE) confirm. |
| 2 | **MEDIUM** | Assumption 4 (Kernel) | Bandwidth condition `h → 0, nh → ∞` too weak. Need undersmoothing condition `nh⁵ → 0` and bounded second derivative `f''`. |
| 3 | **MINOR** | Assumption 1 (Sampling) | iid sampling restrictive for panel DiD. Sufficient for cross-sectional repeated cross-sections; flag as limitation for panel extensions. |
| 4 | **MEDIUM** | Proposition 3.4, Step 4 | Conflation of `f_{Y|11}` (observed post-treatment) with `f_{Y⁰|11}` (counterfactual no-treatment). Under non-zero treatment effects these differ; approximation error should use counterfactual density. |
| 5 | **MEDIUM** | After CI eq. (6.3) | Inference is pointwise (one τ at a time). No uniform confidence bands for QTT(τ) process. Should flag as limitation and cite Chernozhukov et al. (2013) for bootstrap-based uniform bands. |
| 6 | **MAJOR** | Section 6 (Variance) / Section 5 (Theorem 3.1) | **IPW first-stage correction missing.** The asymptotic theory covers unweighted DDiD-RIF only. When propensity scores ω_j(x) are estimated (multinomial logit, v4 Appendix B) and used as WLS weights, a Newey (1994) generated-parameter correction enters the influence function — identical in structure to Steps 2a–2g but for the propensity score. Kim & Wooldridge (2025, SA Appendix C.5–C.6) derive this correction for their IPW estimator; the same argument must be worked out for IPW-DDiD-RIF. Until resolved, CIs for IPW-DDiD-RIF lack formal justification. Bootstrap (04_bootstrap.R) is valid fallback. **Linked to Exploration 003.** |

### Remedies for Issue 1 (Critical Path)

Three options, not mutually exclusive:

**R1 — Test-inversion argument (recommended, minimal rewrite):**
The CI formula `QTT̂ ± z·SE` is algebraically equivalent to inverting the √n-level test H₀: γ = −f·QTT₀. Since testing γ = 0 IS valid at √n rate (FFL Thm 4), and the Wald statistic for γ = γ₀ has the same √n distribution under any fixed γ₀, the CI has correct coverage. Rewrite Step 3b to use this argument instead of Slutsky.

**R2 — FFL √(Nh) route:**
Follow FFL (2009 Supplement, Thm 3) and normalize by √(Nh). The asymptotic variance then includes the kernel variance term. More technically correct but harder to implement in practice.

**R3 — Bootstrap as primary inference:**
Sidestep the density division entirely. Nonparametric bootstrap is already implemented (`04_bootstrap.R`). State the bootstrap is consistent (cite Horowitz 2001) and use analytical SE only as a cross-check. This is the most robust approach but weakens the theoretical contribution.

### Positive Findings

| Location | Finding |
|----------|---------|
| Steps 2a–2g (IF decomposition) | **Correct.** Generated regressor correction via Donsker/Bahadur is rigorous. Confirmed by FFL (2009), Firpo & Pinto (2016), Cattaneo (2010). |
| Section 4 (Donsker argument) | **Correct.** VC index 2 for half-line indicators is standard. Alternative Stute (1997) oscillation inequality route also available. |
| Lemma 3.1 (cluster variance) | **Correct.** Cluster aggregation Ψ_c = Σ_{i∈c} ψ̂_i and sandwich form match Cameron & Miller (2015). |
| Proposition 3.4 (approximation error) | **Correct in structure.** Taylor expansion approach is sound; only the density identity needs clarification (Issue 4). |

### Literature Comparison

| Paper | Identifying Assumption | Proof Technique | Rate | Density Division? |
|-------|----------------------|----------------|------|-------------------|
| **This paper (DDiD-RIF)** | Common trend in CDFs of Y levels | Bahadur + Donsker + ratio | √(Nh) for ratio; √n for γ̂ | Yes |
| Firpo et al. (2009) | — (cross-sectional UQR) | IF linearization | √(Nh) for ratio (Thm 3) | Yes |
| Kim & Wooldridge (2024 JBES) | Common trend in CDFs (same as DDiD) | CDF inversion, no density | √n | **No** — avoids it |
| Callaway & Li (2019 QE) | Common trend in CDFs of **ΔY** (changes) | Hadamard differentiability | √n | Yes (in variance) |
| Athey & Imbens (2006 Ectra) | Rank preservation | Quantile-quantile map | √n | Yes (in variance) |
| Sasaki et al. (2022 QE) | — (high-dim UQR) | Penalized IF | √(Nh₁) | Yes |

**Key insight:** Kim & Wooldridge (2024) share the same identifying assumption as DDiD-RIF but achieve √n by avoiding density division entirely. This positions DDiD-RIF as a computationally simpler alternative (OLS on RIF values) with the trade-off of requiring density estimation and undersmoothing.
