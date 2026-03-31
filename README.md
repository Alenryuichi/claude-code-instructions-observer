# claude-code-instructions-observer

Observe when & why Claude Code loads `CLAUDE.md` and `.claude/rules/` into context.

Claude Code dynamically loads instruction files based on which source files are open. This tool hooks into the `InstructionsLoaded` event to record every load — letting you see exactly which rules fire, when, and why.

## Quick Start

```bash
git clone https://github.com/Alenryuichi/claude-code-instructions-observer.git /tmp/cio
cd your-project && bash /tmp/cio/install.sh
# Start a new Claude Code session, then:
bash .claude/hooks/view-instructions-log.sh
```

## What It Does

```
Claude Code session
    │
    ├─ opens internal/service/foo.go
    │   └─ InstructionsLoaded fires ──► instructions-observer.sh
    │       ├─ /tmp/claude-instructions-load.jsonl   (machine-readable)
    │       └─ /tmp/claude-instructions-summary.log  (human-readable)
    │
    ├─ opens model/order.go
    │   └─ InstructionsLoaded fires ──► ...
    │
    └─ ...
```

Each time Claude Code loads an instruction file (CLAUDE.md cascade or path-scoped rule), the observer records:
- **Which** file was loaded
- **Why** it was loaded (`path_glob_match`, `always`, `cascade`, etc.)
- **What triggered it** (which source file the user/agent touched)
- **When** (timestamp)

## Usage

After installation, start a Claude Code session and work normally. Then view the logs:

```bash
# Default: human-readable timeline
bash .claude/hooks/view-instructions-log.sh

# Pretty-printed raw JSONL
bash .claude/hooks/view-instructions-log.sh --raw

# Statistics (by reason, by file, by session)
bash .claude/hooks/view-instructions-log.sh --stats

# Clear all logs
bash .claude/hooks/view-instructions-log.sh --clear
```

### Example Output

**Timeline** (`--default`):
```
2026-03-31 14:02:01  always              CLAUDE.md
2026-03-31 14:02:01  always              .claude/rules/global.md
2026-03-31 14:02:03  path_glob_match     .claude/rules/service-layer.md  ['internal/service/**']  <- internal/service/audit.go
2026-03-31 14:02:05  path_glob_match     .claude/rules/model-purity.md   ['model/**']             <- model/order.go
```

**Statistics** (`--stats`):
```
Total loads: 47
Sessions:    3

=== By Reason ===
  28  path_glob_match
  12  always
   7  cascade

=== By File ===
  12  CLAUDE.md
   9  .claude/rules/service-layer.md
   8  .claude/rules/model-purity.md
```

## InstructionsLoaded Event Schema

Each event received on stdin is a JSON object:

| Field | Type | Description |
|-------|------|-------------|
| `session_id` | string | Claude Code session identifier |
| `hook_event_name` | string | Always `"InstructionsLoaded"` |
| `file_path` | string | Absolute path of the loaded instruction file |
| `memory_type` | string | `"Project"`, `"User"`, etc. |
| `load_reason` | string | Why it was loaded (see below) |
| `globs` | string[] | Glob patterns that matched (if `path_glob_match`) |
| `trigger_file_path` | string | File that triggered the load |
| `cwd` | string | Current working directory |

### Load Reasons

| Reason | Meaning |
|--------|---------|
| `always` | File has no path restriction, loaded on every event |
| `path_glob_match` | File's glob pattern matched the trigger file |
| `cascade` | Parent directory CLAUDE.md loaded via cascade |

## Install

```bash
git clone https://github.com/Alenryuichi/claude-code-instructions-observer.git /tmp/cio
cd your-project
bash /tmp/cio/install.sh
```

The installer:
1. Creates `.claude/hooks/` if it doesn't exist
2. Copies `instructions-observer.sh` and `view-instructions-log.sh`
3. Adds the `InstructionsLoaded` hook to `.claude/settings.json` (idempotent — safe to run multiple times)

## Uninstall

```bash
bash /path/to/uninstall.sh          # Remove hooks and settings entry
bash /path/to/uninstall.sh --purge  # Also remove /tmp log files
```

## Requirements

- **Claude Code** with `InstructionsLoaded` hook support
- **python3** (used for JSON processing in hooks)
- **bash** 4+

## How It Works

Claude Code fires the `InstructionsLoaded` hook every time it loads an instruction file into the LLM context. The observer:

1. Receives the event JSON on stdin
2. Adds a timestamp and appends to `/tmp/claude-instructions-load.jsonl`
3. Generates a human-readable summary line in `/tmp/claude-instructions-summary.log`

The viewer script reads these logs and presents them in different formats.

## Real-World Observations

From testing with a Go monorepo (~50 `.claude/rules/` files):

- **Session startup**: ~12 files loaded (all `always` rules + cascade CLAUDE.md files)
- **Editing a service file**: triggers 2-4 additional `path_glob_match` loads
- **Cross-package refactor**: can trigger 8-15 rule loads as different paths are touched
- **Same rule, same session**: loaded once per trigger file change (not cached across different triggers)

## License

MIT
