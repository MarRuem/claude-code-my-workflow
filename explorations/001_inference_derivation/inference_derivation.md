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

---

## Next Steps

1. Read through `tex/inference_derivation_detailed.tex` in full
2. Decide on compression strategy and placement
3. Update status → "Thought through" when decisions are made
4. Implement in `paper/Ruemmele2026_RIF_DiD.tex` and update status → "Included"
