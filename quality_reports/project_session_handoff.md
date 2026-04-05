---
name: Session handoff — pending items
description: Open items to surface at the start of the next session
type: project
last_updated: 2026-04-05
---

## Completed Today (2026-04-05)

- **[Exp-003] Phase 1 — Fix simulations** — All 3 bugs resolved. Bug 1 = expected behavior (weights near-trivial under K&W DGP). Bug 2 = robustness hardened (maxit=300, convergence checks, omega clipping). Bug 3 = figure styling matches production. Script runs clean, n_valid=1000 for all cells.

## TODO — Path to "Thought Through" for Exploration 003

- [ ] **[Exp-003] Re-run MC with expanded τ grid** — User expanded taus to 14 quantiles (0.01–0.95). Existing `output/sim_results.rds` is from 3-tau run and needs to be regenerated.

### Phase 2 — Close analytical gaps
- [ ] Verify DGP table (comparison_notes.md Part 3.4) against 01_dgp.R numerically in R
- [ ] Formalize approximation error bound (Part 2.3) as stated Proposition in tex
- [ ] Work out DGP 1 Radon-Nikodym condition more carefully

### Phase 3 — Draft and review
- [ ] Draft positioning paragraph for P-01/P-02
- [ ] Run constructive review of tex/comparison_detailed.tex (like Exploration 001)

## Previous TODOs (still open)

- **[Exp-001] Fix Issue 1 (MAJOR) — convergence rate** — Rewrite Step 3b. Replace incorrect Slutsky argument with test-inversion justification (Remedy R1). See red annotation and `inference_derivation.md`.
- **[Exp-001] Fix Issue 2 (MEDIUM) — bandwidth assumption** — Strengthen Assumption 4: add undersmoothing nh^5 -> 0 and bounded f''.
- **[Exp-001] Fix Issue 4 (MEDIUM) — counterfactual density** — Clarify f_{Y|11} vs f_{Y^0|11} in Proposition 3.4.
- **[Exp-001] Address Issue 5 (MEDIUM) — pointwise inference** — Add paragraph noting pointwise-only; cite Chernozhukov et al. (2013).
- **[Exp-001] Fix Issue 3 (MINOR) — iid assumption** — Flag iid as restrictive for panel DiD.

## Open Decisions

- **[Exp-001] Remedy choice for Issue 1** — Three options: R1 (test-inversion, recommended), R2 (FFL sqrt(Nh) route), R3 (bootstrap as primary). Decision needed before implementing.
- **[Exp-003] DGP 3 DDID compliance** — Analytical argument in comparison_notes.md Part 3.3 is inconclusive for LogN marginal. Verify numerically.
