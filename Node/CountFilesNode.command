#!/bin/bash

# Directory to scan: defaults to where the script is located
dir="$(cd "$(dirname "$0")" && pwd)"

# Extensions to count (hardcoded)
exts=("ts")

total=0
for ext in "${exts[@]}"; do
  count=$(find "$dir" \
    -type d \( -name "node_modules" -o -name "build" \) -prune -false \
    -o -type f -name "*.${ext}" \
    | wc -l | tr -d ' ')
  echo "Found $count .$ext files"
  total=$((total + count))
done

echo "Total files: $total"

# Keep Terminal open so you can see results
echo
echo "Press return to close..."
read

