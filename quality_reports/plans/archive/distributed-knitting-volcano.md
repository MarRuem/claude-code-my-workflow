# Plan: Exploration Workflow, Archive, & New Paper File

**Status:** DRAFT
**Date:** 2026-04-03

---

## Context

The paper is at v4 (74 pages, clean compile). This plan establishes the workflow for exploring new ideas and building the next version of the paper. Key design decisions:

- `Ruemmele2026_RIF_DiD.tex` **starts empty** — developed step by step, not a copy of v4
- Each exploration has `.tex` files in a dedicated `tex/` subdirectory for oversight
- `explorations/VERSION_DESCR.md` leads with a summary table (status: First thoughts / Thought through / Included)
- A `paper/LEGACY_v4.md` summarizes the v4 paper content for efficient future reference
- v4 files are archived in `paper/ARCHIVE_v4/`

---

## Step 1 — Archive v4 Files

Create `paper/ARCHIVE_v4/` and move these files:

| Move to `ARCHIVE_v4/` | Keep in `paper/` |
|-----------------------|-----------------|
| `RIF_DiD_v4_PaperVersion.tex` | `literature.bib` |
| `RIF_DiD_v4_PaperVersion.pdf` | `figures/` |
| `RIF_DiD_v4_PaperVersion.bbl` | `tables/` |
| `RIF_DiD_v4_PaperVersion.aux` (+ `.log`, `.synctex.gz`) | `graphs/` |
| `sections/` (entire subdirectory) | |

`inference_derivation_detailed.tex` → goes to **explorations** (not archive).

---

## Step 2 — Create `paper/LEGACY_v4.md`

A reference document summarizing v4 content for efficient in-session retrieval. Sections:

- **Paper overview**: title, core contribution, 3 estimators (DDiD-RIF, QDiD-RIF, Pooled RIF), identification assumptions
- **Section-by-section summary**: for each of the 9 sections — key arguments, main results, estimators defined
- **Key equations & notation**: central formulas (QTT, γ_τ^DR, RIF definition, IF formula)
- **Propositions & theorems**: list with one-line descriptions
- **DGPs**: describe all 4 data generating processes used in simulations
- **EITC application**: what data, what results, what the Hoynes & Patel replication shows
- **Figures**: what each intuition figure shows
- **Cross-references**: which section references which

This file is read-only reference — never edited after creation (it describes the frozen v4 baseline).

---

## Step 3 — Create `paper/Ruemmele2026_RIF_DiD.tex` (Empty Shell)

A minimal skeleton, **not** a copy of v4. Starts with preamble + empty document body with section stubs:

```latex
\documentclass[12pt,a4paper]{article}
% [shared packages and macros from v4 preamble]

\begin{document}
\maketitle
\begin{abstract}
% TODO
\end{abstract}

\section{Introduction}
% TODO

\section{...}
% ...

\end{document}
```

Content is added section by section as ideas mature from explorations. The `\home` macro and `\input{}` calls for figures/tables are added only when those sections are developed.

---

## Step 4 — Exploration 001: Inference Derivation

**Idea**: Integrate the detailed asymptotic inference derivation (currently in `inference_derivation_detailed.tex`) into the main paper as a formal appendix (Appendix A3 or similar).

The derivation covers:
- **Theorem 3.1** (asymptotic normality of DDiD-RIF): three complications — (a) generated regressor, (b) kernel density convergence at slower rate, (c) non-differentiable indicator → Donsker classes
- **Corollary 3.1**: variance estimator
- **Lemma 3.1**: cluster-robust inference
- **Proposition 3.4**: approximation error bound

**Exploration folder structure:**

```
explorations/
├── VERSION_DESCR.md
└── 001_inference_derivation/
    ├── inference_derivation.md        ← PRIMARY (markdown exploration write-up)
    └── tex/
        └── inference_derivation_detailed.tex  ← moved from paper/, lightly reframed
```

**`inference_derivation.md`** covers:
- Status header
- What the idea is: adding Appendix A3 to `Ruemmele2026_RIF_DiD.tex`
- Summary of the existing derivation (what's already written, what's well-developed)
- Integration decisions to make: verbatim vs. compressed, where in the paper, cross-reference updates
- Open questions / next steps

**`inference_derivation_detailed.tex`** reframing (minimal edits):
- Update title/abstract: frame as exploration document, not standalone companion
- Add a note at top: "Exploration 001 — Target: Appendix A3 of Ruemmele2026_RIF_DiD.tex"
- Replace "Chapter 3" references → "the main paper"
- Keep all mathematical content intact

---

## Step 5 — Create `explorations/VERSION_DESCR.md`

Leads with a **summary table** at the very top:

```markdown
# Explorations — Version Description

## Overview

| ID  | Name                    | Brief description                                          | Status          |
|-----|-------------------------|------------------------------------------------------------|-----------------|
| 001 | Inference Derivation    | Add detailed asymptotic proof as Appendix A3 to paper      | First thoughts  |

**Status codes:** First thoughts · Thought through · Included

---

## Baseline
- `paper/ARCHIVE_v4/RIF_DiD_v4_PaperVersion.tex` — FROZEN (v4, 74 pages, 2026-04-03)
- Reference summary: `paper/LEGACY_v4.md`

## Working Paper
- `paper/Ruemmele2026_RIF_DiD.tex` — empty shell, developed step by step

## Conventions
- Each exploration: `explorations/00N_name/` with `name.md` (primary) + `tex/name.tex` (companion)
- `.tex` companions: standalone `article` class, single `pdflatex` run
- Graduate: edit `Ruemmele2026_RIF_DiD.tex`, update status → Included, move to `ARCHIVE/completed_00N/`
```

---

## Step 6 — Update `CLAUDE.md`

- Current Project State: add `Ruemmele2026_RIF_DiD.tex` (empty, in progress), note v4 is archived
- Compilation: add `-shell-escape` flag + note on gnuplot PATH
- Add note: `explorations/VERSION_DESCR.md` is the master exploration index

---

## Files Created / Moved / Modified

| File | Action |
|------|--------|
| `paper/ARCHIVE_v4/` | **Create** directory |
| `paper/ARCHIVE_v4/RIF_DiD_v4_PaperVersion.*` | **Move** from `paper/` |
| `paper/ARCHIVE_v4/sections/` | **Move** from `paper/sections/` |
| `paper/LEGACY_v4.md` | **Create** — v4 content summary |
| `paper/Ruemmele2026_RIF_DiD.tex` | **Create** — empty shell |
| `explorations/VERSION_DESCR.md` | **Create** — master index with summary table |
| `explorations/001_inference_derivation/inference_derivation.md` | **Create** |
| `explorations/001_inference_derivation/tex/inference_derivation_detailed.tex` | **Move + reframe** |
| `CLAUDE.md` | **Update** |

---

## Verification

1. `paper/Ruemmele2026_RIF_DiD.tex` compiles (empty shell — just checks preamble is valid)
2. `explorations/VERSION_DESCR.md` renders: table is at the top, 001 listed
3. `explorations/001_inference_derivation/inference_derivation.md` clearly frames the idea
4. `paper/ARCHIVE_v4/RIF_DiD_v4_PaperVersion.tex` still compilable from its new location (path check)
5. `paper/LEGACY_v4.md` covers all 9 sections with key results
