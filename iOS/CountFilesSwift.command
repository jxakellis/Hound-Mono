#!/bin/bash

# Root directory = folder where script lives
root="$(cd "$(dirname "$0")" && pwd)"

# Directories to scan
hound_dir="$root/Hound"
widgets_dir="$root/HoundWidgets"
tests_dir="$root/HoundTests"

# Ignore these directories
ignore_dirs="( -name Pods )"

count_swift_files() {
  local dir="$1"
  if [ -d "$dir" ]; then
    find "$dir" \
      -type d $ignore_dirs -prune -false \
      -o -type f -name "*.swift" \
      | wc -l | tr -d ' '
  else
    echo 0
  fi
}

hound_count=$(count_swift_files "$hound_dir")
widgets_count=$(count_swift_files "$widgets_dir")
tests_count=$(count_swift_files "$tests_dir")
total=$((hound_count + widgets_count + tests_count))

echo "Swift files in Hound/:        $hound_count"
echo "Swift files in HoundWidgets/: $widgets_count"
echo "Swift files in HoundTests/:   $tests_count"
echo "--------------------------------"
echo "Total Swift files:             $total"

# Keep Terminal open
echo
echo "Press return to close..."
read


