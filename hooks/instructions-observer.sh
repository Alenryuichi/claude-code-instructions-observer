#!/usr/bin/env bash
# instructions-observer.sh — Record when Claude Code loads CLAUDE.md / .claude/rules/
#
# Called by the InstructionsLoaded hook. Receives a single JSON on stdin per event:
# {
#   "session_id": "...",
#   "hook_event_name": "InstructionsLoaded",
#   "file_path": "/abs/path/.claude/rules/service-layer.md",
#   "memory_type": "Project",
#   "load_reason": "path_glob_match",
#   "globs": ["internal/service/**/*.go"],
#   "trigger_file_path": "/abs/path/internal/service/evidence_agent.go"
# }
#
# Logs:
#   /tmp/claude-instructions-load.jsonl   <- one complete JSON per line (JSONL)
#   /tmp/claude-instructions-summary.log  <- human-readable summary

set -euo pipefail

LOG_FILE="/tmp/claude-instructions-load.jsonl"
SUMMARY_FILE="/tmp/claude-instructions-summary.log"

INPUT=$(cat)
TS=$(date '+%Y-%m-%d %H:%M:%S')

# Write JSONL (one JSON per line, no concatenation issues)
echo "$INPUT" | python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    data['_ts'] = '${TS}'
    print(json.dumps(data, ensure_ascii=False))
except Exception:
    pass
" >> "$LOG_FILE" 2>/dev/null

# Write human-readable summary
echo "$INPUT" | python3 -c "
import sys, json

ts = '${TS}'
try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)

cwd = data.get('cwd', '')
fp = data.get('file_path', '?')
trigger = data.get('trigger_file_path', '')
reason = data.get('load_reason', '?')
globs = data.get('globs', [])

if cwd and fp.startswith(cwd):
    fp = fp[len(cwd):].lstrip('/')
if cwd and trigger and trigger.startswith(cwd):
    trigger = trigger[len(cwd):].lstrip('/')

parts = [ts, reason.ljust(18), fp]
if globs:
    parts.append(str(globs))
if trigger:
    parts.append(f'<- {trigger}')
print('  '.join(parts))
" >> "$SUMMARY_FILE" 2>/dev/null

exit 0
