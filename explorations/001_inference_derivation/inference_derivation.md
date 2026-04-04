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

## Next Steps

1. Read through `tex/inference_derivation_detailed.tex` in full
2. Decide on compression strategy and placement
3. Update status → "Thought through" when decisions are made
4. Implement in `paper/Ruemmele2026_RIF_DiD.tex` and update status → "Included"
