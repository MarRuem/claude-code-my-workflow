---
name: sync-todos-to-ideas
description: >
  Sync TODOs from the session handoff into the ideas backlog.
  Maps each TODO to its corresponding idea by explicit reference (e.g., Exploration 001, IDEA-B),
  merges blockers, marks resolved items, and syncs open decisions.
compatibility: >
  Requires Read/Edit/Write tools.
  Works with `project_session_handoff.md` and `explorations/IDEAS_BACKLOG.md`.
---

## Overview

Syncs immediate blockers from the session handoff into the ideas backlog as prerequisites.

## Instructions

### File Locations

- **Handoff:** `C:\Users\Marian\.claude\projects\G--Meine-Ablage-0-Dissertation-projekte-backup-3-NEW-PROJECTS-2-RIF-DiD\memory\project_session_handoff.md`
- **Ideas backlog:** `explorations/IDEAS_BACKLOG.md` (relative to project root)

### Steps

1. Parse handoff for TODOs and Open Decisions
2. For each item, find explicit references (`Exploration 001`, `IDEA-A`, etc.) and match to ideas
3. For each matched idea:
   - **New blocker:** append to Blockers section with priority tag (MAJOR/MEDIUM/MINOR)
   - **Existing blocker:** diff descriptions, update only changed lines
   - **Gone from handoff:** mark `[RESOLVED — YYYY-MM-DD]` (keep for reference)
   - **Open decisions:** merge into Open Decisions subsection
   - **Status:** set to "Blocked" if open blockers exist; "Active" if all resolved
4. A TODO can match multiple ideas if it references more than one
5. Produce summary report

### Matching Criteria

- Issue number (e.g., "Issue 1")
- Title slug (e.g., "convergence-rate")
- Exploration number or IDEA identifier

### Summary Report Format

```
=== SYNC COMPLETE ===
Ideas affected: N (IDEA-A, IDEA-B)
Blockers added: N | Blockers updated: N | Blockers resolved: N
Open Decisions synced: N
Unmatched TODOs: [list or "none"]
```

### Rules

- The skill reads the handoff and writes only the backlog. Handoff stays unchanged.
- Resolved items stay marked; if a TODO reappears, unmark and treat as new.
- Open decisions persist in ideas even if removed from handoff.
