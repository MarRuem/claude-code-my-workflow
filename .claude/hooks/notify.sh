#!/bin/bash
# Cross-platform desktop notification when Claude needs attention
# Triggers on: permission prompts, idle prompts, auth events
INPUT=$(cat)

# Extract fields — use jq if available, fall back to grep
if command -v jq &>/dev/null; then
  MESSAGE=$(echo "$INPUT" | jq -r '.message // "Claude needs attention"')
  TITLE=$(echo "$INPUT" | jq -r '.title // "Claude Code"')
else
  MESSAGE=$(echo "$INPUT" | grep -oP '"message"\s*:\s*"\K[^"]+' || echo "Claude needs attention")
  TITLE=$(echo "$INPUT" | grep -oP '"title"\s*:\s*"\K[^"]+' || echo "Claude Code")
fi

case "$(uname -s)" in
  Darwin)
    MESSAGE="${MESSAGE//\"/\\\"}"
    TITLE="${TITLE//\"/\\\"}"
    osascript -e "display notification \"$MESSAGE\" with title \"$TITLE\"" 2>/dev/null
    ;;
  Linux)
    if command -v notify-send &>/dev/null; then
      notify-send "$TITLE" "$MESSAGE" 2>/dev/null
    else
      echo "[$TITLE] $MESSAGE" >&2
    fi
    ;;
  MINGW*|MSYS*|CYGWIN*)
    powershell.exe -NoProfile -Command "[System.Windows.Forms.MessageBox]::Show('$MESSAGE','$TITLE')" 2>/dev/null \
      || echo "[$TITLE] $MESSAGE" >&2
    ;;
  *)
    echo "[$TITLE] $MESSAGE" >&2
    ;;
esac
exit 0
