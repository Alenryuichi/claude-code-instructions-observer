#!/usr/bin/env bash
# install.sh — Install claude-code-instructions-observer into the current project
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Alenryuichi/claude-code-instructions-observer/master/install.sh | bash
#   # or after cloning:
#   bash install.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOKS_SRC="$SCRIPT_DIR/hooks"
TARGET_DIR=".claude/hooks"
SETTINGS=".claude/settings.json"

echo "=== claude-code-instructions-observer installer ==="
echo ""

# Check python3
if ! command -v python3 &>/dev/null; then
  echo "ERROR: python3 is required but not found."
  exit 1
fi

# Ensure .claude/hooks/ exists
mkdir -p "$TARGET_DIR"

# Copy hook scripts
cp "$HOOKS_SRC/instructions-observer.sh" "$TARGET_DIR/"
cp "$HOOKS_SRC/view-instructions-log.sh" "$TARGET_DIR/"
chmod +x "$TARGET_DIR/instructions-observer.sh" "$TARGET_DIR/view-instructions-log.sh"
echo "[OK] Copied hook scripts to $TARGET_DIR/"

# Inject InstructionsLoaded hook into settings.json (idempotent)
python3 -c "
import json, sys, os

settings_path = '$SETTINGS'

# Load or create settings
if os.path.exists(settings_path):
    with open(settings_path) as f:
        settings = json.load(f)
else:
    settings = {}

hooks = settings.setdefault('hooks', {})
il_hooks = hooks.get('InstructionsLoaded', [])

# The hook entry we want
target_cmd = 'bash .claude/hooks/instructions-observer.sh'

# Check if already present
already = False
for entry in il_hooks:
    for h in entry.get('hooks', []):
        if h.get('command') == target_cmd:
            already = True
            break
    if already:
        break

if already:
    print('[OK] InstructionsLoaded hook already configured (skipped)')
else:
    il_hooks.append({
        'hooks': [{
            'type': 'command',
            'command': target_cmd,
            'timeout': 5
        }]
    })
    hooks['InstructionsLoaded'] = il_hooks
    settings['hooks'] = hooks
    with open(settings_path, 'w') as f:
        json.dump(settings, f, indent=2, ensure_ascii=False)
        f.write('\n')
    print('[OK] Injected InstructionsLoaded hook into $SETTINGS')

print()
print('Done! Start a new Claude Code session to begin observing.')
print('View logs:  bash .claude/hooks/view-instructions-log.sh')
print('Statistics: bash .claude/hooks/view-instructions-log.sh --stats')
"
