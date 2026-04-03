# Explorations — Version Description

## Overview

| ID  | Name                     | Brief description                                                    | Status         |
|-----|--------------------------|----------------------------------------------------------------------|----------------|
| 001 | Inference Derivation     | Add detailed asymptotic proof of DDiD-RIF as new appendix to paper   | First thoughts |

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
- **Status:** First thoughts

---

## Conventions

- Each exploration: `explorations/00N_name/` with `name.md` (primary) + `tex/` subdirectory for .tex companions
- **Companion .tex format:** standalone `article` class, single `pdflatex` run, no shared preamble dependencies
- **Graduate to paper:** edit `Ruemmele2026_RIF_DiD.tex`, update status here → Included, move folder to `ARCHIVE/completed_00N_name/`
- **Abandon:** move folder to `ARCHIVE/abandoned_00N_name/` with a note explaining why
- **Numbering:** zero-padded (`001`, `002`, ...) for chronological sorting
