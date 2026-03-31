#!/usr/bin/env bash
# view-instructions-log.sh — View InstructionsLoaded hook observation logs
#
# Usage:
#   bash .claude/hooks/view-instructions-log.sh          # Timeline summary
#   bash .claude/hooks/view-instructions-log.sh --raw     # Raw JSONL (pretty-printed)
#   bash .claude/hooks/view-instructions-log.sh --stats   # Statistics
#   bash .claude/hooks/view-instructions-log.sh --clear   # Clear all logs

set -euo pipefail

SUMMARY="/tmp/claude-instructions-summary.log"
RAW="/tmp/claude-instructions-load.jsonl"

case "${1:-}" in
  --raw)
    if [[ -f "$RAW" ]]; then
      python3 -c "
import json, sys
for line in open('$RAW'):
    line = line.strip()
    if line:
        try:
            print(json.dumps(json.loads(line), indent=2, ensure_ascii=False))
            print()
        except:
            print(line)
"
    else
      echo "No raw log yet. Start a new Claude Code session to generate data."
    fi
    ;;
  --stats)
    if [[ -f "$RAW" ]]; then
      python3 -c "
import json, collections

by_reason = collections.Counter()
by_file = collections.Counter()
by_session = collections.Counter()
total = 0

for line in open('$RAW'):
    line = line.strip()
    if not line: continue
    try:
        d = json.loads(line)
    except: continue
    total += 1
    reason = d.get('load_reason', '?')
    fp = d.get('file_path', '?')
    sid = d.get('session_id', '?')[:8]
    cwd = d.get('cwd', '')
    if cwd and fp.startswith(cwd):
        fp = fp[len(cwd):].lstrip('/')
    by_reason[reason] += 1
    by_file[fp] += 1
    by_session[sid] += 1

print(f'Total loads: {total}')
print(f'Sessions:    {len(by_session)}')
print()
print('=== By Reason ===')
for reason, cnt in by_reason.most_common():
    print(f'  {cnt:3d}  {reason}')
print()
print('=== By File ===')
for fp, cnt in by_file.most_common():
    print(f'  {cnt:3d}  {fp}')
print()
print('=== By Session ===')
for sid, cnt in by_session.most_common():
    print(f'  {cnt:3d}  {sid}...')
"
    else
      echo "No data yet."
    fi
    ;;
  --clear)
    rm -f "$SUMMARY" "$RAW"
    echo "Cleared: $SUMMARY and $RAW"
    ;;
  *)
    if [[ -f "$SUMMARY" && -s "$SUMMARY" ]]; then
      echo "=== Instructions Load Timeline ==="
      echo ""
      cat "$SUMMARY"
      echo ""
      echo "--- Total: $(wc -l < "$SUMMARY") loads ---"
      echo ""
      echo "Tips:  --stats | --raw | --clear"
    else
      echo "No summary data yet."
      echo ""
      echo "Start a new Claude Code session to generate data."
      echo "Logs: $SUMMARY / $RAW"
    fi
    ;;
esac
