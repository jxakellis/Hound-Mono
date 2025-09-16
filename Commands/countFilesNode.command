#!/bin/bash
set -euo pipefail

readonly COMMANDS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly REPO_ROOT="$(cd "$COMMANDS_DIR/.." && pwd)"
readonly DEFAULT_SCAN_DIR="$REPO_ROOT/Node"
readonly TYPESCRIPT_EXTENSION="ts"
readonly -a IGNORE_DIRECTORY_NAMES=("node_modules" "build")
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
    ts_line_counts+=("$line_count")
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

scan_root="$DEFAULT_SCAN_DIR"
if [ -n "${1:-}" ]; then
  if [ -d "$1" ]; then
    scan_root="$(cd "$1" && pwd)"
  else
    printf "%s\n" "⚠️  Provided directory '$1' does not exist. Falling back to: $scan_root"
  fi
fi

declare -a ts_line_counts=()

line_stats_file_count=0
line_stats_line_total=0
ts_file_count=0
ts_line_total=0

gather_line_stats "$scan_root" "$TYPESCRIPT_EXTENSION"
ts_file_count=$line_stats_file_count
ts_line_total=$line_stats_line_total

scan_label="$(basename "$scan_root")/"
printf "%-${LABEL_WIDTH}s %6d (lines: %d)\n" "TypeScript files in ${scan_label}:" "$ts_file_count" "$ts_line_total"

echo "$SEPARATOR"
printf "%-${LABEL_WIDTH}s %6d\n" "Total TypeScript files:" "$ts_file_count"
printf "%-${LABEL_WIDTH}s %6d\n" "Total TypeScript lines:" "$ts_line_total"
printf "%-${LABEL_WIDTH}s %6s\n" "Mean lines per TypeScript file:" "$(calculate_mean "$ts_line_total" "$ts_file_count")"
printf "%-${LABEL_WIDTH}s %6s\n" "Median lines per TypeScript file:" "$(calculate_median "${ts_line_counts[@]}")"

echo
printf "%s\n" "Press return to close..."
read
