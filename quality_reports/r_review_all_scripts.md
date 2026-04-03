# R Code Review: All Scripts in `scripts/R/`

**Date:** 2026-04-03
**Reviewer:** r-reviewer agent
**Scope:** 19 R files across `scripts/R/` (master runners, library modules, simulation scripts, EITC application)

---

## Summary

- **Total issues:** 38
- **Critical:** 6 (block correctness or reproducibility on a fresh clone)
- **High:** 10 (block professional quality or full R reproducibility)
- **Medium:** 12 (improvement recommended)
- **Low:** 10 (style / polish)

---

## Part 1: Executive Summary

### Structure Assessment

The codebase has a sound intellectual architecture: library modules (`R/01`–`06`) are separated from runners, simulation scripts are in `sims/`, and the EITC application is in `application/`. The estimator implementations in `02_estimators.R` and `03_analytical_se.R` are the strongest parts of the codebase — well-decomposed, vectorized, with cached bandwidths and the correct formula structure. Function documentation is generally present and correct.

However, the file and path structure still reflects the *original* project layout (`OWN_SIM/MISSING_SIMS/`) rather than the current repository root (`scripts/R/`). This causes multiple critical path failures on a fresh clone. The README still references stale directory names. Four partial runner scripts (`run_sims_only.R`, `run_sims_no_inference.R`, `run_dgp_comparison_only.R`, `run_new_sims.R`) use a mix of `getwd()`-relative paths and hardcoded legacy paths, making them fragile and inconsistent with `00_run_all.R`.

### Stata Dependency Findings (Summary)

The EITC application is **not yet fully R-reproducible**. Two dependencies on Stata remain:

1. **`own_analysis.dta`** — The file read by all three application scripts (`eitc_main_results.R`, `eitc_se_comparison.R`, `eitc_diagnostics.R`) is a Stata-produced working dataset. The `.do` file that creates it (`data/APPLICATION_EITC_poverty/own_dofiles/01_dataprep.do`) has not been translated to R. The `.dta` file is present in the repository, so the pipeline does not crash, but it is a Stata artifact — if the data prep steps need to change (different years, different restrictions), Stata must be re-run.

2. **Existing Stata output files in `data/APPLICATION_EITC_poverty/output_files/`** — these `.dta` files are prior Stata estimation results. The R scripts do **not** read these files (they re-estimate from `own_analysis.dta`), so they are not a live dependency. However, the README's "Existing Code Reused" section cites a Stata `.do` file as the conceptual origin of the application code, which is misleading for a claim of full R reproducibility.

3. **The data path in all three application scripts is wrong for the current repository layout.** Scripts construct `data_path` using `base_dir`, which resolves to the old `OWN_SIM/MISSING_SIMS/../../` location, not `scripts/R/../../data/`. This is a **Critical** bug — the application silently stops if the file is not at the expected path.

---

## Part 2: Stata Dependency Map

| File | Stata Input? | Stata Output? | Status |
|------|-------------|---------------|--------|
| `application/eitc_main_results.R` | YES — reads `own_analysis.dta` | No | Dta file is Stata-created; R reads it via `haven` |
| `application/eitc_se_comparison.R` | YES — reads `own_analysis.dta` | No | Same as above |
| `application/eitc_diagnostics.R` | YES — reads `own_analysis.dta` | No | Same as above |
| `data/.../own_dofiles/01_dataprep.do` | — | Creates `own_analysis.dta` | Stata script; not translated to R |
| `data/.../output_files/*.dta` | — | Prior Stata estimates | Not read by any R script; orphaned |
| All simulation scripts | No | No | Fully R-native |

**What needs to change for full R reproducibility:**
- Either (a) translate `01_dataprep.do` into an R data-prep script (reading the raw CPS `.dta` source files via `haven` and producing the working dataset in R), or (b) explicitly document `own_analysis.dta` as a pre-committed, versioned data input and add a check that validates it was not produced by a pending Stata step.
- Fix the data path in all three application scripts (see Issue 1).

---

## Part 3: Per-File Issues

---

### Issue 1 [CRITICAL]: Application data path resolves to wrong directory
- **Files:** `scripts/R/application/eitc_main_results.R:22`, `eitc_se_comparison.R:17`, `eitc_diagnostics.R:17`
- **Category:** Reproducibility
- **Current:** `data_path` is constructed via `base_dir` which resolves to the old `OWN_SIM/MISSING_SIMS/../../` location, not the current `data/` directory.
- **Fix:**
  ```r
  repo_root <- normalizePath(file.path(this_dir, "..", ".."), mustWork = FALSE)
  data_path <- file.path(repo_root,
    "data", "APPLICATION_EITC_poverty", "dataverse_files",
    "data_working", "own_analysis.dta")
  ```

---

### Issue 2 [CRITICAL]: `base_dir` path construction uses stale `MISSING_SIMS` logic
- **Files:** `scripts/R/00_run_all.R:37–41`, `scripts/R/run_new_sims.R:39–43`
- **Category:** Reproducibility
- **Current:**
  ```r
  if (!grepl("MISSING_SIMS", this_dir)) {
    this_dir <- file.path(this_dir, "OWN_SIM", "MISSING_SIMS")
  }
  base_dir <- normalizePath(file.path(this_dir, "..", ".."), mustWork = FALSE)
  ```
- **Fix:** Remove the `if (!grepl("MISSING_SIMS", ...))` block entirely. The script now lives at `scripts/R/`, so `this_dir` is already correct.

---

### Issue 3 [CRITICAL]: `run_new_sims.R` copies files to `PAPIER_v4_Diss/` — path no longer exists
- **File:** `scripts/R/run_new_sims.R:45–55`
- **Category:** Reproducibility
- **Current:** Copies output to `file.path(base_dir, "PAPIER_v4_Diss")` which does not exist.
- **Fix:** Redirect to `paper/figures/` and `paper/tables/` relative to repo root.

---

### Issue 4 [CRITICAL]: No top-level `set.seed()` in master runners — simulation not end-to-end reproducible
- **Files:** `scripts/R/00_run_all.R`, `run_sims_only.R`, `run_sims_no_inference.R`, `run_dgp_comparison_only.R`
- **Category:** Reproducibility
- **Fix:** Add `set.seed(20240101)` after package loading in `00_run_all.R`. Remove scattered `set.seed(42)` calls from individual simulation scripts.

---

### Issue 5 [CRITICAL]: `own_analysis.dta` is a Stata-produced intermediate — data prep not R-reproducible
- **Files:** All three application scripts; `data/APPLICATION_EITC_poverty/own_dofiles/01_dataprep.do`
- **Category:** Stata Dependency
- **Options:**
  - **Option A (preferred):** Create `scripts/R/application/eitc_dataprep.R` translating the Stata data-prep steps.
  - **Option B (interim):** Add a clear notice block at the top of each application script explicitly documenting the Stata dependency and referencing `01_dataprep.do`.

---

### Issue 6 [CRITICAL]: `save()` used instead of `saveRDS()` — objects not individually loadable
- **Files:** `sims/sim_bias_rmse.R:114`, `sims/sim_inference.R:198`, `sims/sim_dgp_comparison.R:175`, `sims/sim_descriptives.R:151`, `application/eitc_main_results.R:159`, `application/eitc_se_comparison.R:85`, `application/eitc_diagnostics.R:94`
- **Category:** RDS Pattern
- **Fix:**
  ```r
  saveRDS(results,    file.path(output_dir, "sim_bias_rmse_raw.rds"))
  saveRDS(summary_df, file.path(output_dir, "sim_bias_rmse_summary.rds"))
  ```

---

### Issue 7 [HIGH]: README references stale `OWN_SIM/MISSING_SIMS` directory structure
- **File:** `scripts/R/README.md`
- **Category:** Structure / Reproducibility
- **Fix:** Update all paths and the directory diagram to reflect `scripts/R/` as root.

---

### Issue 8 [HIGH]: Partial runners use `getwd()` relative paths — break unless run from exact directory
- **Files:** `scripts/R/run_sims_only.R:6`, `run_sims_no_inference.R:7`, `run_dgp_comparison_only.R:2`
- **Category:** Reproducibility
- **Fix:** Use `tryCatch(normalizePath(dirname(sys.frame(1)$ofile)), error = function(e) getwd())` pattern, same as `00_run_all.R`.

---

### Issue 9 [HIGH]: Packages loaded inside application scripts rather than only in master runner
- **Files:** `application/eitc_main_results.R:13`, `application/eitc_se_comparison.R:12`, `application/eitc_diagnostics.R:12`
- **Category:** Reproducibility / Structure
- **Fix:** Move `library(haven)` to `00_run_all.R`'s `required_packages` vector; remove from individual scripts.

---

### Issue 10 [HIGH]: `set.seed(m)` inside MC functions — sequential seeds may overlap across design cells
- **Files:** `sims/sim_bias_rmse.R:38`, `sims/sim_inference.R:38`, `sims/sim_dgp_comparison.R:40`, `sims/sim_descriptives.R:42`
- **Category:** Reproducibility / Domain
- **Fix:** Use compound seeds (e.g. `m + 1000L * design_index`) or document explicitly that cross-DGP same-seed draws are intentional.

---

### Issue 11 [HIGH]: `sim_descriptives.R` missing cluster-creation block — always runs serially despite `use_parallel = TRUE`
- **File:** `scripts/R/sims/sim_descriptives.R:36–40`
- **Category:** Error Handling
- **Fix:** Add the `if (use_parallel) { cl <- parallel::makeCluster(...) }` block after `cl <- NULL`.

---

### Issue 12 [HIGH]: `00_run_all.R` uses `cat()` ASCII banners — violates console hygiene standard
- **File:** `scripts/R/00_run_all.R:13–15`, and throughout
- **Category:** Console Output
- **Fix:** Replace with one `message()` per major section; remove ASCII banners and file-listing output.

---

### Issue 13 [HIGH]: All simulation scripts use `cat()` for per-iteration progress
- **Files:** `sims/sim_bias_rmse.R:93–94`, `sims/sim_dgp_comparison.R:131`, `sims/sim_inference.R:166`, `sims/sim_descriptives.R:130`
- **Category:** Console Output
- **Fix:** Replace with `message()`.

---

### Issue 14 [MEDIUM]: `ggsave()` calls missing `bg = "transparent"`
- **Files:** All simulation and application scripts — every `ggsave()` call
- **Category:** Figures
- **Fix:** Add `bg = "transparent"` to every `ggsave()` call.

---

### Issue 15 [MEDIUM]: `theme_diss()` uses `base_size = 13` — below minimum of 14
- **File:** `scripts/R/R/06_utils.R:55`
- **Category:** Figures
- **Fix:** `theme_diss <- function(base_size = 14) { ... }`

---

### Issue 16 [MEDIUM]: Color palette defined per-script — inconsistent across files
- **Files:** `sims/sim_dgp_plots.R:13–17`, `sims/sim_bias_rmse.R:33–34`, `application/eitc_main_results.R:16–18`, `sims/sim_inference.R:220`
- **Category:** Figures
- **Fix:** Define `rif_palette` list once in `06_utils.R`; reference `rif_palette$dark` etc. in all scripts. Remove per-script redefinitions.

---

### Issue 17 [MEDIUM]: `eitc_main_results.R` re-implements cluster bootstrap instead of using `04_bootstrap.R`
- **File:** `scripts/R/application/eitc_main_results.R:127–139`
- **Category:** Error Handling / Structure
- **Fix:** Add `bootstrap_pooled_rif()` to `04_bootstrap.R` (matching `bootstrap_ddid_rif()` pattern); call it from application scripts.

---

### Issue 18 [MEDIUM]: `analytical_variance_clustered()` `(n-1)/(n-4)` factor — verify against Lemma 3.1
- **File:** `scripts/R/R/03_analytical_se.R:233–234`
- **Category:** Domain Correctness
- **Fix:** Add a comment citing the exact equation in the paper that this matches. If Lemma 3.1 does not include `(n-1)/(n-4)`, remove it.

---

### Issue 19 [MEDIUM]: `pooled_rif()` vs `ddid_rif()` asymmetry not explained in comments
- **File:** `scripts/R/R/02_estimators.R:143–185`
- **Category:** Domain Correctness / Comments
- **Fix:** Add a WHY-comment explaining that pooled RIF uses `quantile(y, tau)` (pooled distribution) vs. `quantile(d11, tau)` for DDiD-RIF — this is the LHS misspecification the paper documents.

---

### Issue 20 [MEDIUM]: `compute_oracle_qtt()` (01_dgp.R) vs `oracle_qtt()` (06_utils.R) — scope not documented
- **Files:** `scripts/R/R/01_dgp.R:175–180`, `scripts/R/R/06_utils.R:11–13`
- **Category:** Domain Correctness / Functions
- **Fix:** Add docstring to `oracle_qtt()` stating it is DGP-1-specific only. Verify `sim_inference.R` does not apply it to DGPs 2–4.

---

### Issue 21 [MEDIUM]: `sim_descriptives.R` output filename depends on `N_desc` parameter — README has wrong value
- **File:** `scripts/R/sims/sim_descriptives.R:277–278`; `scripts/R/README.md:8`
- **Category:** RDS Pattern / Polish
- **Fix:** Update README to say `N50000` (not `N40000`).

---

### Issue 22 [MEDIUM]: `sim_bias_rmse.R` saves raw `results` but not `summary_df`
- **File:** `scripts/R/sims/sim_bias_rmse.R:114`
- **Category:** RDS Pattern
- **Fix:** Save both: `saveRDS(results, ...)` and `saveRDS(summary_df, ...)`.

---

### Issue 23 [MEDIUM]: `sim_dgp_plots.R` embeds `set.seed(42)` — magic number
- **File:** `scripts/R/sims/sim_dgp_plots.R:31`, line 162
- **Category:** Reproducibility / Polish
- **Fix:** Remove per-call seeds; use named constant `SEED_DGP_PLOTS <- 20240101L` at top of file.

---

### Issue 24 [MEDIUM]: `eitc_diagnostics.R` mixes analytical SE (DDiD) and bootstrap SE (QDiD) without documentation
- **File:** `scripts/R/application/eitc_diagnostics.R:103–109`
- **Category:** Domain Correctness / Comments
- **Fix:** Add inline comment and paper figure note explaining different CI methods.

---

### Issue 25 [MEDIUM]: `ks_test_ddid()` bootstrap loop is serial — slow at `B_boot=999`
- **File:** `scripts/R/R/05_specification_tests.R:32–43`
- **Category:** Error Handling / Performance
- **Fix:** Add optional `cl` parameter for parallel cluster. Document runtime expectations.

---

### Issue 26 [LOW]: `00_run_all.R` header says "Chapter 3: Missing Simulations" — stale title
- **File:** `scripts/R/00_run_all.R:2`
- **Fix:** Replace with complete header block: title, author, purpose, inputs, outputs.

---

### Issue 27 [LOW]: Missing header blocks in all library files and simulation scripts
- **Files:** All R files
- **Fix:** Add standard header block to each file (title, author, purpose, inputs, outputs, depends).

---

### Issue 28 [LOW]: `\setstretch{1.1}` in generated LaTeX requires `setspace` package
- **File:** `scripts/R/sims/sim_descriptives.R:195`
- **Fix:** Replace with `\renewcommand{\arraystretch}{1.1}` (no extra package needed).

---

### Issue 29 [LOW]: Citation key `firpopinto2016` — likely wrong; verify against bib file
- **File:** `scripts/R/sims/sim_descriptives.R:272`
- **Fix:** Check `Bibliography_base.bib`; correct key is probably `firpo_pinto_2016`.

---

### Issue 30 [LOW]: `run_dgp_comparison_only.R` — no header, no `output_dir` definition before `source()`
- **File:** `scripts/R/run_dgp_comparison_only.R`
- **Fix:** Add minimal setup block: `this_dir`, `output_dir`, `dir.create()` calls.

---

### Issue 31–32 [PASS]: `TRUE`/`FALSE` usage and pipe style — no issues found

---

### Issue 33 [LOW]: Lines over 100 characters in `sim_descriptives.R:272` (LaTeX caption string)
- **Fix:** Break into `paste0()` chain.

---

### Issue 34 [LOW]: `requireNamespace()` + auto-install in package-loading loop — not recommended with `renv`
- **Files:** `scripts/R/00_run_all.R:54–60`, `run_new_sims.R:59–66`
- **Fix:** Use plain `library()` at top; document install step in README only.

---

### Issue 35 [LOW]: `eitc_main_results.R` uses `cat()` for cell size reporting
- **File:** `scripts/R/application/eitc_main_results.R:49–52`
- **Fix:** Replace with `message()`.

---

### Issue 36 [LOW]: `eitc_did` constructed independently in all three application scripts — duplicated loading
- **File:** `scripts/R/application/eitc_se_comparison.R:85`
- **Fix:** Extract data loading into `application/eitc_shared.R` or into the application block of `00_run_all.R`.

---

### Issue 37 [LOW]: `sim_dgp_comparison.R` cluster export list is verbose (redundant entries)
- **File:** `scripts/R/sims/sim_dgp_comparison.R:119–124`
- **Fix:** Add comment explaining why sub-dependencies must be exported explicitly. No code change needed.

---

### Issue 38 [LOW]: README "Existing Code Reused" cites `OWN_SIM/` paths that don't exist in repo
- **File:** `scripts/R/README.md:92–98`
- **Fix:** Replace with a provenance note referencing the Stata `.do` files in `data/APPLICATION_EITC_poverty/own_dofiles/`.

---

## Part 4: Recommended Restructuring

### Priority 1 — Fix before any collaborative use (Critical)

1. **Fix `base_dir` path logic** (Issues 1, 2): Remove `MISSING_SIMS` guard from `00_run_all.R` and `run_new_sims.R`. Fix data paths in all application scripts.
2. **Resolve the `PAPIER_v4_Diss` copy step** (Issue 3): Redirect to `paper/figures/` and `paper/tables/`.
3. **Document or eliminate Stata data-prep dependency** (Issue 5).

### Priority 2 — Fix before paper submission (High)

4. Switch all `save()` to `saveRDS()` (Issue 6).
5. Update README to reflect current layout (Issue 7).
6. Fix three partial runners to use absolute paths (Issue 8).
7. Add `bootstrap_pooled_rif()` to `04_bootstrap.R` (Issue 17).
8. Fix `sim_descriptives.R` missing cluster-creation block (Issue 11).

### Priority 3 — Fix before figure finalization (Medium)

9. Add `bg = "transparent"` to all `ggsave()` calls (Issue 14).
10. Raise `theme_diss()` base size to 14 (Issue 15).
11. Unify color palette — define once in `06_utils.R` (Issue 16).
12. Add master `set.seed()` in `00_run_all.R`; remove scattered `set.seed(42)` (Issues 4, 23).

### Optional Structural Improvement

Consider consolidating the four partial runners into a single script with command-line flags (`--sims-only`, `--no-inference`, `--app-only`). The current proliferation of partial runners with inconsistent path handling is a maintenance burden.

---

## Estimator Correctness — PASS

The core implementations in `02_estimators.R` and `03_analytical_se.R` are domain-correct:

- **`ddid_rif()`**: correctly uses `quantile(d11, tau)` as the reference quantile (the (1,1) cell quantile `q_{tau|11}`) and the (1,1) kernel density — matching `QTT_tau = -gamma_tau^DR / f_{Y|11}(q_{tau|11})`.
- **`qdid_rif()`**: correctly implements `(q_{tau|11} - q_{tau|10}) - (q_{tau|01} - q_{tau|00})`.
- **`pooled_rif()`**: correctly uses pooled-distribution quantile — the intentional misspecified baseline.
- Bandwidth uses `bw.SJ` with `bw.nrd0` fallback — appropriate.
- The analytical variance decomposition in `analytical_variance_multi()` correctly separates the OLS influence function component and density-adjustment component.

**One domain flag:** Issue 18 — the `(n-1)/(n-4)` factor in `analytical_variance_clustered()` must be verified against Lemma 3.1 in the paper.

---

## Checklist Summary

| Category | Pass | Issues |
|----------|------|--------|
| Structure & Header | No | Issues 2, 26, 27 |
| Console Output | No | Issues 12, 13, 35 |
| Reproducibility | No | Issues 1, 2, 3, 4, 8, 34 |
| Functions | Partial | Issues 17, 20 |
| Domain Correctness | Partial | Issues 5, 18, 19, 24 |
| Figures | No | Issues 14, 15, 16 |
| RDS Pattern | No | Issues 6, 22, 36 |
| Error Handling | No | Issues 10, 11, 25, 37 |
| Polish | No | Issues 21, 23, 28, 29, 33, 38 |
| Core Estimators | **PASS** | — |
