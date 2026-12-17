#!/usr/bin/env python3
"""
Custom diff driver for DCS .miz files.
Used with: git config diff.miz.textconv "python scripts/miz_diff.py %f"

This extracts and pretty-prints the mission file for readable diffs.
"""

import sys
import zipfile
import tempfile
from pathlib import Path


def format_lua_table(content: str) -> str:
    """Basic Lua table formatting for readability."""
    result = []
    indent = 0
    in_string = False
    string_char = None
    i = 0
    
    while i < len(content):
        char = content[i]
        
        if not in_string and char in ('"', "'"):
            in_string = True
            string_char = char
            result.append(char)
        elif in_string and char == string_char and (i == 0 or content[i-1] != '\\'):
            in_string = False
            result.append(char)
        elif not in_string:
            if char in ('{', '['):
                result.append(char)
                result.append('\n')
                indent += 1
                result.append('  ' * indent)
            elif char in ('}', ']'):
                result.append('\n')
                indent = max(0, indent - 1)
                result.append('  ' * indent)
                result.append(char)
            elif char == ',':
                result.append(char)
                result.append('\n')
                result.append('  ' * indent)
            elif char == '=':
                result.append(' = ')
            else:
                result.append(char)
        else:
            result.append(char)
        i += 1
        
    return ''.join(result)


def main():
    if len(sys.argv) < 2:
        print("Usage: miz_diff.py <miz_file>", file=sys.stderr)
        sys.exit(1)
        
    miz_path = Path(sys.argv[1])
    
    if not miz_path.exists():
        print(f"Error: {miz_path} does not exist", file=sys.stderr)
        sys.exit(1)
        
    with tempfile.TemporaryDirectory() as tmpdir:
        tmpdir = Path(tmpdir)
        
        with zipfile.ZipFile(miz_path, 'r') as zf:
            if 'mission' not in zf.namelist():
                print(f"Error: No 'mission' file in {miz_path}", file=sys.stderr)
                sys.exit(1)
                
            zf.extract('mission', tmpdir)
            mission_path = tmpdir / 'mission'
            
            content = mission_path.read_text(encoding='utf-8')
            formatted = format_lua_table(content)
            print(formatted)


if __name__ == "__main__":
    main()