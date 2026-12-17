#!/bin/bash
# Setup Git filters for DCS .miz files
# Run this once per repository clone
# Works on Linux, macOS, and Git Bash on Windows

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source Python detection
if [ -f "$SCRIPT_DIR/python_check.sh" ]; then
    PYTHON_CMD=$("$SCRIPT_DIR/python_check.sh")
    if [ $? -ne 0 ]; then
        exit 1
    fi
else
    # Fallback if python_check.sh not found
    echo "Warning: python_check.sh not found, using 'python' directly" >&2
    PYTHON_CMD="python"
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
TOOL_PATH="$REPO_ROOT/scripts/miz_tool.py"

echo "Setting up Git filters for .miz files..."
echo "Repository: $REPO_ROOT"
echo "Tool: $TOOL_PATH"
echo "Python: $($PYTHON_CMD --version)"

# Verify tool exists
if [ ! -f "$TOOL_PATH" ]; then
    echo "Error: miz_tool.py not found at $TOOL_PATH"
    exit 1
fi

# Make sure it's executable (no-op on Windows but harmless)
chmod +x "$TOOL_PATH"

# Use relative path from repo root (works cross-platform)
REL_TOOL_PATH="scripts/miz_tool.py"

# Configure clean filter (working dir -> index)
git config filter.miz.clean "$PYTHON_CMD \"$REL_TOOL_PATH\" clean %f"

# Configure smudge filter (index -> working dir)
git config filter.miz.smudge "$PYTHON_CMD \"$REL_TOOL_PATH\" smudge %f"

# Optional: Custom diff for mission files (shows Lua table diffs)
git config diff.miz.textconv "$PYTHON_CMD \"$REL_TOOL_PATH\" diff"

echo ""
echo "[OK] Git filters configured:"
echo "  filter.miz.clean  = $PYTHON_CMD $REL_TOOL_PATH clean %f"
echo "  filter.miz.smudge = $PYTHON_CMD $REL_TOOL_PATH smudge %f"
echo "  diff.miz.textconv = $PYTHON_CMD $REL_TOOL_PATH diff"
echo ""
echo "Usage:"
echo "  git add mission.miz        # Auto-unpacks to mission_unpacked/"
echo "  git commit                 # Commits unpacked directory"
echo "  git checkout mission.miz   # Auto-repacks from mission_unpacked/"
echo "  git diff mission.miz       # Shows readable mission file diffs"
echo ""
echo "Manual commands:"
echo "  $PYTHON_CMD scripts/miz_tool.py unpack mission.miz"
echo "  $PYTHON_CMD scripts/miz_tool.py repack mission_unpacked/"
echo "  $PYTHON_CMD scripts/miz_tool.py status mission.miz"