# Create a robust, drop-in replacement shell script that embeds Python.
# This avoids the `xcodeproj` gem entirely and should run as a normal `.command` on macOS.
#
# Path: /mnt/data/findOrphanedSwiftFiles.command
script_path = "/mnt/data/findOrphanedSwiftFiles.command"
bash_script = r"""#!/bin/zsh
# findOrphanedSwiftFiles.command
# - Works with Xcode 15/16 .pbxproj (objectVersion 70+)
# - No Ruby gems required; uses plutil + embedded Python 3
# - Lists .swift files on disk that are NOT referenced by the Xcode project
#
# Usage:
#   Double-click in Finder, or run:
#     ./findOrphanedSwiftFiles.command [path/to/YourProject.xcodeproj]
#
set -euo pipefail

warn() { printf "❗ %s\n" "$*" >&2; }
die() { printf "❌ %s\n" "$*" >&2; exit 1; }

# Resolve script dir
SCRIPT_DIR="$(cd -- "$(dirname "${(%):-%N}")" && pwd)"
# Default search root is parent of the Commands folder (repo root-like)
DEFAULT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

PLUTIL="/usr/bin/plutil"
[[ -x "$PLUTIL" ]] || die "plutil not found at $PLUTIL"

# Pick Xcode project:
XCPROJ=""
if [[ $# -ge 1 ]]; then
  ARG="$1"
  if [[ -d "$ARG" && "$ARG" == *.xcodeproj ]]; then
    XCPROJ="$(cd "$ARG" && pwd)"
  elif [[ -f "$ARG" && "$(basename "$ARG")" == "project.pbxproj" ]]; then
    XCPROJ="$(cd "$(dirname "$ARG")" && pwd)"
  elif [[ -d "$ARG" ]]; then
    # Search inside provided dir
    XCPROJ="$(/usr/bin/find "$ARG" -type d -name "*.xcodeproj" -not -path "*/Pods/*" -print -quit)"
  fi
else
  # Search from DEFAULT_ROOT
  XCPROJ="$(/usr/bin/find "$DEFAULT_ROOT" -type d -name "*.xcodeproj" -not -path "*/Pods/*" -print -quit)"
fi

[[ -n "${XCPROJ:-}" ]] || die "Could not locate a *.xcodeproj. Pass one as an argument."
[[ -d "$XCPROJ" ]] || die "Not a directory: $XCPROJ"

PBXPROJ="$XCPROJ/project.pbxproj"
[[ -f "$PBXPROJ" ]] || die "Could not find $PBXPROJ"

# Convert to JSON and pipe to Python for analysis.
# We pass the dir containing the .xcodeproj (scan root) via env.
XCODEPROJ_DIR="$(cd "$(dirname "$XCPROJ")" && pwd)"

"$PLUTIL" -convert json -o - "$PBXPROJ" | /usr/bin/python3 - "$XCODEPROJ_DIR" <<'PYCODE'
import json, sys, os, re
from pathlib import Path

if sys.version_info < (3,8):
    print("Python 3.8+ required", file=sys.stderr)
    sys.exit(2)

# Read JSON from stdin
try:
    project = json.load(sys.stdin)
except Exception as e:
    print(f"Failed to parse project JSON: {e}", file=sys.stderr)
    sys.exit(4)

xcodeproj_dir = Path(sys.argv[1]).resolve()  # directory that contains the .xcodeproj

objects = project.get("objects", {})
# Build parent map child_id -> parent_group_id
parent = {}
for oid, obj in objects.items():
    if not isinstance(obj, dict): continue
    isa = obj.get("isa")
    if isa in ("PBXGroup", "PBXVariantGroup"):
        for child_id in obj.get("children", []) or []:
            parent[child_id] = oid

def resolve_full_path(file_obj_id):
    obj = objects.get(file_obj_id, {})
    if obj.get("isa") != "PBXFileReference":
        return None
    path = obj.get("path")
    name = obj.get("name")
    source_tree = obj.get("sourceTree", "<group>")

    leaf = path or name
    if not leaf:
        return None

    # Absolute path
    if leaf.startswith("/"):
        return Path(leaf).resolve()

    # Determine base
    if source_tree == "SOURCE_ROOT":
        base = xcodeproj_dir
    elif source_tree in ("<group>", None):
        base = None  # will compute via group chain
    else:
        # Unknown/virtual roots: treat as SOURCE_ROOT to best-effort resolve
        base = xcodeproj_dir

    parts = [leaf]

    # If <group>, walk up through groups accumulating 'path' or 'name'
    if source_tree in ("<group>", None):
        current = parent.get(file_obj_id)
        while current:
            g = objects.get(current, {})
            if not isinstance(g, dict): break
            g_path = g.get("path") or g.get("name")
            if g_path:
                parts.append(g_path)
            current = parent.get(current)

    p = Path(*reversed(parts))
    if base is None:
        base = xcodeproj_dir
    return (base / p).resolve()

# Collect referenced .swift paths
referenced = set()
for oid, obj in objects.items():
    if not isinstance(obj, dict): continue
    if obj.get("isa") != "PBXFileReference": continue

    path = obj.get("path") or obj.get("name")
    if not path: continue

    lkft = obj.get("lastKnownFileType") or obj.get("explicitFileType")
    is_swift = path.endswith(".swift") or lkft == "sourcecode.swift"
    if not is_swift: continue

    full = resolve_full_path(oid)
    if full:
        referenced.add(str(full))

# Walk disk for .swift files under the project directory
IGNORE_DIRS = re.compile(r"/(Pods|Carthage|\\.build|DerivedData|Build|build|\\.swiftpm|\\.git|node_modules)(/|$)")
on_disk = set()
for root, dirs, files in os.walk(xcodeproj_dir):
    # Prune ignored dirs
    pruned = []
    for d in list(dirs):
        if IGNORE_DIRS.search(os.path.join(root, d)):
            pruned.append(d)
    for d in pruned:
        dirs.remove(d)

    for f in files:
        if f.endswith(".swift"):
            on_disk.add(str(Path(root, f).resolve()))

orphans = sorted(on_disk - referenced)

if not orphans:
    print("✅ No orphan .swift files found.")
else:
    print("⚠️ Orphan .swift files (on disk but NOT referenced in the project):")
    for i, abs_path in enumerate(orphans, 1):
        try:
            rel = str(Path(abs_path).resolve().relative_to(xcodeproj_dir))
        except Exception:
            rel = abs_path
        print(f"{i}. ./{rel}")
    print("\nTip: Drag required files into Xcode (avoid copying if already tracked) or delete leftovers.")
PYCODE
"""
with open(script_path, "w") as f:
    f.write(bash_script)

import os, stat
st = os.stat(script_path)
os.chmod(script_path, st.st_mode | stat.S_IEXEC)

script_path
