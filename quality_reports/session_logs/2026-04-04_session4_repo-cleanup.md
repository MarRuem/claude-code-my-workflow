---
date: 2026-04-04
session: Repository structure cleanup — bibliography + R code separation + runners
status: Complete
---

## Goal

Execute the repo structure cleanup plan (`quality_reports/plans/2026-04-04_repo-structure-cleanup.md`): consolidate bibliography, separate production from exploratory R code, consolidate ad-hoc runner scripts, and clean up stale references.

## What Was Done

### Part 1: Bibliography — Single Source of Truth

- `git mv paper/literature.bib → literature.bib` (repo root)
- Deleted `Bibliography_base.bib` (empty template, zero entries)
- Updated `\bibliography{}` in 3 non-frozen .tex files:
  - `paper/Ruemmele2026_RIF_DiD.tex` → `\bibliography{../literature}`
  - `explorations/.../inference_derivation_detailed.tex` → `\bibliography{../../../literature}`
  - `master_supporting_docs/.../inference_derivation_beamer.tex` → `\bibliography{../../literature}`
- Updated CLAUDE.md folder structure: `Bibliography_base.bib` → `literature.bib`
- Updated PAPER_PLAN.md P-02 sub-task reference

### Part 2: R Code — Separate Production from Exploratory

**Moved 4 exploration scripts to exploration folders:**
- `scripts/R/sims/sim_inference.R` → `explorations/001_inference_derivation/R/`
- `scripts/R/application/eitc_se_comparison.R` → `explorations/001_inference_derivation/R/`
- `scripts/R/application/eitc_diagnostics.R` → `explorations/001_inference_derivation/R/`
- `scripts/R/sims/sim_dgp_comparison.R` → `explorations/002_dgp_comparison/R/`

**Added standalone preambles** to all 4 moved scripts — `if (!exists("base_dir"))` guard pattern so they work both standalone and when sourced from a parent runner.

**Added status headers** to all 6 library files (01-06):
- Production: `01_dgp.R`, `02_estimators.R`, `06_utils.R`
- Exploration 001: `03_analytical_se.R`, `04_bootstrap.R`, `05_specification_tests.R`

**Created Exploration 002:** `explorations/002_dgp_comparison/` with `README.md`

### Part 3: Consolidate Runner Scripts

- Deleted 4 ad-hoc runners: `run_new_sims.R`, `run_sims_only.R`, `run_sims_no_inference.R`, `run_dgp_comparison_only.R`
- Updated `00_run_all.R`: added `--sims-only` and `--dgp-plots-only` flags with conditional sourcing
- Removed exploration sims from master runner (they now have own standalone preambles)

### Part 4: Stale Reference Cleanup

**Library file headers:** Updated equation references from "chapter 3" / "eq. 3.XX" to paper-agnostic descriptions pointing to exploration documents.

**All cat() output across 8 R scripts:** Replaced "Fig 3.X" / "Table 3.X" with descriptive labels. Old numbers preserved as `(v4: Fig X.Y)` in comments only for traceability.

**README rewrite:** `scripts/R/README.md` completely rewritten — removed all stale paths (`MISSING_SIMS/`, `OWN_SIM/`) and chapter references. Now contains systematic overview of all R code across `scripts/R/` and `explorations/`.

### Documentation Updates

- `explorations/VERSION_DESCR.md` — added Exploration 002 entry
- `explorations/IDEAS_BACKLOG.md` — linked IDEA-C to Exploration 002
- `paper/PAPER_PLAN.md` — linked P-07 to Exploration 002, updated bib reference
- `CLAUDE.md` — updated folder structure, R module table, compile commands

### Skills Created

- `/r-script-migration` — guard preamble pattern for moving R scripts between locations
- `/stale-reference-cleanup` — three-layer approach for cleaning old numbered references

## Design Decisions

1. **Library files stay in `scripts/R/R/`** — files 03-05 are shared dependencies of both production and exploration scripts. Moving them would break `eitc_main_results.R` (uses bootstrap).
2. **Guard preamble pattern** — `if (!exists("base_dir"))` lets moved scripts work both standalone and when sourced from a parent. Harmless overhead.
3. **Three-layer reference cleanup** — descriptive labels in cat() (user-facing), descriptive + old number in comments (developer-facing), paper-agnostic descriptions in headers.
4. **`--skip-inference` flag removed** — exploration sims are no longer in the master runner, so the flag became a no-op.

## Pending

- **Run sim_dgp_plots.R from RStudio** — MC-averaged code ready, needs visual quality check
- **Commit all changes** — `git status` shows ~20 modified files, ready for commit


---
**Context compaction (auto) at 13:33**
Check git log and quality_reports/plans/ for current state.


---
**Context compaction (auto) at 13:33**
Check git log and quality_reports/plans/ for current state.


---
**Context compaction (auto) at 13:34**
Check git log and quality_reports/plans/ for current state.


---
**Context compaction (auto) at 13:42**
Check git log and quality_reports/plans/ for current state.


---
**Context compaction (auto) at 14:03**
Check git log and quality_reports/plans/ for current state.
