# Session Start: Surface Pending Items

**At the very start of each conversation, before doing anything else:**

1. Check whether the session handoff file exists:
   ```
   C:\Users\Marian\.claude\projects\G--Meine-Ablage-0-Dissertation-projekte-backup-3-NEW-PROJECTS-2-RIF-DiD\memory\project_session_handoff.md
   ```

2. If it exists and has content (not just "No open items"):
   - Read it
   - Present its contents to the user in a clean summary before responding to their first message

3. Format the summary as:

   ```
   Pending from last session:

   Bugs:      [item labels, or "none"]
   Verify:    [item labels, or "none"]
   TODO:      [item labels, or "none"]
   Ideas:     [item labels, or "none"]
   Decisions: [item labels, or "none"]

   Say /end-of-day at any time to update this list.
   ```

4. If the file does not exist or says "No open items": say nothing — do not mention the handoff.

**Why:** The user explicitly wants pending items surfaced at session start without having to ask.
