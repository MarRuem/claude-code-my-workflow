# Paper Backlog — RIF-DiD: Pitfalls and Remedies

**File:** `paper/Ruemmele2026_RIF_DiD.tex`
**Baseline:** `paper/ARCHIVE_v4/RIF_DiD_v4_PaperVersion.tex` (FROZEN)
**Quick reference:** `paper/LEGACY_v4.md`
**Exploration backlog:** [`explorations/IDEAS_BACKLOG.md`](../explorations/IDEAS_BACKLOG.md)
**Exploration index:** [`explorations/VERSION_DESCR.md`](../explorations/VERSION_DESCR.md)

Last updated: 2026-04-04 (session 5: Exploration 001 review completed)

---

## Summary

| ID | Task | Category | Status | Exploration link |
|----|------|----------|--------|------------------|
| P-01 | Rewrite introduction with updated positioning | Structure | Planned | IDEA-B (Kim/Wooldridge) |
| P-02 | Update literature review | Structure | Planned | IDEA-B |
| P-03 | Port Section 2 — RIF methodology | Theory | Planned | |
| P-04 | Port Section 3 — Distributional DiD methods | Theory | Planned | |
| P-05 | Port Section 4 — RIF and Distributional DiD | Theory | Planned | |
| P-06 | Port Section 5 — Monte Carlo (DGP 1 baseline) | Simulations | Planned | |
| P-07 | Extend MC: four-DGP comparison | Simulations | Planned | IDEA-C / Exploration 002 |
| P-08 | Extend MC: varying sample sizes | Simulations | Planned | IDEA-D |
| P-09 | Add inference simulation (coverage, CI width) | Simulations | Planned | IDEA-A |
| P-10 | Port Section 6 — EITC application | Application | Planned | |
| P-11 | Write inference appendix | New content | In progress | Exploration 001 |
| P-12 | Port Appendix A1 — Formal appendix | Theory | Planned | |
| P-13 | Port Appendix A2 — Reweighting | Theory | Planned | |
| P-14 | Write abstract | Polish | Planned | |
| P-15 | Write conclusion | Polish | Planned | |
| P-16 | Finalize figures and tables | Polish | Planned | |
| P-17 | Fix diff_dens figures (MC averaging) | Simulations | Done | |

**Status codes:** Planned -- In progress -- Done

---

## Detailed Task Descriptions

### P-01: Rewrite introduction with updated positioning

**Category:** Structure
**Depends on:** P-02 (lit review), IDEA-B (Kim/Wooldridge comparison)
**Target file:** `paper/sections/01_Introduction.tex` (to be created, or inline in main .tex)

**Context:** The v4 introduction (see `LEGACY_v4.md` §1) surveys empirical papers using RIF-DiD and identifies the gap. The rewrite needs to:
- Sharpen the contribution statement given the new literature (especially Kim & Wooldridge 2025)
- Position DDiD-RIF relative to Kim/Wooldridge's exact DDiD estimator (DDiD-RIF as regression-based shortcut?)
- Decide whether to frame the paper as (a) "correcting pooled RIF-DiD" or (b) "bridging RIF regression and distributional DiD"

**Sub-tasks:**
- [ ] Complete IDEA-B (Kim/Wooldridge comparison) first — positioning depends on this
- [ ] Draft new contribution bullets reflecting updated framing
- [ ] Update the empirical motivation paragraph (add post-2022 RIF-DiD applications?)
- [ ] Review whether Kottelenberg (2017) critique is still the right foil or if newer work has superseded it

**v4 reference:** `LEGACY_v4.md` §1 — three contributions, key references listed there

---

### P-02: Update literature review

**Category:** Structure
**Depends on:** IDEA-B
**Affects:** P-01

**Context:** Since v4, several relevant papers appeared or became published versions. The lit review needs to incorporate:

**Sub-tasks:**
- [ ] Read and position Kim & Wooldridge (2025) — see IDEA-B in [`IDEAS_BACKLOG.md`](../explorations/IDEAS_BACKLOG.md)
- [ ] Check Callaway & Li (2019, published?) — distributional DiD, QTT estimation
- [ ] Check Roth & Sant'Anna (2023, published in Econometrica) — already cited, confirm citation details
- [ ] Check Biewen et al. (2025) — `biewen_etal2025_distr_DiD.pdf` — distributional DiD, possible overlap
- [ ] Check Vella et al. (2024) — `vella_etal2024_distr_DiD.pdf` — distributional DiD
- [ ] Check Borgen et al. (2022, published) — confirm published version replaces WP
- [ ] Scan for any new RIF-DiD empirical applications post-2022
- [ ] Update `literature.bib` (repo root) with any new/corrected entries

---

### P-03: Port Section 2 — RIF methodology

**Category:** Theory
**Depends on:** None (self-contained)
**Target:** `\section{RIF Methodology}` in `Ruemmele2026_RIF_DiD.tex`

**Sub-tasks:**
- [ ] Port core content from v4 §2 (equations 2.1-2.6 — see `LEGACY_v4.md` §2)
- [ ] Review exposition: is the IF → RIF → RIF regression flow clear for a general audience?
- [ ] Verify all equation numbering is consistent with new structure
- [ ] Check that the "critical insight for DiD" paragraph sets up §4 properly
- [ ] Figure 1 (RIF intuition TikZ) — port `figures/intuition_rif_general.tex`

---

### P-04: Port Section 3 — Distributional DiD methods

**Category:** Theory
**Depends on:** P-03
**Target:** `\section{Distributional DiD Methods}` in `Ruemmele2026_RIF_DiD.tex`

**Sub-tasks:**
- [ ] Port QTT/DTT definitions (eqs 3.1-3.2)
- [ ] Port QDiD assumption (eq 3.3) with rank-invariance interpretation
- [ ] Port DDiD assumption (eq 3.4) with mixture characterization (eq 3.5)
- [ ] Port "DDiD ≠> QDiD" result — critical for the paper's logic
- [ ] Review notation consistency with §2

---

### P-05: Port Section 4 — RIF and Distributional DiD

**Category:** Theory
**Depends on:** P-03, P-04
**Target:** `\section{RIF and Distributional DiD}` in `Ruemmele2026_RIF_DiD.tex`

**Context:** This is the core analytical section. Contains the pooled RIF critique + two solutions.

**Sub-tasks:**
- [ ] Port pooled RIF-DiD critique (eqs 4.2, 4.4 — three bias sources)
- [ ] Port DDiD-RIF solution (eqs 4.6-4.8)
- [ ] Port QDiD-RIF solution (eqs 4.9-4.12)
- [ ] Port Figures 2 and 3 (TikZ intuition diagrams)
- [ ] **Decision:** Should inference results (Theorem 3.1, Corollary 3.1) live here or in the appendix?
- [ ] If Kim/Wooldridge comparison (IDEA-B) is done: add positioning paragraph here or in §1?

---

### P-06: Port Section 5 — Monte Carlo (DGP 1 baseline)

**Category:** Simulations
**Depends on:** P-05 (theory must be finalized first)
**Target:** `\section{Monte Carlo Simulations}` in `Ruemmele2026_RIF_DiD.tex`

**Context:** v4 uses DGP 1 only. This task ports the baseline. Extensions (P-07, P-08, P-09) add to it.

**Sub-tasks:**
- [ ] Port DGP description (eqs 5.4-5.7 — mixture lognormal + rank-based treatment)
- [ ] Port bias decomposition framework (eqs 5.1-5.3)
- [ ] Port baseline results discussion (bias, RMSE, coefficient comparisons)
- [ ] Update figures to use MC-averaged versions (P-17, done)
- [ ] Update figure filenames in .tex to match current output (N=200000 vs N=100000)
- [ ] Port descriptives table (`MC_dgp_descriptives2_*.tex`)
- [ ] **Decision:** N=200K (current) vs N=400K (v4) for publication figures — depends on quality assessment

---

### P-07: Extend MC — four-DGP comparison

**Category:** Simulations
**Depends on:** P-06
**Exploration link:** [IDEA-C in IDEAS_BACKLOG.md](../explorations/IDEAS_BACKLOG.md#idea-c-full-dgp-comparison--four-dgps-spanning-the-identifying-assumption-space) / [Exploration 002](../explorations/002_dgp_comparison/)

**Context:** DGPs 2-4 are already coded in `scripts/R/R/01_dgp.R`. The simulation runner `explorations/002_dgp_comparison/R/sim_dgp_comparison.R` covers the cross-DGP comparison. Need to produce a unified comparison across all four DGPs.

**Sub-tasks:**
- [ ] Check what `sim_dgp_comparison.R` already produces
- [ ] Generate bias/RMSE figures for all 4 DGPs (parallel to current DGP 1 figures)
- [ ] Write prose interpreting results for each DGP (see IDEA-C table for expected patterns)
- [ ] Create summary comparison table (4 DGPs × 3 estimators)
- [ ] **Decision:** Main text or appendix? Probably: DGP 1 main text, DGPs 2-4 appendix with brief main-text summary

---

### P-08: Extend MC — varying sample sizes

**Category:** Simulations
**Depends on:** P-06
**Exploration link:** [IDEA-D in IDEAS_BACKLOG.md](../explorations/IDEAS_BACKLOG.md#idea-d-varying-sample-sizes-for-biasrmse--se-calibration-across-dgps)

**Sub-tasks:**
- [ ] Add N ∈ {5K, 10K, 50K} to bias/RMSE simulations
- [ ] Separate approximation bias (constant in N) from variance (shrinks with N)
- [ ] Produce convergence plots showing RMSE decomposition
- [ ] **Decision:** Scope this after P-07 results are in — may be appendix material

---

### P-09: Add inference simulation

**Category:** Simulations
**Depends on:** P-11 (inference appendix), P-06
**Exploration link:** [IDEA-A in IDEAS_BACKLOG.md](../explorations/IDEAS_BACKLOG.md#idea-a-validate-asymptotic-inference-in-practice-simulations-for-ddid-rif)

**Context:** Validate Theorem 3.1 / Corollary 3.1 via coverage probability and CI width simulations. `scripts/R/sims/sim_inference.R` already exists with partial coverage tracking.

**Sub-tasks:**
- [ ] Check what `sim_inference.R` already covers
- [ ] Coverage probability plots (nominal 95% CI vs actual coverage across quantiles)
- [ ] Analytical SE vs bootstrap SE comparison
- [ ] Sensitivity to bandwidth choice for f̂_{Y|11}
- [ ] Cluster-robust SE performance (if Lemma 3.1 is included)

---

### P-10: Port Section 6 — EITC application

**Category:** Application
**Depends on:** P-05
**Target:** `\section{Empirical Application: EITC}` in `Ruemmele2026_RIF_DiD.tex`

**Sub-tasks:**
- [ ] Port application description (OBRA93, Hoynes & Patel replication setup)
- [ ] Port specification (eq 6.1 — distribution regression with state-year FE, controls)
- [ ] Port results discussion (65th percentile comparison, 30-36% underestimation)
- [ ] Verify R code in `scripts/R/application/eitc_main_results.R` still reproduces v4 numbers
- [ ] Update figures/tables to current format
- [ ] **Decision:** Add inference results (CIs from Corollary 3.1) to the application? Depends on P-09/P-11

---

### P-11: Write inference appendix

**Category:** New content
**Depends on:** Exploration 001
**Target:** `\section{Detailed Inference Derivation}` (Appendix C) in `Ruemmele2026_RIF_DiD.tex`

**Context:** The full asymptotic proof lives in `explorations/001_inference_derivation/tex/inference_derivation_detailed.tex`. This task graduates the content to the paper.

**Sub-tasks:**
- [x] Review and finalize Exploration 001 content — literature review + constructive review completed 2026-04-04. 5 issues found (see `explorations/001_inference_derivation/inference_derivation.md`). Status upgraded to "Thought through".
- [ ] **Fix Issue 1 (MAJOR):** Rewrite Step 3b — replace Slutsky argument with test-inversion justification (Remedy R1). The CI formula is correct; the theoretical derivation path needs correction.
- [ ] **Fix Issue 2 (MEDIUM):** Strengthen Assumption 4 — add undersmoothing condition nh⁵→0 and bounded f''.
- [ ] **Fix Issue 4 (MEDIUM):** Clarify f_{Y|11} vs f_{Y⁰|11} in Proposition 3.4 approximation error.
- [ ] **Address Issue 5 (MEDIUM):** Add paragraph noting pointwise-only inference; cite Chernozhukov et al. (2013) for uniform bands.
- [ ] Graduate derivation to paper appendix
- [ ] Ensure Theorem 3.1, Corollary 3.1, Lemma 3.1 numbering aligns with main text references
- [ ] Add brief summary of inference results in main text §4 (1 paragraph + pointer to appendix)

---

### P-12: Port Appendix A1 — Formal appendix

**Category:** Theory
**Depends on:** P-04, P-05
**Target:** `\section{Formal Appendix}` in `Ruemmele2026_RIF_DiD.tex`

**Sub-tasks:**
- [ ] Port QDiD formal structure (rank invariance)
- [ ] Port DDiD formal structure (mixture decomposition)
- [ ] Port "DDiD ≠> QDiD" proof
- [ ] Port QTE_1 via DDiD-RIF (A1.3)
- [ ] Verify all cross-references to main text

---

### P-13: Port Appendix A2 — Reweighting

**Category:** Theory
**Depends on:** P-05
**Target:** `\section{Conditional DiD and Reweighting}` in `Ruemmele2026_RIF_DiD.tex`

**Sub-tasks:**
- [ ] Port conditional DDiD assumption (A2.1) and overlap condition (A2.2)
- [ ] Port counterfactual reweighting formula (A2.3-A2.4)
- [ ] Port implementation notes (multinomial logit → WLS)
- [ ] **Decision:** Expand this into a more prominent section? Covariates are practically important

---

### P-14: Write abstract

**Category:** Polish
**Depends on:** P-01, P-05, P-06 at minimum

**Sub-tasks:**
- [ ] Draft abstract once core sections are stable
- [ ] Ensure abstract mentions: (1) problem, (2) two solutions, (3) MC validation, (4) empirical finding
- [ ] Target length: 150-200 words (journal standard)

---

### P-15: Write conclusion

**Category:** Polish
**Depends on:** All content sections

**Sub-tasks:**
- [ ] Port v4 conclusion as starting point (`LEGACY_v4.md` §7)
- [ ] Update to reflect any new content (inference, DGP comparison, Kim/Wooldridge)
- [ ] Add practical recommendation paragraph (already in v4: "prefer DDiD-RIF")
- [ ] Add limitations and future directions

---

### P-16: Finalize figures and tables

**Category:** Polish
**Depends on:** P-06, P-07, P-10

**Sub-tasks:**
- [ ] Audit all figure filenames in .tex match actual output paths
- [ ] Verify `\home` path resolves correctly (currently `../`)
- [ ] Check EPS→PDF conversion for all simulation figures
- [ ] Confirm TikZ figures compile with gnuplot (`-shell-escape`)
- [ ] Standardize figure dimensions and font sizes across all panels

---

### P-17: Fix diff_dens figures (MC averaging)

**Category:** Simulations
**Status:** Done (2026-04-04)

**What was done:** Added MC averaging (B=100, N=200K) to `scripts/R/sims/sim_dgp_plots.R` for both the density panels (Fig 3.4) and pooled-vs-marginal panels (Fig 3.5). Root cause: single-draw sampling noise made theoretically identical CDF-difference curves visibly diverge.

**Remaining:** Run the updated script from RStudio and visually confirm quality. If curves aren't smooth enough, increase to B=500, N=400K (matching v4).

---

## Suggested Work Order

The tasks have dependencies. A reasonable execution order:

**Phase 1 — Foundation (can run in parallel):**
1. P-02 (lit review) + IDEA-B (Kim/Wooldridge) — informs all framing
2. P-03, P-04, P-12 (port theory sections + formal appendix) — self-contained porting

**Phase 2 — Core analysis:**
3. P-05 (RIF and DiD) — builds on P-03, P-04
4. P-01 (introduction) — requires P-02, IDEA-B, P-05

**Phase 3 — Simulations:**
5. P-06 (MC baseline) — port existing DGP 1 results
6. P-07 (four-DGP comparison) — extend from P-06
7. P-09 (inference simulation) — requires P-11

**Phase 4 — Application + new content:**
8. P-10 (EITC) — can start once P-05 done
9. P-11 (inference appendix) — requires Exploration 001 to mature
10. P-13 (reweighting appendix)

**Phase 5 — Polish:**
11. P-08 (varying N) — appendix, lower priority
12. P-14, P-15, P-16 (abstract, conclusion, figures)

---

## Conventions

- Tasks are numbered P-01 through P-NN
- Exploration links reference `IDEAS_BACKLOG.md` or `VERSION_DESCR.md` by IDEA or exploration number
- This file is a living document — update status and sub-task checkboxes as work progresses
- When a task is completed, mark status as "Done" and add completion date
- The `/end-of-day` skill updates this file at session end
