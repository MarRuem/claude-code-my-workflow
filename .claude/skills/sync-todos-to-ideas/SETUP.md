# Setup Guide: sync-todos-to-ideas Skill

## Quick Start

The skill is now ready to use. Choose your preferred workflow:

### Option 1: Manual Sync (On-Demand)

After running `/end-of-day` to capture TODOs, run:

```
Sync the TODOs from the session handoff to the ideas backlog.
```

Or simply invoke:
```
/sync-todos-to-ideas
```

**When to use:** After each `/end-of-day` when you want to immediately update the backlog.

### Option 2: Automatic Sync with Scheduled Task

Set up an automatic sync that runs shortly after `/end-of-day`:

```
/schedule create post-end-of-day-sync --fire-at <time> --prompt "Sync the TODOs from the session handoff to the ideas backlog."
```

**When to use:** If you want automatic synchronization without manual steps.

### Option 3: Batch Sync (End of Week)

Create a weekly task that syncs all accumulated TODOs:

```
/schedule create weekly-idea-sync --cron "0 18 * * 5" --prompt "Sync the TODOs from the session handoff to the ideas backlog."
```

This runs every Friday at 6 PM.

---

## How It Works

### Input Files

1. **Session Handoff** (read-only)
   - Location: `C:\Users\Marian\.claude\projects\G--Meine-Ablage-0-Dissertation-projekte-backup-3-NEW-PROJECTS-2-RIF-DiD\memory\project_session_handoff.md`
   - Contains: TODOs and Open Decisions captured from `/end-of-day`
   - Format:
     ```markdown
     ## TODO
     - **Issue description** — ... Exploration 001 reference ...

     ## Open Decisions
     - **Decision name** — description
     ```

2. **Ideas Backlog** (read-write)
   - Location: `explorations/IDEAS_BACKLOG.md`
   - Modified in-place with synced blockers and decisions

### Matching Logic

The skill finds which ideas are affected by looking for explicit references:
- `Exploration 001` matches `IDEA-A`
- `Exploration 002` matches `IDEA-C`
- Direct `IDEA-B` references match `IDEA-B`
- A single TODO can match multiple ideas

### Merge Logic

When a blocker already exists:
- **Match by:** Issue number + title slug
- **Update:** Only changed lines
- **Preserve:** Everything else (formatting, other blockers, etc.)
- **Resolved items:** Marked as `[RESOLVED — date]` (not deleted)

### Output

After sync, you'll see:
1. Updated `explorations/IDEAS_BACKLOG.md` with:
   - New "Blockers" section (if none existed)
   - Merged blockers (updated only where needed)
   - "Open Decisions" subsection (if any)
   - Status updated to "Blocked" (if blockers present)

2. Summary report showing:
   - How many ideas were affected
   - Which blockers were added/updated/resolved
   - How many open decisions were synced

---

## Testing the Skill

To verify the skill works before automating:

```
Sync the TODOs from the session handoff to the ideas backlog.
```

Expected behavior:
- ✅ No errors in output
- ✅ `explorations/IDEAS_BACKLOG.md` is modified
- ✅ Summary report clearly states what changed
- ✅ Valid markdown syntax in updated file

---

## Troubleshooting

**Issue: "No ideas matched"**
- Check that TODOs include explicit references (e.g., "Exploration 001")
- Verify those ideas actually exist in IDEAS_BACKLOG.md
- Confirm spelling matches exactly

**Issue: "Blockers not updated"**
- Ensure the blocker title contains both issue number AND descriptive slug
- Check that at least one exists in the current IDEAS_BACKLOG.md
- Verify the handoff TODO references the correct idea

**Issue: "Invalid markdown"**
- The skill will report syntax errors in the summary
- Most common: unbalanced `**` or `[]` in descriptions
- Review and re-run the skill to fix

---

## Reverting Changes

If the sync produced unwanted changes:

```bash
git checkout explorations/IDEAS_BACKLOG.md
```

Then fix the handoff and re-run the skill:
```
Sync the TODOs from the session handoff to the ideas backlog.
```

---

## Integration with Workflow

### Recommended Workflow

1. **End of session:** Run `/end-of-day` to capture TODOs
2. **Immediately after:** Run `/sync-todos-to-ideas` to update backlog
3. **Review:** Check that blockers and decisions look correct in IDEAS_BACKLOG.md
4. **Commit:** Run `/commit "chore: sync TODOs to ideas backlog"`

### For Recurring Automation

If you want automatic sync without manual invocation:

```
/schedule create post-end-of-day-sync --fire-at "5 minutes after /end-of-day" --prompt "Sync the TODOs from the session handoff to the ideas backlog."
```

---

## FAQ

**Q: Does the skill edit the handoff file?**
A: No, it only reads from it. The handoff remains unchanged.

**Q: Can I run the skill multiple times?**
A: Yes, it's idempotent. Running it multiple times on the same handoff produces the same result.

**Q: What if I want to remove a blocker from an idea?**
A: Delete it manually from IDEAS_BACKLOG.md. On the next sync, if it's not in the handoff, the skill will mark it as `[RESOLVED]`.

**Q: Does the skill handle merge conflicts?**
A: No. If IDEAS_BACKLOG.md has uncommitted changes, commit or revert them first, then run the sync.

