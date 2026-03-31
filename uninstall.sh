#!/usr/bin/env bash
# uninstall.sh — Remove claude-code-instructions-observer from the current project
#
# Usage:
#   bash uninstall.sh
#   bash uninstall.sh --purge   # Also remove /tmp log files

set -euo pipefail

TARGET_DIR=".claude/hooks"
SETTINGS=".claude/settings.json"

echo "=== claude-code-instructions-observer uninstaller ==="
echo ""

# Remove hook scripts
for f in instructions-observer.sh view-instructions-log.sh; do
  if [[ -f "$TARGET_DIR/$f" ]]; then
    rm -f "$TARGET_DIR/$f"
    echo "[OK] Removed $TARGET_DIR/$f"
  fi
done

# Remove InstructionsLoaded hook from settings.json
if [[ -f "$SETTINGS" ]]; then
  python3 -c "
import json, os

settings_path = '$SETTINGS'
with open(settings_path) as f:
    settings = json.load(f)

hooks = settings.get('hooks', {})
il_hooks = hooks.get('InstructionsLoaded', [])

target_cmd = 'bash .claude/hooks/instructions-observer.sh'

# Filter out entries containing our hook
new_il = []
removed = False
for entry in il_hooks:
    entry_hooks = entry.get('hooks', [])
    filtered = [h for h in entry_hooks if h.get('command') != target_cmd]
    if len(filtered) < len(entry_hooks):
        removed = True
    if filtered:
        entry['hooks'] = filtered
        new_il.append(entry)

if removed:
    if new_il:
        hooks['InstructionsLoaded'] = new_il
    else:
        del hooks['InstructionsLoaded']
    # Clean up empty hooks object
    if not hooks:
        del settings['hooks']
    else:
        settings['hooks'] = hooks
    with open(settings_path, 'w') as f:
        json.dump(settings, f, indent=2, ensure_ascii=False)
        f.write('\n')
    print('[OK] Removed InstructionsLoaded hook from settings.json')
else:
    print('[OK] No InstructionsLoaded hook found in settings.json (skipped)')
"
fi

# Optionally purge /tmp logs
if [[ "${1:-}" == "--purge" ]]; then
  rm -f /tmp/claude-instructions-load.jsonl /tmp/claude-instructions-summary.log
  echo "[OK] Purged /tmp log files"
fi

echo ""
echo "Done! claude-code-instructions-observer has been removed."
