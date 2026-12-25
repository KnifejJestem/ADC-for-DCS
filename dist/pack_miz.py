#!/usr/bin/env python3
"""
pack_miz.py - Build mission.miz from the l10n/ directory

A .miz is just a ZIP archive. This script creates mission.miz with the
correct internal structure (l10n/DEFAULT/init.lua at root).

Usage:
    python pack_miz.py

Output: mission.miz in the same folder as this script
"""

import zipfile
import os
import shutil
import sys

script_dir = os.path.dirname(os.path.abspath(__file__))
source_dir = os.path.join(script_dir, "l10n")
output_miz = os.path.join(script_dir, "mission.miz")

# Remove old .miz if it exists
if os.path.exists(output_miz):
    os.remove(output_miz)
    print("Removed old mission.miz")

# Check source directory exists
if not os.path.isdir(source_dir):
    print(f"ERROR: Source directory not found: {source_dir}")
    sys.exit(1)

# Create the .miz (ZIP archive) with l10n/ at the root
with zipfile.ZipFile(output_miz, "w", zipfile.ZIP_DEFLATED) as zf:
    for root, dirs, files in os.walk(source_dir):
        for file in files:
            file_path = os.path.join(root, file)
            # Archive path relative to source_dir parent, so l10n/ is at root
            arc_path = os.path.relpath(file_path, os.path.join(source_dir, ".."))
            # Use forward slashes for ZIP compatibility
            arc_path = arc_path.replace(os.sep, "/")
            zf.write(file_path, arc_path)
            print(f"  Added: {arc_path}")

print()
print("=" * 45)
print("  mission.miz created successfully!")
print("=" * 45)
print(f"  Output: {output_miz}")
print()
print("Installation:")
print("  1. Copy mission.miz to your DCS missions folder")
print("     (e.g., C:\\Users\\<you>\\Saved Games\\DCS\\Missions\\)")
print("  2. Load mission.miz in DCS server dashboard or mission editor")
print("  3. The debug tools and frontline system auto-load after ~15 seconds")
print()
print("Access via F10 Radio Menu -> Debug Tools -> Dynamic Frontline")
print("=" * 45)