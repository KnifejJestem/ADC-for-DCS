#!/usr/bin/env python3
"""
build_miz.py - Build a release-ready .miz with embedded debug tools & frontline system

Usage:
    python scripts/build_miz.py <source.miz> [--version X.Y.Z]

Takes an existing AMDC mission .miz and injects:
  l10n/DEFAULT/init.lua  - entry point with all scripts embedded as strings

All Lua code is embedded as long-bracket strings inside init.lua and executed
via loadstring(), so NO filesystem access is needed.

Output: AMDC_Syria_rel_VX.X.X.miz
"""

import zipfile
import os
import sys
import re
import argparse

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.dirname(SCRIPT_DIR)
AMDC_DIR = os.path.join(REPO_ROOT, "AMDC", "Syria")


def version_from_filename(filename):
    base = os.path.basename(filename)
    m = re.search(r'AMDC_V(\d+\.\d+\.\d+)', base)
    return m.group(1) if m else None


def build(source_miz, version=None, output=None):
    if not os.path.isfile(source_miz):
        print(f"ERROR: Source .miz not found: {source_miz}")
        sys.exit(1)

    if version is None:
        version = version_from_filename(source_miz)
    if version is None:
        print("ERROR: Could not detect version from filename. Use --version X.Y.Z")
        sys.exit(1)

    # Read template and source files
    template_path = os.path.join(AMDC_DIR, "init.lua")
    amdc_path = os.path.join(AMDC_DIR, "AMDC_Syria.lua")
    debug_path = os.path.join(AMDC_DIR, "DebugTools.lua")
    frontline_path = os.path.join(AMDC_DIR, "DynamicFrontline.lua")

    for p in [template_path, amdc_path, debug_path, frontline_path]:
        if not os.path.isfile(p):
            print(f"ERROR: Required file not found: {p}")
            sys.exit(1)

    with open(template_path, "r", encoding="utf-8") as f:
        template = f.read()
    with open(amdc_path, "r", encoding="utf-8") as f:
        amdc_code = f.read()
    with open(debug_path, "r", encoding="utf-8") as f:
        debug_code = f.read()
    with open(frontline_path, "r", encoding="utf-8") as f:
        frontline_code = f.read()

    # Substitute placeholders
    init_lua = template.replace("{{AMDC_CODE}}", amdc_code)
    init_lua = init_lua.replace("{{DEBUG_CODE}}", debug_code)
    init_lua = init_lua.replace("{{FRONTLINE_CODE}}", frontline_code)

    # Output name
    if output is None:
        output = f"AMDC_Syria_rel_V{version}.miz"
    output_path = os.path.join(REPO_ROOT, output)
    temp_path = output_path + ".tmp"

    for path in (output_path, temp_path):
        if os.path.exists(path):
            try:
                os.remove(path)
            except PermissionError:
                print(f"WARNING: Could not remove {path} (file in use).")
                sys.exit(1)

    # Build the output .miz
    with zipfile.ZipFile(temp_path, "w", zipfile.ZIP_DEFLATED) as zout:
        override_names = {"l10n/DEFAULT/init.lua"}
        with zipfile.ZipFile(source_miz, "r") as zin:
            for item in zin.infolist():
                if item.filename in override_names:
                    continue
                zout.writestr(item, zin.read(item.filename))
                print(f"  Copied: {item.filename}")

        zout.writestr("l10n/DEFAULT/init.lua", init_lua.encode("utf-8"))
        print(f"  Added:  l10n/DEFAULT/init.lua (all scripts embedded)")

    os.replace(temp_path, output_path)

    print()
    print("=" * 55)
    print(f"  {output} created successfully!")
    print("=" * 55)
    print(f"  Output: {output_path}")
    print()
    print("Installation:")
    print(f"  1. Copy {output} to your DCS missions folder")
    print("     (e.g., C:\\Users\\<you>\\Saved Games\\DCS\\Missions\\)")
    print("  2. Load it in DCS server dashboard or mission editor")
    print("  3. Debug tools auto-load after ~15 seconds")
    print("  4. Access via F10 Radio Menu -> Debug Tools -> Dynamic Frontline")
    print("=" * 55)


def main():
    parser = argparse.ArgumentParser(
        description="Build release-ready .miz with embedded debug tools"
    )
    parser.add_argument("source_miz", help="Source .miz file")
    parser.add_argument("--version", help="Version string (auto-detected if omitted)")
    parser.add_argument("--output", help="Output .miz filename")
    args = parser.parse_args()
    build(args.source_miz, args.version, args.output)


if __name__ == "__main__":
    main()