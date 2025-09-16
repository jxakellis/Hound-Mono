#!/bin/bash
set -euo pipefail

readonly COMMANDS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_ROOT="$(cd "$COMMANDS_DIR/.." && pwd)"
readonly IOS_DIR="$REPO_ROOT/iOS"
readonly HOUND_DIR="$IOS_DIR/Hound"
readonly HOUND_WIDGETS_DIR="$IOS_DIR/HoundWidgets"
readonly HOUND_TESTS_DIR="$IOS_DIR/HoundTests"

readonly -a SWIFT_DIRECTORIES=(
  "$HOUND_DIR"
  "$HOUND_WIDGETS_DIR"
  "$HOUND_TESTS_DIR"
)
readonly -a SWIFT_LABELS=(
  "Hound/"
  "HoundWidgets/"
  "HoundTests/"
)
readonly -a IGNORE_DIRECTORY_NAMES=("Pods")
readonly SWIFT_EXTENSION="swift"
readonly DECIMAL_PLACES=2
readonly HALF_DIVISOR=2
readonly LABEL_WIDTH=32
readonly SEPARATOR="----------------------------------------------"

format_decimal() {
  local value="$1"
  LC_NUMERIC=C printf "%.*f" "$DECIMAL_PLACES" "$value"
}

gather_line_stats() {
  local directory="$1"
  local extension="$2"
  local file_count=0
  local total_lines=0

  if [ ! -d "$directory" ]; then
    line_stats_file_count=$file_count
    line_stats_line_total=$total_lines
    return
  fi

  local find_command=(find "$directory")

  if [ "${#IGNORE_DIRECTORY_NAMES[@]}" -gt 0 ]; then
    find_command+=("(" "-type" "d" "(")
    for idx in "${!IGNORE_DIRECTORY_NAMES[@]}"; do
      find_command+=("-name" "${IGNORE_DIRECTORY_NAMES[$idx]}")
      if [ "$idx" -lt $(( ${#IGNORE_DIRECTORY_NAMES[@]} - 1 )) ]; then
        find_command+=("-o")
      fi
    done
    find_command+=(")" "-prune" ")" "-o")
  fi

  find_command+=("(" "-type" "f" "-name" "*.${extension}" "-print0" ")")

  while IFS= read -r -d '' file_path; do
    local line_count
    line_count=$(wc -l < "$file_path")
    swift_line_counts+=("$line_count")
    total_lines=$((total_lines + line_count))
    file_count=$((file_count + 1))
  done < <("${find_command[@]}")

  line_stats_file_count=$file_count
  line_stats_line_total=$total_lines
}

calculate_mean() {
  local total_lines="$1"
  local file_count="$2"

  if [ "$file_count" -eq 0 ]; then
    format_decimal 0
    return
  fi

  awk -v total="$total_lines" -v count="$file_count" -v scale="$DECIMAL_PLACES" \
    'BEGIN { printf "%.*f", scale, total / count }'
}

calculate_median() {
  if [ "$#" -eq 0 ]; then
    format_decimal 0
    return
  fi

  printf '%s\n' "$@" | sort -n | awk \
    -v count="$#" \
    -v scale="$DECIMAL_PLACES" \
    -v half="$HALF_DIVISOR" \
    'BEGIN { idx = 0 }
     { values[NR] = $1 }
     END {
       if (count == 0) {
         printf "%.*f", scale, 0
       } else if (count % half == 1) {
         idx = int(count / half) + 1
         printf "%.*f", scale, values[idx]
       } else {
         idx = int(count / half)
         printf "%.*f", scale, (values[idx] + values[idx + 1]) / half
       }
     }'
}

declare -a swift_line_counts=()

line_stats_file_count=0
line_stats_line_total=0
hound_total_files=0
hound_total_lines=0

for index in "${!SWIFT_DIRECTORIES[@]}"; do
  directory="${SWIFT_DIRECTORIES[$index]}"
  label="${SWIFT_LABELS[$index]}"

  directory_file_count=0
  directory_line_total=0

  gather_line_stats "$directory" "$SWIFT_EXTENSION"
  directory_file_count=$line_stats_file_count
  directory_line_total=$line_stats_line_total

  hound_total_files=$((hound_total_files + directory_file_count))
  hound_total_lines=$((hound_total_lines + directory_line_total))

  printf "%-${LABEL_WIDTH}s %6d (lines: %d)\n" "Swift files in ${label}:" "$directory_file_count" "$directory_line_total"
done

echo "$SEPARATOR"
printf "%-${LABEL_WIDTH}s %6d\n" "Total Swift files:" "$hound_total_files"
printf "%-${LABEL_WIDTH}s %6d\n" "Total Swift lines:" "$hound_total_lines"
printf "%-${LABEL_WIDTH}s %6s\n" "Mean lines per Swift file:" "$(calculate_mean "$hound_total_lines" "$hound_total_files")"
printf "%-${LABEL_WIDTH}s %6s\n" "Median lines per Swift file:" "$(calculate_median "${swift_line_counts[@]}")"

echo
printf "%s\n" "Press return to close..."
read
