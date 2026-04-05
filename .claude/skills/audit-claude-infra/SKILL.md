---
name: audit-claude-infra
description: |
  Measure-then-optimize audit of .claude/ infrastructure (rules, skills, agents, hooks).
  Use when: context feels bloated, session startup is slow, you suspect dead rules
  are loading, or after porting infrastructure from another project.
  Profiles actual context cost before recommending cuts.
author: RIF-DiD project
version: 1.0.0
---

# Audit Claude Infrastructure

## Problem

Claude Code infrastructure (rules, skills, agents, hooks) accumulates over time —
especially when ported from a template project. Without measurement, cleanup is
guesswork. Rules are the critical target because they load into context automatically;
skills and agents have zero cost when not invoked.

## Context / Trigger Conditions

- Project was bootstrapped from a template with different scope
- Many rules exist but current work only touches a subset of file paths
- Session context feels crowded or auto-compact triggers early
- Hooks may be silently failing (e.g., missing `jq` on Windows)
- Stale plans or orphan files accumulating

## Solution

### Step 1: Measure Rules (highest impact)

For every file in `.claude/rules/`:
- Line count and word count
- Whether it has path-scoping (`paths:` in frontmatter)
- Whether those paths contain any files in the current project
- Classify: **active** (fires and useful), **dormant** (scoped to empty dirs), **dead** (fires but irrelevant)

Key insight: **path-scoped rules to empty directories cost nothing.** Unscoped rules load every session regardless.

### Step 2: Measure Skills & Agents (low impact)

For every skill in `.claude/skills/` and agent in `.claude/agents/`:
- Line count and word count
- Check git log / session logs for evidence of actual use

Key insight: **skills and agents are just menu entries — zero context cost until invoked.** Don't optimize them unless they're > 200 lines (bloated when invoked).

### Step 3: Measure Hooks (reliability)

For every hook in `.claude/hooks/`:
- Check if registered in `.claude/settings.json` (unregistered = dormant, never fires)
- Check for external dependencies (`jq`, `notify-send`, OS-specific commands)
- Verify dependencies are available: `command -v jq`, `which notify-send`, etc.
- Classify: **working**, **silently failing**, **dormant**

Key insight: **shell hooks depending on `jq` silently fail if jq is not installed.** Use `grep -oP` fallback for JSON field extraction.

### Step 4: Prioritize by Measured Impact

| Priority | Target | Why |
|----------|--------|-----|
| High | Unscoped rules that never apply | Load every session, waste context |
| High | Broken hooks | False safety — worse than no hook |
| Medium | Redundant/overlapping rules | Merge to reduce count |
| Medium | Oversized skills (> 200 lines) | Bloated when invoked |
| Low | Dormant path-scoped rules | Zero cost, leave alone |
| None | Unused skills/agents | Zero cost, menu entries only |

### Step 5: Act on Measurements

- **Dead unscoped rules:** delete
- **Multiple rules for same domain (e.g., slides):** consolidate into one path-scoped file
- **Broken hooks:** add fallbacks for missing dependencies, or disable
- **Dormant hooks (not in settings.json):** delete the file
- **Oversized skills:** trim examples and prose, keep core logic
- **Stale plans:** archive to `plans/archive/`

## Verification

After cleanup:
1. `ls .claude/rules/` — confirm expected count
2. `wc -l .claude/rules/*.md` — no file > 200 lines
3. Start a fresh session — verify no rule loading errors
4. Test a hook-protected operation — verify hooks fire correctly

## Key Non-Obvious Findings (from 2026-04-05 audit)

1. **Rules are the bottleneck, not skills/agents.** Skills/agents = menu entries (zero cost). Rules = auto-loaded context. Optimize rules first.
2. **Path-scoped rules to empty directories are free.** Don't delete slide rules if slides are planned — just consolidate and scope them.
3. **`jq` is not installed by default on Windows.** All shell hooks using `jq` were silently failing. Use `grep -oP '"field"\s*:\s*"\K[^"]+'` as fallback.
4. **Unregistered hooks are dead.** Files in `.claude/hooks/` that aren't in `settings.json` never fire.
5. **Consolidation > deletion for future-planned features.** Merging 4 slide rules into 1 path-scoped file preserves all knowledge at zero current cost.
