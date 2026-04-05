# Plan: Architecture Cleanup — Measure, Cut, Verify

**Status:** DRAFT
**Date:** 2026-04-05

---

## Context

The `.claude/` infrastructure was ported from a lecture-slide template project. The RIF-DiD project is a **research paper with R simulations** — no Beamer slides, no Quarto slides, no TikZ diagrams exist. The architecture carries significant dead weight from the template origin, and some rules load into every session without contributing value.

### Measurements

**Rules (loaded into context):**

| Rule | Words | Path-scoped? | Fires on current project? |
|------|-------|-------------|--------------------------|
| meta-governance.md | 1,215 | ❌ No | Always loads, never relevant to research work |
| plan-first-workflow.md | 410 | ❌ No | Useful, but duplicates CLAUDE.md |
| orchestrator-protocol.md | 181 | ❌ No | Superseded by orchestrator-research.md for R work |
| session-start.md | 140 | ❌ No | Useful |
| session-logging.md | 88 | ❌ No | Useful |
| beamer-quarto-sync.md | 302 | ✅ Slides/Quarto | Never fires (dirs empty) |
| tikz-visual-quality.md | 263 | ✅ Slides/Figures/*.tex | Never fires (no TikZ sources) |
| verification-protocol.md | 331 | ✅ Slides/Quarto/docs | Never fires |
| proofreading-protocol.md | 216 | ✅ Slides/Quarto/quality_reports | Fires only on quality_reports |
| single-source-of-truth.md | 318 | ✅ Figures/Quarto/Slides | Fires on Figures/ — marginally useful |
| knowledge-base-template.md | 183 | ✅ Slides/Quarto/scripts | Is an empty template, not a rule |
| quality-gates.md | 320 | ✅ Slides/Quarto/scripts | Fires on scripts — useful |
| no-pause-beamer.md | 46 | ✅ Slides/ | Never fires |

**Total words in rules that never fire or add no value: ~2,734** (meta-governance + 6 slide-only rules + knowledge-base-template + orchestrator-protocol)

**Skills usage (27 total):**
- 7 with evidence of use (26%): commit, deep-audit, end-of-day, review-derivation, r-script-migration, stale-reference-cleanup, sync-todos-to-ideas
- 20 with no evidence of use (74%)
- Of those 20: ~12 are slide-specific (create-lecture, deploy, extract-tikz, qa-quarto, slide-excellence, translate-to-quarto, visual-audit, pedagogy-review, proofread, devils-advocate, compile-latex, validate-bib)

**Agents usage (10 total):**
- 1 with evidence of use (10%): r-reviewer
- 9 with no evidence of use
- Of those 9: ~7 are slide-specific (beamer-translator, pedagogy-reviewer, proofreader, quarto-critic, quarto-fixer, slide-auditor, tikz-reviewer)

**Hooks (8 total):**
- 7 registered in settings.json, 1 dormant (post-end-of-day-sync.sh)
- 2 with Windows compatibility issues: notify.sh (high risk), protect-files.sh (medium — depends on jq)
- context-monitor.py (225 lines), pre-compact.py (216 lines), post-compact-restore.py (191 lines) — heavyweight Python hooks

**Dead files:**
- `.claude/WORKFLOW_QUICK_REF.md` — not a rule, not a skill, never auto-loaded
- `quality_reports/plans/` — 6 procedural-ID plans with unknown status
- `rules/knowledge-base-template.md` — empty template masquerading as a rule

---

## Plan

### Phase 1: Remove Dead Weight (high impact, zero risk)

**1.1 Delete rules that are never useful** (saves ~1,400 words of context)

| File | Action | Reason |
|------|--------|--------|
| `rules/meta-governance.md` | Delete | Template governance doc for repo forkers — irrelevant to research work. 1,215 words loaded every session. |
| `rules/knowledge-base-template.md` | Delete | Empty unfilled template, not a behavioral rule. 183 words of placeholder tables. |

**1.2 Consolidate slide-scoped rules into one dormant file** (saves ~850 words)

The following 4 rules are individually path-scoped to `Slides/` and `Quarto/` — directories that are currently empty but **will be populated** when presentation slides are built. Rather than deleting them, merge their content into a single consolidated rule file `rules/slide-workflow.md` that:
- Retains all path scoping (`Slides/**/*.tex`, `Quarto/**/*.qmd`, `Figures/**/*.tex`)
- Combines: beamer-quarto-sync, tikz-visual-quality, verification-protocol, no-pause-beamer
- Stays dormant (zero cost) until those paths have files
- Activates automatically when slide work begins

| File | Words | Destination |
|------|-------|-------------|
| `rules/beamer-quarto-sync.md` | 302 | → `rules/slide-workflow.md` |
| `rules/tikz-visual-quality.md` | 263 | → `rules/slide-workflow.md` |
| `rules/verification-protocol.md` | 331 | → `rules/slide-workflow.md` |
| `rules/no-pause-beamer.md` | 46 | → `rules/slide-workflow.md` |

Target: consolidate 4 files (~940 words) into 1 file (~300 words) — keep only the actionable rules, cut the explanatory prose.

**1.3 Delete dead file**
- Delete `.claude/WORKFLOW_QUICK_REF.md` — never loaded, duplicates CLAUDE.md + rules

**1.4 Archive stale plans**
- Move 6 procedural-ID plans to `quality_reports/plans/archive/`
- Keep only the 2 dated plans (2026-04-04, 2026-04-05)

### Phase 2: Merge Redundancies (medium impact, low risk)

**2.1 Merge orchestrator rules**
- Merge `rules/orchestrator-protocol.md` (full multi-agent loop, 181 words) and `rules/orchestrator-research.md` (simplified R loop, 180 words) into a single `rules/orchestrator-protocol.md`
- Structure: default section = the simple R/research loop (current daily work); subsection = full multi-agent loop (for when slide review agents are needed)
- Target: ~200 words total (from ~360)

**2.2 Slim down `rules/proofreading-protocol.md`**
- Currently scoped to Slides/Quarto/quality_reports — only the quality_reports path fires
- Rescope to `quality_reports/**` and `paper/**/*.tex` to match actual use

### Phase 3: Fix Broken Hooks (medium impact, medium risk)

**3.1 Fix `notify.sh`**
- Add Windows detection: use PowerShell `New-BurntToastNotification` or just `echo` to stderr
- Or: disable on Windows by exiting early if `uname` returns MINGW/MSYS

**3.2 Fix `protect-files.sh`**
- Verify `jq` is available; add fallback or graceful exit if missing

**3.3 Remove dormant hook file**
- Delete `hooks/post-end-of-day-sync.sh` — not registered in settings.json, never fires

### Phase 4: Trim Oversized Skills (low impact, low risk)

**4.1 `sync-todos-to-ideas` (306 lines → target ~100)**
- Cut example-heavy padding, keep the core matching logic

**4.2 `end-of-day` (176 lines → target ~100)**
- Trim verbose instruction sections

### Phase 5: Do NOT Touch (leave as-is)

| Item | Why |
|------|-----|
| 12 slide-specific skills | Zero cost when not invoked; ready when slides are built |
| 9 slide-specific agents | Same — dormant, no context cost |
| New `rules/slide-workflow.md` | Consolidated from Phase 1.2; path-scoped to Slides/Quarto, dormant until populated |
| Python hooks (context-monitor, pre-compact, post-compact-restore) | Working correctly on Windows per measurement |
| `rules/r-code-conventions.md` | Path-scoped, fires on R work, actively useful |
| `rules/exploration-*.md` | Path-scoped, fires on explorations/, actively useful |
| `rules/replication-protocol.md` | Path-scoped to R files, useful for simulation work |
| `rules/pdf-processing.md` | Path-scoped to master_supporting_docs/, useful |

**Rationale:** Skills and agents have zero context cost when not invoked — they're just file names in a menu. Rules load into context on every matching path. The optimization target is **rules**, not skills/agents. Slide infrastructure is preserved (consolidated, not deleted) because Beamer slides and TikZ diagrams are planned future work.

---

## Expected Impact

| Metric | Before | After | Delta |
|--------|--------|-------|-------|
| Rules loading (worst case, all paths) | ~5,100 words / 19 files | ~3,000 words / 13 files | -41% words, -32% files |
| Rules loading (typical R session) | ~2,800 words | ~1,400 words | -50% |
| Slide rules | 4 files, ~940 words | 1 file, ~300 words | Consolidated, dormant |
| Dead/broken hooks | 2-3 | 0 | Clean |
| Stale plan files | 6 | 0 (archived) | Clean |
| Orphan files | 2 | 0 | Clean |

---

## Verification

After each phase:
1. `git diff --stat` to confirm only intended files changed
2. Start a fresh Claude Code session to verify no rules errors
3. Check that remaining rules still load correctly on R file paths
4. Run `/end-of-day` to verify skill still works after trim

---

## What This Plan Does NOT Do

- Does not remove any skills or agents (zero context cost when dormant)
- Does not restructure CLAUDE.md (separate task)
- Does not add new infrastructure
- Does not change hook behavior, only fixes broken hooks
