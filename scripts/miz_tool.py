#!/usr/bin/env python3
"""
DCS .miz file unpacker/repacker for Git version control.

.miz files are ZIP archives containing:
- mission (main mission file, Lua table)
- l10n/ (localization files)
- resources/ (images, sounds, briefings, etc.)

This script unpacks to a directory structure that's git-friendly:
- Text files (mission, .lua, .json, .txt) are stored as-is for diffing
- Binary files (images, sounds) are stored but git LFS recommended
- Repack restores exact byte-for-byte .miz when possible

Usage as Git filter:
  git config filter.miz.clean "python scripts/miz_tool.py clean %f"
  git config filter.miz.smudge "python scripts/miz_tool.py smudge %f"
"""

import argparse
import hashlib
import json
import os
import shutil
import sys
import tempfile
import zipfile
from pathlib import Path
from typing import Any, Optional


class MizTool:
    def __init__(self, miz_path: Path, work_dir: Optional[Path] = None):
        self.miz_path = Path(miz_path).resolve()
        self.work_dir = (
            work_dir or self.miz_path.parent / f"{self.miz_path.stem}_unpacked"
        ).resolve()
        self.manifest_path = self.work_dir / ".miz_manifest.json"

    def unpack(self, force: bool = False) -> bool:
        """Unpack .miz to work directory."""
        if not self.miz_path.exists():
            print(f"Error: {self.miz_path} does not exist", file=sys.stderr)
            return False

        if self.work_dir.exists():
            if force:
                shutil.rmtree(self.work_dir)
            else:
                print(
                    f"Error: {self.work_dir} exists. Use --force to overwrite.",
                    file=sys.stderr,
                )
                return False

        self.work_dir.mkdir(parents=True)

        print(f"Unpacking {self.miz_path.name} -> {self.work_dir}", file=sys.stderr)

        manifest = {
            "miz_file": self.miz_path.name,
            "miz_size": self.miz_path.stat().st_size,
            "miz_sha256": self._sha256(self.miz_path),
            "files": [],
        }

        with zipfile.ZipFile(self.miz_path, "r") as zf:
            # Verify it's a valid DCS .miz
            if "mission" not in zf.namelist():
                print(
                    "Warning: No 'mission' file found in archive. May not be a valid .miz",
                    file=sys.stderr,
                )

            for info in zf.infolist():
                # Skip directory entries
                if info.is_dir():
                    continue

                target_path = self.work_dir / info.filename
                target_path.parent.mkdir(parents=True, exist_ok=True)

                # Extract file
                zf.extract(info, self.work_dir)

                # Track in manifest
                file_info = {
                    "path": info.filename,
                    "size": info.file_size,
                    "compress_size": info.compress_size,
                    "crc32": info.CRC,
                    "is_text": self._is_text_file(info.filename),
                    "sha256": self._sha256(target_path)
                    if target_path.exists()
                    else None,
                }
                manifest["files"].append(file_info)

                # Pretty-print mission file if it's the main mission
                if info.filename == "mission":
                    self._pretty_print_mission(target_path)

        # Save manifest
        with open(self.manifest_path, "w") as f:
            json.dump(manifest, f, indent=2)

        print(f"Unpacked {len(manifest['files'])} files", file=sys.stderr)
        print(f"Manifest saved to {self.manifest_path}", file=sys.stderr)
        return True

    def repack(self, output_path: Optional[Path] = None) -> bool:
        """Repack work directory back to .miz."""
        if not self.work_dir.exists():
            print(
                f"Error: Work directory {self.work_dir} does not exist", file=sys.stderr
            )
            return False

        if not self.manifest_path.exists():
            print(f"Error: Manifest not found at {self.manifest_path}", file=sys.stderr)
            return False

        output_path = output_path or self.miz_path
        output_path = Path(output_path).resolve()

        print(f"Repacking {self.work_dir} -> {output_path}", file=sys.stderr)

        # Load manifest to verify integrity
        with open(self.manifest_path, "r") as f:
            manifest = json.load(f)

        with zipfile.ZipFile(output_path, "w", zipfile.ZIP_DEFLATED) as zf:
            for file_info in manifest["files"]:
                src_path = self.work_dir / file_info["path"]
                if not src_path.exists():
                    print(
                        f"Warning: {file_info['path']} missing from work dir, skipping",
                        file=sys.stderr,
                    )
                    continue

                # Verify hash if we have it
                if file_info.get("sha256"):
                    current_hash = self._sha256(src_path)
                    if current_hash != file_info["sha256"]:
                        print(
                            f"Warning: {file_info['path']} has been modified (hash mismatch)",
                            file=sys.stderr,
                        )

                zf.write(src_path, file_info["path"])

        print(
            f"Repacked to {output_path} ({output_path.stat().st_size} bytes)",
            file=sys.stderr,
        )
        return True

    def status(self) -> dict[str, Any]:
        """Show status of unpacked files vs manifest."""
        if not self.manifest_path.exists():
            return {"error": "No manifest found. Run unpack first."}

        with open(self.manifest_path, "r") as f:
            manifest = json.load(f)

        results = {"unchanged": [], "modified": [], "missing": [], "new": []}

        # Check tracked files
        for file_info in manifest["files"]:
            src_path = self.work_dir / file_info["path"]
            if not src_path.exists():
                results["missing"].append(file_info["path"])
                continue

            if file_info.get("sha256"):
                current_hash = self._sha256(src_path)
                if current_hash == file_info["sha256"]:
                    results["unchanged"].append(file_info["path"])
                else:
                    results["modified"].append(file_info["path"])
            else:
                results["modified"].append(file_info["path"])

        # Check for new files
        tracked_paths = {f["path"] for f in manifest["files"]}
        for path in self.work_dir.rglob("*"):
            if path.is_file() and path != self.manifest_path:
                rel_path = path.relative_to(self.work_dir).as_posix()
                if rel_path not in tracked_paths:
                    results["new"].append(rel_path)

        return results

    def _is_text_file(self, filename: str) -> bool:
        """Check if file should be treated as text for git diffing."""
        text_extensions = {
            "",
            ".lua",
            ".json",
            ".txt",
            ".md",
            ".csv",
            ".ini",
            ".cfg",
            ".xml",
            ".html",
            ".css",
            ".js",
            ".py",
            ".sh",
            ".bat",
            ".ps1",
            ".yml",
            ".yaml",
            ".toml",
            ".sql",
            ".log",
            ".briefing",
        }
        # 'mission' file has no extension but is Lua
        name = Path(filename).name.lower()
        if name == "mission":
            return True
        return Path(filename).suffix.lower() in text_extensions

    def _pretty_print_mission(self, mission_path: Path) -> None:
        """Format mission file for better git diffs."""
        try:
            content = mission_path.read_text(encoding="utf-8")
            # Mission file is a Lua table - try to pretty print
            formatted = self._format_lua_table(content)
            mission_path.write_text(formatted, encoding="utf-8")
        except Exception as e:
            print(f"Warning: Could not format mission file: {e}", file=sys.stderr)

    def _format_lua_table(self, content: str) -> str:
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
            elif (
                in_string and char == string_char and (i == 0 or content[i - 1] != "\\")
            ):
                in_string = False
                result.append(char)
            elif not in_string:
                if char in ("{", "["):
                    result.append(char)
                    result.append("\n")
                    indent += 1
                    result.append("  " * indent)
                elif char in ("}", "]"):
                    result.append("\n")
                    indent = max(0, indent - 1)
                    result.append("  " * indent)
                    result.append(char)
                elif char == ",":
                    result.append(char)
                    result.append("\n")
                    result.append("  " * indent)
                elif char == "=":
                    result.append(" = ")
                else:
                    result.append(char)
            else:
                result.append(char)
            i += 1

        return "".join(result)

    def _sha256(self, path: Path) -> str:
        """Calculate SHA256 hash of file."""
        h = hashlib.sha256()
        with open(path, "rb") as f:
            for chunk in iter(lambda: f.read(8192), b""):
                h.update(chunk)
        return h.hexdigest()


# ============================================================
# Git Filter Interface (clean/smudge)
# ============================================================


def git_clean(miz_path: str) -> int:
    """
    Git clean filter: convert .miz (working dir) -> unpacked dir (git index).
    Called when staging files (git add).
    """
    miz_file = Path(miz_path)
    if not miz_path.endswith(".miz"):
        print(f"clean: Not a .miz file: {miz_path}", file=sys.stderr)
        return 1

    # Create temp directory for unpacking
    with tempfile.TemporaryDirectory(prefix="miz_clean_") as tmpdir:
        work_dir = Path(tmpdir) / f"{miz_file.stem}_unpacked"
        tool = MizTool(miz_file, work_dir)

        if not tool.unpack(force=True):
            return 1

        # Output the unpacked directory path to stdout
        # Git expects the clean filter to output the content to store in index
        # But we want to store the directory structure, so we use a different approach:
        # We'll use the filter to trigger unpacking, and .gitattributes handles the rest
        print(str(work_dir))
        return 0


def git_smudge(miz_path: str) -> int:
    """
    Git smudge filter: convert unpacked dir (git index) -> .miz (working dir).
    Called when checking out files (git checkout, git clone).
    """
    miz_file = Path(miz_path)
    if not miz_path.endswith(".miz"):
        print(f"smudge: Not a .miz file: {miz_path}", file=sys.stderr)
        return 1

    # The unpacked directory should exist alongside the .miz
    work_dir = miz_file.parent / f"{miz_file.stem}_unpacked"
    tool = MizTool(miz_file, work_dir)

    if not tool.repack():
        return 1

    return 0


def main():
    parser = argparse.ArgumentParser(
        description="DCS .miz file unpacker/repacker for Git"
    )
    parser.add_argument("miz_file", help="Path to .miz file")
    parser.add_argument(
        "--work-dir", "-w", help="Working directory (default: <miz>_unpacked)"
    )
    parser.add_argument(
        "--force", "-f", action="store_true", help="Overwrite existing work directory"
    )

    subparsers = parser.add_subparsers(dest="command", required=True)

    # Unpack command
    unpack_parser = subparsers.add_parser("unpack", help="Unpack .miz to directory")

    # Repack command
    repack_parser = subparsers.add_parser("repack", help="Repack directory to .miz")
    repack_parser.add_argument(
        "--output", "-o", help="Output .miz path (default: overwrite original)"
    )

    # Status command
    status_parser = subparsers.add_parser(
        "status", help="Show status of unpacked files"
    )

    # Git filter commands
    clean_parser = subparsers.add_parser(
        "clean", help="Git clean filter (working dir -> index)"
    )
    smudge_parser = subparsers.add_parser(
        "smudge", help="Git smudge filter (index -> working dir)"
    )

    args = parser.parse_args()

    miz_path = Path(args.miz_file)
    work_dir = Path(args.work_dir) if args.work_dir else None

    if args.command == "clean":
        sys.exit(git_clean(str(miz_path)))
    elif args.command == "smudge":
        sys.exit(git_smudge(str(miz_path)))
    elif args.command == "unpack":
        tool = MizTool(miz_path, work_dir)
        success = tool.unpack(force=args.force)
        sys.exit(0 if success else 1)
    elif args.command == "repack":
        tool = MizTool(miz_path, work_dir)
        output = Path(args.output) if args.output else None
        success = tool.repack(output)
        sys.exit(0 if success else 1)
    elif args.command == "status":
        tool = MizTool(miz_path, work_dir)
        status = tool.status()
        if "error" in status:
            print(status["error"])
            sys.exit(1)
        print(f"Unchanged: {len(status['unchanged'])}")
        print(f"Modified:  {len(status['modified'])}")
        print(f"Missing:   {len(status['missing'])}")
        print(f"New:       {len(status['new'])}")
        if status["modified"]:
            print("\nModified files:")
            for f in status["modified"]:
                print(f"  M {f}")
        if status["new"]:
            print("\nNew files:")
            for f in status["new"]:
                print(f"  ? {f}")
        if status["missing"]:
            print("\nMissing files:")
            for f in status["missing"]:
                print(f"  D {f}")


if __name__ == "__main__":
    main()
