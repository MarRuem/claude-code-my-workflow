# Plan: Repository Structure Cleanup — Bibliography + R Code + Runners

**Status:** COMPLETED
**Date:** 2026-04-04

## Context

The repository has structural loose ends from its evolution:
1. **Two .bib files** — an empty template at root (`Bibliography_base.bib`) and the real one in `paper/literature.bib` (357 entries). Exploration .tex files can't find it.
2. **R library files mix production and exploratory code** — files 03-05 implement inference/testing (not in v4) but are dependencies of both exploratory AND production scripts (e.g., EITC application uses bootstrap).
3. **Four ad-hoc runner scripts** duplicate 90% of `00_run_all.R` boilerplate.
4. **Chapter 3 equation references** throughout R code are stale (from a dissertation chapter structure, not the current paper).

## Part 1: Bibliography — Single Source of Truth

### What

- Move `paper/literature.bib` → `literature.bib` (repo root)
- Delete `Bibliography_base.bib` (empty template, no entries)
- Update all `\bibliography{}` references

### Why root?

The bib file is consumed by:
- `paper/Ruemmele2026_RIF_DiD.tex` — `\bibliography{literature}`
- `explorations/001_inference_derivation/tex/inference_derivation_detailed.tex` — `\bibliography{literature}`
- `master_supporting_docs/supporting_slides/inference_derivation_beamer.tex` — `\bibliography{literature}`
- `paper/ARCHIVE_v4/RIF_DiD_v4_PaperVersion.tex` — `\bibliography{literature.bib}` (frozen, don't touch)

From the root, every subdirectory can reach it via `BIBINPUTS` or a relative path. Each .tex compilation command sets `BIBINPUTS=../../:$BIBINPUTS` (or appropriate depth).

### Files to modify

| File | Change |
|------|--------|
| `paper/literature.bib` | `git mv` → `literature.bib` (root) |
| `Bibliography_base.bib` | Delete |
| `paper/Ruemmele2026_RIF_DiD.tex` | `\bibliography{../literature}` or rely on BIBINPUTS |
| `explorations/.../inference_derivation_detailed.tex` | `\bibliography{../../../literature}` or rely on BIBINPUTS |
| `CLAUDE.md` | Update bib reference (currently says `Bibliography_base.bib`) |
| Compile commands in CLAUDE.md | Add `BIBINPUTS=..:$BIBINPUTS` to paper compile; add similar for explorations |

**Note:** `paper/ARCHIVE_v4/` is FROZEN — do NOT modify. Its `\bibliography{literature.bib}` will break, but that's expected (it had its own copy previously and is an archive).

---

## Part 2: R Code — Separate Production from Exploratory

### The dependency problem

Moving library files 03-05 wholesale to explorations/ would break production scripts:
- `eitc_main_results.R` (production) calls `bootstrap_ddid_rif()` from `04_bootstrap.R`
- `sim_dgp_comparison.R` calls `analytical_variance_multi()` from `03_analytical_se.R`

### Solution: Keep library files together, move only simulation scripts

The R library files (01-06) are **building blocks** — they define functions, not run simulations. Even the "exploratory" ones (03-05) will eventually be in the final paper. Keep them all in `scripts/R/R/`.

What IS cleanly separable: **simulation scripts** that produce specific figures/tables for explorations that aren't in the paper yet.

### Proposed structure

```
scripts/R/
├── 00_run_all.R              # Master runner (consolidated, see Part 3)
├── R/                        # Library: function definitions (ALL stay here)
│   ├── 01_dgp.R              # Production
│   ├── 02_estimators.R       # Production
│   ├── 03_analytical_se.R    # Inference (Exploration 001) — graduates with P-11
│   ├── 04_bootstrap.R        # Inference — also used by EITC production
│   ├── 05_specification_tests.R  # Pre-trend tests — graduates with P-11
│   └── 06_utils.R            # Production
├── sims/                     # Production simulation scripts (in v4 / new paper)
│   ├── sim_dgp_plots.R       # Fig 3.4-3.5
│   ├── sim_bias_rmse.R       # Fig 3.6-3.8
│   └── sim_descriptives.R    # Table 3.1
├── application/              # EITC application
│   └── eitc_main_results.R   # Production
└── output/                   # RDS intermediates
```

**Moved to explorations:**

```
explorations/001_inference_derivation/
├── R/
│   ├── sim_inference.R           # ← from scripts/R/sims/
│   └── eitc_se_comparison.R      # ← from scripts/R/application/
│   └── eitc_diagnostics.R        # ← from scripts/R/application/
└── ...

explorations/002_dgp_comparison/    # NEW exploration folder
├── R/
│   └── sim_dgp_comparison.R       # ← from scripts/R/sims/
└── README.md
```

Each exploration's R scripts source the shared library from `scripts/R/R/` via relative paths:
```r
r_dir <- normalizePath(file.path(base_dir, "scripts", "R", "R"))
source(file.path(r_dir, "01_dgp.R"))
# etc.
```

### Library file cleanup

For files that stay in `scripts/R/R/`:
- **Update stale references:** Replace "chapter 3" / "eq. 3.XX" with paper-agnostic descriptions or references to the exploration document
- **Add status headers** to each file:
  ```r
  # Status: Production (in paper since v4)
  # Status: Exploration 001 (inference) — graduates to paper with P-11
  ```

---

## Part 3: Consolidate Runner Scripts

### What

Replace 4 ad-hoc runners with flags in `00_run_all.R`:

```bash
Rscript scripts/R/00_run_all.R                    # full run (sims + EITC)
Rscript scripts/R/00_run_all.R --quick             # quick test
Rscript scripts/R/00_run_all.R --sims-only         # simulations, no EITC
Rscript scripts/R/00_run_all.R --skip-inference     # skip sim_inference.R
Rscript scripts/R/00_run_all.R --dgp-plots-only    # just DGP plots
```

### Delete

- `run_new_sims.R`
- `run_sims_only.R`
- `run_sims_no_inference.R`
- `run_dgp_comparison_only.R`

### Implementation

Add flag parsing to `00_run_all.R`:
```r
args <- commandArgs(trailingOnly = TRUE)
QUICK_TEST      <- ("--quick" %in% args)
SIMS_ONLY       <- ("--sims-only" %in% args)
SKIP_INFERENCE  <- ("--skip-inference" %in% args)
DGP_PLOTS_ONLY  <- ("--dgp-plots-only" %in% args)
```

Then wrap each `source()` call in conditionals.

**Note:** `00_run_all.R` will only source production sims from `scripts/R/sims/`. Exploration sims (sim_inference, sim_dgp_comparison) get their own runners inside their exploration folders.

---

## Part 4: Update stale equation references

All R code comments referencing "Chapter 3", "eq. 3.XX", "Fig 3.X", "Table 3.X" need updating. These are from a dissertation chapter structure.

### Approach

- In **production** files: replace with paper-section references that match `Ruemmele2026_RIF_DiD.tex` labels (e.g., "eq. 3.16" → "Corollary 1, see paper §4")
- In **exploration** files: replace with exploration document references (e.g., "eq. 3.31" → "Lemma 3.1 in explorations/001_inference_derivation/")
- Keep a comment at top of each file pointing to the relevant paper section

---

## Execution Order

1. **Part 1 (bib)** — quick, low risk, unblocks exploration .tex compilation
2. **Part 3 (runners)** — delete 4 files, modify 1 — reduces clutter before the R moves
3. **Part 2 (R code split)** — the biggest change; move files, update paths, create exploration 002
4. **Part 4 (equation refs)** — cosmetic, do last

## Verification

1. **Bib:** Compile `paper/Ruemmele2026_RIF_DiD.tex` — bibtex resolves all citations
2. **R production:** `Rscript scripts/R/00_run_all.R --quick` completes without errors
3. **R exploration:** Run `sim_inference.R` from its new exploration location — sources shared libs correctly
4. **No broken imports:** `grep -r "source(" scripts/R/ explorations/` — all paths resolve

## Files Summary

| Action | File |
|--------|------|
| Move | `paper/literature.bib` → `literature.bib` |
| Delete | `Bibliography_base.bib` |
| Delete | `scripts/R/run_new_sims.R` |
| Delete | `scripts/R/run_sims_only.R` |
| Delete | `scripts/R/run_sims_no_inference.R` |
| Delete | `scripts/R/run_dgp_comparison_only.R` |
| Move | `scripts/R/sims/sim_inference.R` → `explorations/001_inference_derivation/R/` |
| Move | `scripts/R/application/eitc_se_comparison.R` → `explorations/001_inference_derivation/R/` |
| Move | `scripts/R/application/eitc_diagnostics.R` → `explorations/001_inference_derivation/R/` |
| Move | `scripts/R/sims/sim_dgp_comparison.R` → `explorations/002_dgp_comparison/R/` |
| Create | `explorations/002_dgp_comparison/README.md` |
| Edit | `scripts/R/00_run_all.R` — add flags, remove exploration sources |
| Edit | `CLAUDE.md` — update bib reference, R module table, compile commands |
| Edit | `paper/Ruemmele2026_RIF_DiD.tex` — update `\bibliography{}` path |
| Edit | `explorations/.../inference_derivation_detailed.tex` — update `\bibliography{}` path |
| Edit | All R files — update stale chapter/equation references |
| Update | `explorations/VERSION_DESCR.md` — add Exploration 002 |
| Update | `explorations/IDEAS_BACKLOG.md` — link IDEA-C → Exploration 002 |
| Update | `paper/PAPER_PLAN.md` — link P-07 → Exploration 002 |
