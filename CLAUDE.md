# CLAUDE.MD -- Academic Project Development with Claude Code

**Project:** RIF-DiD: Pitfalls and Remedies
**Author:** Marian Rümmele
**Institution:** University of Tübingen, School of Business and Economics
**Branch:** main

**Paper:** "Combining difference-in-differences and recentered influence functions to estimate quantile treatment effects — pitfalls and remedies"

**Core contribution:** Identifies LHS misspecification in pooled RIF-DiD; proposes two corrected estimators:
- `DDiD-RIF` — uses common trend in distributions; `QTT_τ = -γ_τ^DR / f_{Y|11}(q_{τ|11})`
- `QDiD-RIF` — uses common trend in quantiles (discrete comparison of subpopulation quantiles)
- `Pooled RIF` — standard approach included for comparison/bias demonstration

---

## Core Principles

- **Plan first** -- enter plan mode before non-trivial tasks; save plans to `quality_reports/plans/`
- **Verify after** -- compile/render and confirm output at the end of every task
- **Single source of truth** -- Beamer `.tex` is authoritative; Quarto `.qmd` derives from it
- **Quality gates** -- nothing ships below 80/100
- **[LEARN] tags** -- when corrected, save `[LEARN:category] wrong → right` to MEMORY.md

---

## Folder Structure

```
G:/Meine Ablage/0_Dissertation_projekte_backup/3_NEW_PROJECTS/2_RIF_DiD/
├── CLAUDE.MD                    # This file
├── .claude/                     # Rules, skills, agents, hooks
├── literature.bib               # Centralized bibliography (single source of truth)
├── Figures/                     # ALL figures: TikZ sources + R-generated output
├── Tables/                      # ALL R-generated LaTeX tables
├── Preambles/header.tex         # LaTeX headers
├── Slides/                      # Beamer .tex files
├── Quarto/                      # RevealJS .qmd files + theme
├── docs/                        # GitHub Pages (auto-generated)
├── scripts/                     # Utility scripts + R code
├── quality_reports/             # Plans, session logs, merge reports
├── explorations/                # Research sandbox (see rules)
├── templates/                   # Session log, quality report templates
├── paper/                   	 # Current paper version and corresponding slides 
├── data/                   	 # Data for application 
└── master_supporting_docs/      # Papers and existing slides

```

---

## Commands

```bash
# Compile working paper (3-pass XeLaTeX — requires -shell-escape for gnuplot CDFs)
# Note: gnuplot must be in PATH: C:\Program Files\gnuplot\bin
cd paper && xelatex -shell-escape -interaction=nonstopmode Ruemmele2026_RIF_DiD.tex
cd paper && bibtex Ruemmele2026_RIF_DiD
cd paper && xelatex -shell-escape -interaction=nonstopmode Ruemmele2026_RIF_DiD.tex
cd paper && xelatex -shell-escape -interaction=nonstopmode Ruemmele2026_RIF_DiD.tex

# Compile archived v4 (from ARCHIVE_v4/ subdirectory)
cd paper/ARCHIVE_v4 && xelatex -shell-escape -interaction=nonstopmode RIF_DiD_v4_PaperVersion.tex

# Compile slides (when Slides/ is populated)
cd Slides && TEXINPUTS=../Preambles:$TEXINPUTS xelatex -interaction=nonstopmode file.tex
BIBINPUTS=..:$BIBINPUTS bibtex file

# Run full simulation suite (~45-60 min)
Rscript scripts/R/00_run_all.R

# Quick test mode (~5-10 min)
Rscript scripts/R/00_run_all.R --quick

# Other run modes (see 00_run_all.R for full list)
Rscript scripts/R/00_run_all.R --sims-only         # simulations, no EITC
Rscript scripts/R/00_run_all.R --dgp-plots-only    # just DGP plots

# Deploy Quarto to GitHub Pages
./scripts/sync_to_docs.sh LectureN
```

---

## Quality Thresholds

| Score | Gate | Meaning |
|-------|------|---------|
| 80 | Commit | Good enough to save |
| 90 | PR | Ready for deployment |
| 95 | Excellence | Aspirational |

---

## Skills Quick Reference

| Command | What It Does |
|---------|-------------|
| `/compile-latex [file]` | 3-pass XeLaTeX + bibtex |
| `/deploy [LectureN]` | Render Quarto + sync to docs/ |
| `/extract-tikz [LectureN]` | TikZ → PDF → SVG |
| `/proofread [file]` | Grammar/typo/overflow review |
| `/visual-audit [file]` | Slide layout audit |
| `/pedagogy-review [file]` | Narrative, notation, pacing review |
| `/review-r [file]` | R code quality review |
| `/qa-quarto [LectureN]` | Adversarial Quarto vs Beamer QA |
| `/slide-excellence [file]` | Combined multi-agent review |
| `/translate-to-quarto [file]` | Beamer → Quarto translation |
| `/validate-bib` | Cross-reference citations |
| `/devils-advocate` | Challenge slide design |
| `/create-lecture` | Full lecture creation |
| `/commit [msg]` | Stage, commit, PR, merge |
| `/lit-review [topic]` | Literature search + synthesis |
| `/research-ideation [topic]` | Research questions + strategies |
| `/interview-me [topic]` | Interactive research interview |
| `/review-paper [file]` | Manuscript review |
| `/data-analysis [dataset]` | End-to-end R analysis |
| `/learn [skill-name]` | Extract discovery into persistent skill |
| `/context-status` | Show session health + context usage |
| `/deep-audit` | Repository-wide consistency audit |
| `/end-of-day` | Wrap up session: screen for open items, save handoff for next session |

---

## Beamer Custom Environments

*(To be defined when presentation slides are developed — `Slides/` is currently empty.)*

## Quarto CSS Classes

*(To be defined when Quarto slides are developed.)*

---

## Current Project State

### Paper (`paper/`)

**Working paper:** `paper/Ruemmele2026_RIF_DiD.tex` — self-contained, developed step by step
**Frozen baseline:** `paper/ARCHIVE_v4/RIF_DiD_v4_PaperVersion.tex` — do not edit
**v4 content summary:** `paper/LEGACY_v4.md` — quick-access reference for all v4 content
**Paper backlog:** `paper/PAPER_PLAN.md` — all paper tasks with status and sub-tasks
**Exploration index:** `explorations/VERSION_DESCR.md` — master list of all ideas
**Ideas backlog:** `explorations/IDEAS_BACKLOG.md` — pre-exploration research ideas

| Section | Status in Ruemmele2026 | Notes |
|---------|----------------------|-------|
| Introduction | Stub (TODO) | v4 content → `LEGACY_v4.md` §1 |
| RIF methodology | Stub (TODO) | v4 content → `LEGACY_v4.md` §2 |
| DiD framework | Stub (TODO) | v4 content → `LEGACY_v4.md` §3 |
| Core analysis | Stub (TODO) | v4 content → `LEGACY_v4.md` §4 |
| MC simulations | Stub (TODO) | v4 content → `LEGACY_v4.md` §5 |
| EITC application | Stub (TODO) | v4 content → `LEGACY_v4.md` §6 |
| Conclusion | Stub (TODO) | v4 content → `LEGACY_v4.md` §7 |
| Formal appendix | Stub (TODO) | v4 content → `LEGACY_v4.md` §A1 |
| Reweighting appendix | Stub (TODO) | v4 content → `LEGACY_v4.md` §A2 |
| Inference appendix | Planned (Exploration 001) | See `explorations/001_inference_derivation/` |

### R Code (`scripts/R/`)

**Production (in paper):**

| Module | File | Purpose |
|--------|------|---------|
| Master runner | `00_run_all.R` | Orchestrates production sims + EITC (supports `--quick`, `--sims-only`, `--dgp-plots-only`) |
| DGPs | `R/01_dgp.R` | 4 data generating processes |
| Estimators | `R/02_estimators.R` | DDiD-RIF, QDiD-RIF, pooled_rif_fast |
| Analytical SE | `R/03_analytical_se.R` | Variance (Corollary 1) — graduates with P-11 |
| Bootstrap | `R/04_bootstrap.R` | Nonparametric bootstrap inference — also used by EITC |
| Spec tests | `R/05_specification_tests.R` | KS test, Wald test (Propositions 4–5) — graduates with P-11 |
| Utilities | `R/06_utils.R` | Shared helpers |
| DGP plots | `sims/sim_dgp_plots.R` | Fig 3.4–3.5 (MC-averaged) |
| Bias/RMSE | `sims/sim_bias_rmse.R` | Fig 3.6–3.8 |
| Descriptives | `sims/sim_descriptives.R` | Table 3.1 |
| EITC | `application/eitc_main_results.R` | EITC QTT estimates |

**Exploration sims (not in paper yet):**

| File | Exploration | Purpose |
|------|-------------|---------|
| `explorations/001_inference_derivation/R/sim_inference.R` | 001 | Coverage, CI width (P-09) |
| `explorations/001_inference_derivation/R/eitc_se_comparison.R` | 001 | Analytical vs bootstrap SE |
| `explorations/001_inference_derivation/R/eitc_diagnostics.R` | 001 | Pre-trend tests (KS, Wald) |
| `explorations/002_dgp_comparison/R/sim_dgp_comparison.R` | 002 | Four-DGP bias/RMSE (P-07) |

**Output paths:** Figures → `Figures/` (repo root); Tables → `Tables/` (repo root); RDS intermediates → `scripts/R/output/`
**Data input:** `data/APPLICATION_EITC_poverty/dataverse_files/data_working/own_analysis.dta` (pre-built from Stata; no Stata required to run R scripts)

### Slides

| Type | Status |
|------|--------|
| Beamer (`Slides/`) | Not yet created |
| Quarto (`Quarto/`) | Theme ready; no .qmd files yet |
