---
name: end-of-day
description: |
  End-of-session wrap-up. Screens the conversation for unresolved items,
  saves them to the session handoff memory file so they are surfaced at
  the start of the next session.
author: RIF-DiD project
version: 2.1.0
allowed-tools: ["Read", "Write", "Edit", "Bash", "Glob"]
---

# /end-of-day — End-of-Session Wrap-Up

## Workflow

### Step 0 — Commit Outstanding Changes

Run `/commit` to stage and commit any uncommitted work. Skip silently if nothing to commit.

### Step 1 — Read the Existing Handoff File

```
C:\Users\Marian\.claude\projects\G--Meine-Ablage-0-Dissertation-projekte-backup-3-NEW-PROJECTS-2-RIF-DiD\memory\project_session_handoff.md
```

### Step 2 — Screen the Session

Scan the conversation for:

- **Bugs** — identified but not fixed
- **Verify** — code/derivation needing checking
- **TODO** — explicit next steps not completed
- **Idea** — research ideas not yet in IDEAS_BACKLOG.md
- **Decision** — choices deferred or left open

### Step 3 — Merge and Deduplicate

Compare against existing handoff: keep unresolved, add new, remove resolved.

### Step 4 — Write the Updated Handoff File

Use frontmatter format with sections: Bugs, Verify, TODO, Ideas, Open Decisions. Omit empty sections.

### Step 5 — Update Backlogs

- **Paper:** Update `paper/PAPER_PLAN.md` task statuses, check off sub-tasks, add completion dates
- **Exploration:** Update `explorations/IDEAS_BACKLOG.md` and `explorations/VERSION_DESCR.md` with new ideas, status changes, cross-references

Cross-reference: paper tasks (P-NN) ↔ exploration ideas (IDEA-X / Exploration NNN) in both files.

### Step 6 — Ensure MEMORY.md Index

Verify MEMORY.md contains the handoff entry (add if missing, keep it first).

### Step 7 — Report

```
Session wrapped up. Saved X item(s) to handoff:
Bugs (N):      [labels]
Verify (N):    [labels]
TODO (N):      [labels]
Ideas (N):     [labels]
Decisions (N): [labels]
Paper backlog: [N tasks updated / no changes]
Exploration backlog: [N items updated / no changes]
```

## Notes

- Handoff lives in memory directory (personal state, not committed)
- Zero items → write "No open items from session YYYY-MM-DD."
- Do NOT include items fully resolved this session
