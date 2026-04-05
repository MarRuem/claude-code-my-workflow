# Explorations — Version Description

## Overview

| ID  | Name                     | Brief description                                                    | Status         |
|-----|--------------------------|----------------------------------------------------------------------|----------------|
| 001 | Inference Derivation     | Add detailed asymptotic proof of DDiD-RIF as new appendix to paper   | Thought through |
| 002 | DGP Comparison           | Four-DGP MC comparison spanning the identifying assumption space     | First thoughts |
| 003 | Kim & Wooldridge (2025)  | Comparison of DDiD-RIF with Kim/Wooldridge; approximation argument   | First thoughts |

**Status codes:** First thoughts · Thought through · Included

**Backlog (pre-exploration ideas, not yet numbered):** [`IDEAS_BACKLOG.md`](IDEAS_BACKLOG.md)

---

## Baseline

- **File:** `paper/ARCHIVE_v4/RIF_DiD_v4_PaperVersion.tex` — FROZEN (v4, 74 pages, compiled 2026-04-03)
- **Reference summary:** `paper/LEGACY_v4.md` — section-by-section content summary for quick reference

## Working Paper

- **File:** `paper/Ruemmele2026_RIF_DiD.tex` — empty shell, developed step by step
- **Compile:** `cd paper && xelatex -shell-escape -interaction=nonstopmode Ruemmele2026_RIF_DiD.tex` (requires gnuplot in PATH: `C:\Program Files\gnuplot\bin`)

---

## Exploration Details

### 001 — Inference Derivation

- **Location:** `explorations/001_inference_derivation/`
- **Primary document:** `inference_derivation.md`
- **Companion .tex:** `tex/inference_derivation_detailed.tex`
- **Target:** New appendix in `Ruemmele2026_RIF_DiD.tex` (Appendix C or similar)
- **Status:** Thought through (literature review + constructive review completed 2026-04-04; 5 issues identified, see `inference_derivation.md`)

### 002 — DGP Comparison

- **Location:** `explorations/002_dgp_comparison/`
- **Primary document:** `README.md`
- **R script:** `R/sim_dgp_comparison.R`
- **Target:** Paper Section 5 extension (P-07 in `paper/PAPER_PLAN.md`)
- **Ideas backlog:** IDEA-C in `explorations/IDEAS_BACKLOG.md`
- **Status:** First thoughts

### 003 — Kim & Wooldridge (2025) Comparison

- **Location:** `explorations/003_kim_wooldridge_comparison/`
- **Primary document:** `README.md`
- **Analytical writeup:** `comparison_notes.md`
- **Companion .tex:** `tex/comparison_detailed.tex`
- **R script:** `R/sim_kim_wooldridge_dgp.R`
- **Target:** Paper Introduction + Related Literature (P-01, P-02 in `paper/PAPER_PLAN.md`)
- **Ideas backlog:** IDEA-B in `explorations/IDEAS_BACKLOG.md`
- **Cross-reference:** Exploration 001 — Issue 6 (IPW asymptotic theory) added there
- **Status:** First thoughts (simulation Phase 1 complete 2026-04-05; Phases 2–3 pending)

---

## Conventions

- Each exploration: `explorations/00N_name/` with `name.md` (primary) + `tex/` subdirectory for .tex companions
- **Companion .tex format:** standalone `article` class, single `pdflatex` run, no shared preamble dependencies
- **Graduate to paper:** edit `Ruemmele2026_RIF_DiD.tex`, update status here → Included, move folder to `ARCHIVE/completed_00N_name/`
- **Abandon:** move folder to `ARCHIVE/abandoned_00N_name/` with a note explaining why
- **Numbering:** zero-padded (`001`, `002`, ...) for chronological sorting
