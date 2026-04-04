---
name: end-of-day
description: |
  End-of-session wrap-up. Screens the conversation for unresolved items,
  saves them to the session handoff memory file so they are surfaced at
  the start of the next session.
  Invoke when user says "let's call it a day", "let's stop for today",
  "we're done for today", "that's enough for today", or similar.
author: RIF-DiD project
version: 2.0.0
allowed-tools: ["Read", "Write", "Edit", "Bash", "Glob"]
---

# /end-of-day — End-of-Session Wrap-Up

**Trigger phrases (invoke proactively when detected):**
- "let's call it a day"
- "let's stop for today"
- "we're done for today"
- "that's enough for today"
- "let's wrap up"
- "let's end here"

---

## What This Skill Does

Screens the current session for unresolved items and writes them to the
persistent session handoff memory file. At the start of the next session,
the `session-start` rule surfaces these items automatically.

---

## Workflow

### Step 0 — Commit Outstanding Changes

Before anything else, run the `/commit` skill to stage and commit any uncommitted work.
This ensures that code changes are preserved before we shift to bookkeeping.

- If there are no uncommitted changes, skip this step silently.
- If the commit fails (e.g., pre-commit hook), fix and retry once, then proceed regardless.

### Step 1 — Read the Existing Handoff File

Read the current handoff file (if it exists) to avoid duplicates:

```
C:\Users\Marian\.claude\projects\G--Meine-Ablage-0-Dissertation-projekte-backup-3-NEW-PROJECTS-2-RIF-DiD\memory\project_session_handoff.md
```

### Step 2 — Screen the Session

Scan the current conversation for items in these categories:

**Bugs** — Something identified as wrong but not yet fixed.
Examples: "the figure is wrong", "this produces an error", "there's a bug in..."

**Verify** — Code or derivation that needs checking against a reference.
Examples: "we need to verify X against Y", "check this formula"

**TODO** — Explicit next steps mentioned but not completed this session.
Examples: "we should do X next time", "remind me to...", "we still need to..."

**Idea** — Research ideas or extensions mentioned but not captured in IDEAS_BACKLOG.md.
(Note: if an idea was already saved to IDEAS_BACKLOG.md this session, skip it.)

**Decision** — Choices that were deferred or left open.
Examples: "we'll decide later", "not sure which option", "open question"

### Step 3 — Merge and Deduplicate

Compare newly found items against items already in the handoff file.
- Keep existing items that are still unresolved
- Add new items from this session
- Remove any items that were resolved this session

### Step 4 — Write the Updated Handoff File

Write to:
```
C:\Users\Marian\.claude\projects\G--Meine-Ablage-0-Dissertation-projekte-backup-3-NEW-PROJECTS-2-RIF-DiD\memory\project_session_handoff.md
```

Use this format:

```markdown
---
name: Session handoff — pending items
description: Open items to surface at the start of the next session
type: project
last_updated: YYYY-MM-DD
---

## Bugs

- **[short label]** — [one-line description]. Location: [file:line if known].

## Verify

- **[short label]** — [what to verify and against what reference].

## TODO

- **[short label]** — [what needs to be done].

## Ideas (not yet in backlog)

- **[short label]** — [brief description].

## Open Decisions

- **[short label]** — [what the decision is and what options were discussed].
```

Omit any section that has no items.

### Step 5 — Update the Paper Backlog

Read `paper/PAPER_PLAN.md` and update it to reflect this session's progress:

- Change task statuses (Planned → In progress → Done) if work was done on any task
- Check off completed sub-tasks within task descriptions
- Add completion dates to finished tasks
- Add any new tasks discovered during the session
- Update the "Last updated" date in the header

### Step 6 — Update the Exploration Backlog

Read `explorations/IDEAS_BACKLOG.md` and `explorations/VERSION_DESCR.md` and update:

- If a new research idea was discussed, add it to `IDEAS_BACKLOG.md` (with appropriate priority)
- If an exploration changed status, update `VERSION_DESCR.md`
- If a paper task revealed a dependency on an exploration, add cross-references in both directions
- If an idea was moved to an exploration, update the "Completed / Moved" table in `IDEAS_BACKLOG.md`

**Cross-referencing:** When a paper task (P-NN) and an exploration idea (IDEA-X or Exploration NNN) are related, both files should reference each other:
- In `PAPER_PLAN.md`: "Exploration link: IDEA-X" in the task header
- In `IDEAS_BACKLOG.md`: "Paper task: P-NN" in the idea description

### Step 7 — Ensure MEMORY.md Has the Handoff Entry

Check that `MEMORY.md` contains this line (add if missing):

```
- [Session handoff — pending items](project_session_handoff.md) — Open bugs, TODOs, and decisions to resume next session
```

It should appear **first** in the index so it is always visible.

### Step 8 — Report to User

Present a brief summary:

```
Session wrapped up. Saved X item(s) to handoff:

Bugs (N):     [labels]
Verify (N):   [labels]
TODO (N):     [labels]
Ideas (N):    [labels]
Decisions(N): [labels]

Paper backlog: [N tasks updated / no changes]
Exploration backlog: [N items updated / no changes]

These will be surfaced at the start of your next session.
```

---

## Notes

- The handoff file lives in the **memory directory**, not the repo — it is personal state, not committed.
- If there are zero open items, write an empty handoff file with a note "No open items from session YYYY-MM-DD." This is a signal to the session-start rule that wrap-up was done.
- Do NOT include items that were fully resolved this session.
