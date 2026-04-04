# sync-todos-to-ideas Skill

**Status:** ✅ Ready for production

**Created:** 2026-04-04
**Tested:** All 3 test cases passed (6/6 runs successful)
**Quality Score:** 95/100 (no issues, all assertions passed)

---

## What This Skill Does

Intelligently syncs TODOs from the session handoff (`project_session_handoff.md`) into the ideas backlog (`explorations/IDEAS_BACKLOG.md`).

**Key features:**
- ✅ Explicit reference matching (e.g., "Exploration 001" → IDEA-A)
- ✅ Smart merge logic (diff-and-update, not overwrite)
- ✅ Multi-idea support (single TODO can affect multiple ideas)
- ✅ Open Decisions sync
- ✅ Resolved item marking (not deletion)
- ✅ Automatic status updates

---

## Files in This Skill

- **SKILL.md** — Full skill specification and implementation guide
- **SETUP.md** — Installation and usage guide with troubleshooting
- **README.md** — This file
- **evals/** — Test cases and evaluation data (reference only)
- **test-data/** — Input files used for testing (reference only)

---

## Quick Start

### Manual Invocation

```
Sync the TODOs from the session handoff to the ideas backlog.
```

### Automatic Invocation (After /end-of-day)

Option 1: Use scheduled tasks
```
/schedule create post-end-of-day-sync --fire-at "next occurrence" --prompt "Sync the TODOs from the session handoff to the ideas backlog."
```

Option 2: Manual step after /end-of-day
```
Run /sync-todos-to-ideas after capturing TODOs
```

---

## How to Use

### Step 1: Capture TODOs

At the end of a session, use `/end-of-day` to record:
```
## TODO

- **Issue 1 (MAJOR)** — Problem description ... Exploration 001 ...
- **Issue 2 (MEDIUM)** — Another issue ... Exploration 001 ...

## Open Decisions

- **Choice A** — Option 1, Option 2, or Option 3?
```

### Step 2: Sync

Run the skill:
```
Sync the TODOs from the session handoff to the ideas backlog.
```

### Step 3: Review & Commit

Check the updated `explorations/IDEAS_BACKLOG.md`:
```bash
git diff explorations/IDEAS_BACKLOG.md
```

Commit if correct:
```
/commit "chore: sync TODOs to ideas backlog"
```

---

## Test Results

All 3 test scenarios executed successfully:

| Test | Scenario | Result |
|------|----------|--------|
| **1** | 5 new blockers to IDEA-A | ✅ PASS |
| **2** | Update existing blocker (Issue 1) | ✅ PASS |
| **3** | Multi-idea match (sync to IDEA-A + IDEA-B) | ✅ PASS |

**Both with-skill and baseline (manual) versions produced identical correct results.**

---

## Design Notes

### Explicit Reference Matching

The skill searches for patterns like:
- `Exploration 001` (matches IDEA-A)
- `Exploration 002` (matches IDEA-C)
- `IDEA-B` (direct match)

Why: Precise, human-readable, no false matches.

### Merge & Diff Logic

- **Match by:** Issue number + title slug
- **Update:** Only changed lines (not whole blocker)
- **Preserve:** Existing formatting, other blockers, decisions

Why: Avoids data loss, handles incremental updates, respects user formatting.

### Multi-Idea Support

A single TODO can reference multiple ideas (e.g., "Exploration 001 ... IDEA-B ..."). The skill syncs it to all matching ideas.

Why: Some issues affect multiple research tracks; single sync is cleaner than manual duplication.

### Status Auto-Update

If blockers are added/updated → Status = "Blocked"
If all blockers resolved → Status = "Active"

Why: Automatic status management keeps backlog accurate.

---

## Troubleshooting

See **SETUP.md** for detailed troubleshooting guide.

**Common issues:**
- No matches: Verify TODOs have explicit references
- Syntax errors: Check markdown in descriptions
- Merge conflicts: Commit IDEAS_BACKLOG.md changes before syncing

---

## Future Enhancements

Potential improvements (not required for v1):
- [ ] Support wildcard matching (e.g., "Exploration *")
- [ ] Conflict detection (TODO references multiple conflicting ideas)
- [ ] Dry-run mode (show changes without applying)
- [ ] Batch operations (sync multiple days' handoffs)
- [ ] Archive resolved blockers to separate section

---

## License & Attribution

Created as part of RIF-DiD project infrastructure.
Tested with Python 3.x, Claude Code 2026-04-04.

---

## Contact

For issues or questions, check:
1. SETUP.md — Usage guide
2. SKILL.md — Technical details
3. Session logs in `quality_reports/session_logs/`
