---
name: sync-todos-to-ideas
description: >
  Intelligently sync TODOs from the session handoff into the ideas backlog.
  Maps each TODO to its corresponding idea by explicit reference (e.g., Exploration 001, IDEA-B),
  then merges blockers with smart diff-and-update logic, marks resolved items, and syncs open decisions.
  Use this skill after formulating new TODOs in /end-of-day, or manually whenever you want
  to keep the ideas backlog in sync with active work. Handles multiple-idea matches automatically.
compatibility: >
  Requires file access (Read/Edit/Write tools).
  Works with `project_session_handoff.md` and `explorations/IDEAS_BACKLOG.md`.
---

## Overview

The session handoff captures **immediate blockers** — fixes, decisions, open questions formulated during a session. This skill syncs those blockers into the ideas backlog, where they become **prerequisites** for the ideas that depend on them.

### Why This Matters

Without sync, the backlog and handoff drift. You document TODOs in the handoff, but the ideas list still says "Starting point: Exploration 001" without mentioning the 5 issues blocking it. This skill bridges that gap.

### How It Works

1. Parse the handoff for TODOs and Open Decisions
2. For each item, search for explicit references (e.g., "Exploration 001", "IDEA-A", "IDEA-B")
3. Find all matching ideas
4. For each match:
   - **Merge blockers**: diff against existing "Blockers" section; update only changed lines
   - **Mark resolved**: TODOs that are gone from the handoff but exist in the idea → mark as "resolved" with timestamp
   - **Sync open decisions**: add to an "Open Decisions" subsection
   - **Update status**: if blockers were added/updated, set Status to "Blocked"
5. Write the updated backlog and produce a summary report

---

## Instructions

### Invoke the Skill

**Manual invocation (on-demand sync):**
```
Sync the TODOs from the session handoff to the ideas backlog.
```

**Expected output:**
- Updated `explorations/IDEAS_BACKLOG.md` with merged blockers and open decisions
- Summary report: which ideas were updated, which items were marked resolved, which new blockers were added

**Automatic invocation (after /end-of-day):**
The skill will be triggered automatically when `/end-of-day` captures new TODOs. No manual step needed (once hook is configured).

---

## Implementation Details

### File Locations (Read-only)

- **Handoff:** `C:\Users\Marian\.claude\projects\G--Meine-Ablage-0-Dissertation-projekte-backup-3-NEW-PROJECTS-2-RIF-DiD\memory\project_session_handoff.md`
- **Ideas backlog:** `explorations/IDEAS_BACKLOG.md` (relative to project root)

The skill reads both files, produces an updated backlog, and reports what changed.

### Blocker Matching & Merging

#### Explicit References

The skill searches for these patterns in TODO and idea text to link them:

- `Exploration 001` → IDEA-A (if IDEA-A mentions "Exploration 001")
- `Exploration 002` → IDEA-C
- `IDEA-B` → IDEA-B (direct name match)
- Any other exploration or idea reference

A TODO can match **multiple ideas** if it references more than one exploration/idea.

#### Merge Logic (Diff & Update)

When a blocker already exists in the idea:

**Match criteria:**
- Issue number (e.g., "Issue 1")
- Title slug (e.g., "convergence-rate" extracted from "Convergence rate derivation")

**If matched (update):**
- Compare the old description vs. new description line-by-line
- Update only the lines that changed
- Preserve formatting and structure
- Report: "Issue 1 description updated"

**If not matched (new blocker):**
- Insert at the end of the Blockers section
- Format: numbered list with priority tag (MAJOR/MEDIUM/MINOR)
- Report: "Issue N added (PRIORITY)"

**If blocker is gone from handoff (resolved):**
- Mark with `[RESOLVED — YYYY-MM-DD]` in italics
- Example: `~~3. **Issue 3 (MINOR) — ...~~** [RESOLVED — 2026-04-05]`
- Keep in list for reference; future cleanups can remove if desired
- Report: "Issue 3 marked resolved"

### Status Update

If any blockers are added or updated:
```
**Status:** Blocked — Exploration 001 has open derivation fixes (see Blockers below)
```

If all blockers are resolved:
```
**Status:** Active
```

### Open Decisions Sync

The handoff may contain an "Open Decisions" section. The skill syncs these into affected ideas as a subsection:

```markdown
### Open Decisions

- **Remedy choice for Issue 1** — Three options: R1, R2, R3. R1 recommended; user should decide.
- **Literature scope** — Does the paper need full coverage or narrow focus?
```

If the idea already has an "Open Decisions" section, the skill merges:
- New decisions are added
- Existing decisions are checked; if the text changed, it's updated
- Decisions are preserved even if removed from handoff (historical record)

### Summary Report

After sync, the skill produces a human-readable summary:

```
=== SYNC COMPLETE ===

Ideas affected: 2 (IDEA-A, IDEA-B)
Blockers added: 3 total
  - IDEA-A: Issue 1, Issue 2 (2 new)
  - IDEA-B: Issue 1 (1 new, same as IDEA-A)
Blockers updated: 1
  - IDEA-A Issue 1 description: "Remove Slutsky argument. [NEW] Add justification for bootstrap."
Blockers marked resolved: 0
Open Decisions synced: 2
  - IDEA-A: Remedy choice for Issue 1
  - IDEA-B: Remedy choice for Issue 1

Next step: Review updated IDEAS_BACKLOG.md and commit if correct.
```

---

## Examples

### Example 1: Basic Sync (New Blockers)

**Input: Handoff**
```markdown
## TODO

- **Fix Issue 1 (MAJOR) — convergence rate** — ... Exploration 001 ...
- **Fix Issue 2 (MEDIUM) — bandwidth assumption** — ... Exploration 001 ...

## Open Decisions

- **Remedy choice for Issue 1** — R1 recommended.
```

**Input: IDEA-A Before**
```markdown
### IDEA-A: Validate asymptotic inference in practice

**Status:** Active
```

**Output: IDEA-A After**
```markdown
### IDEA-A: Validate asymptotic inference in practice

**Status:** Blocked — Exploration 001 has open derivation fixes (see Blockers below)

**Blockers:**

1. **Issue 1 (MAJOR) — Convergence rate** — ... [full description from handoff] ...

2. **Issue 2 (MEDIUM) — Bandwidth assumption** — ... [full description from handoff] ...

### Open Decisions

- **Remedy choice for Issue 1** — R1 recommended.
```

---

### Example 2: Merge & Diff Update

**Input: Handoff (Issue 1 description updated)**
```markdown
- **Fix Issue 1 (MAJOR) — convergence rate** — Step 3b uses incorrect Slutsky argument. Replace with test-inversion. The CI formula is correct; derivation path needs fixing. This is a CRITICAL FIX blocking simulation validation.
```

**Input: IDEA-A Before**
```markdown
1. **Issue 1 (MAJOR) — Convergence rate** — Step 3b uses incorrect Slutsky argument. Replace with test-inversion. The CI formula is correct; derivation path needs fixing.
```

**Output: IDEA-A After**
```markdown
1. **Issue 1 (MAJOR) — Convergence rate** — Step 3b uses incorrect Slutsky argument. Replace with test-inversion. The CI formula is correct; derivation path needs fixing. This is a CRITICAL FIX blocking simulation validation.
```

**Summary:** "Issue 1 description updated: Added severity note about critical fix."

---

### Example 3: Multiple-Idea Match

**Input: Handoff**
```markdown
- **Review Kim & Wooldridge (MEDIUM)** — ... Exploration 001 ... IDEA-B ...
```

**Input: IDEAS_BACKLOG**
- IDEA-A (mentions "Exploration 001")
- IDEA-B (mentioned directly)

**Output:**
- Both IDEA-A and IDEA-B get the blocker
- Both marked as "Blocked"
- Both get any open decisions

**Summary:** "1 blocker synced to 2 ideas (IDEA-A, IDEA-B)"

---

## FAQ

**Q: What if a TODO references an idea that doesn't exist?**
A: The skill reports it in the summary ("TODO 'X' did not match any idea"). You can manually add the idea or it will be ignored on next run.

**Q: Can a TODO map to multiple ideas?**
A: Yes. If a TODO mentions "Exploration 001" and "IDEA-B", it syncs to both.

**Q: What if I want to remove a blocker manually?**
A: Delete it from the idea. On next run, the skill will see it's gone from the handoff and mark it as resolved (but won't re-add it).

**Q: Does this tool edit the handoff?**
A: No. It only reads the handoff and writes the backlog. The handoff stays unchanged.

**Q: How does the skill handle "Resolved" items on subsequent syncs?**
A: Resolved items stay marked as resolved. If the TODO reappears in the handoff, it's unmarked and treated as a new blocker.

**Q: What if Open Decisions change?**
A: The skill diffs them like blockers. If the text changed, it updates. If it's gone from the handoff, it stays in the idea (as a decision that was raised but not formally addressed).

---

## Workflow Integration

### Step 1: Formulate TODOs in /end-of-day

At the end of a session, use `/end-of-day` to capture:
- Bugs and blockers
- Open decisions
- References to explorations/ideas that are affected

Example:
```
## TODO

- **Fix Issue 1 — convergence rate** — ... Exploration 001 ...

## Open Decisions

- **Remedy choice** — R1 vs R2 vs R3?
```

### Step 2: Sync (Manual or Auto)

**Manual (on-demand):**
```
Sync the TODOs from the session handoff to the ideas backlog.
```

**Automatic (after /end-of-day):**
Hook runs this skill automatically. No manual step.

### Step 3: Review and Commit

Check the updated IDEAS_BACKLOG.md for correctness:
```
/commit "chore: sync TODOs to ideas backlog"
```

---

## Success Criteria

The skill has succeeded when:

- ✅ All TODOs are matched to at least one idea (or you've confirmed they don't belong)
- ✅ Blockers are correctly merged (new ones added, changed ones updated)
- ✅ Resolved items are marked (not deleted)
- ✅ Status is "Blocked" for ideas with open blockers
- ✅ Open Decisions are synced and readable
- ✅ Summary report is clear and accurate
- ✅ IDEAS_BACKLOG.md is valid markdown (no syntax errors)
