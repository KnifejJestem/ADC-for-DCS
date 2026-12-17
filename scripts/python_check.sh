#!/bin/bash
# Find and validate Python 3.5+ installation on Unix-like systems (Linux, macOS, Git Bash)
# Usage: source python_check.sh  # sets PYTHON_CMD variable
#        python_check.sh        # prints PYTHON_CMD to stdout

set -e

QUIET=false
if [[ "$1" == "--quiet" || "$1" == "-q" ]]; then
    QUIET=true
fi

find_python() {
    for cmd in python3 python py; do
        if command -v "$cmd" >/dev/null 2>&1; then
            version=$("$cmd" --version 2>&1)
            if [[ $version =~ Python\ ([0-9]+)\.([0-9]+) ]]; then
                major=${BASH_REMATCH[1]}
                minor=${BASH_REMATCH[2]}
                if (( major >= 3 && minor >= 5 )); then
                    echo "$cmd"
                    return 0
                fi
            fi
        fi
    done
    return 1
}

PYTHON_CMD=$(find_python)

if [ -z "$PYTHON_CMD" ]; then
    if [ "$QUIET" = false ]; then
        echo "Error: Python 3.5+ not found in PATH." >&2
        echo "Install from: https://python.org/downloads/ or your package manager" >&2
    fi
    exit 1
fi

# Verify standard library modules
if ! "$PYTHON_CMD" -c "import argparse, hashlib, json, os, shutil, sys, tempfile, zipfile, pathlib, typing" 2>/dev/null; then
    if [ "$QUIET" = false ]; then
        echo "Error: Missing standard library modules." >&2
        echo "Reinstall Python to restore standard library." >&2
    fi
    exit 1
fi

if [ "$QUIET" = false ]; then
    echo "Found: $($PYTHON_CMD --version) using command: $PYTHON_CMD" >&2
fi

# Output for consumption by other scripts
echo "$PYTHON_CMD"