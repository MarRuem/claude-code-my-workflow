#!/bin/bash
# Hook: Post-end-of-day sync
# Runs sync-todos-to-ideas skill after /end-of-day captures TODOs
# This hook is triggered when the session handoff file is modified

HANDOFF_FILE="$CLAUDE_PROJECT_DIR/memory/project_session_handoff.md"

# Check if handoff file exists and has TODO section
if [ -f "$HANDOFF_FILE" ]; then
    if grep -q "^## TODO" "$HANDOFF_FILE"; then
        # File has TODOs - trigger the sync skill
        echo "[sync-todos-to-ideas] Found TODOs in handoff. Syncing to ideas backlog..."
        # The actual sync is invoked via the skill system, not here
        # This hook just signals that a sync may be needed
        exit 0
    fi
fi

exit 0
