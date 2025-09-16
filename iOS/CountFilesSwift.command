#!/bin/bash

readonly SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
readonly HOUND_DIR="$SCRIPT_DIR/Hound"
readonly HOUND_WIDGETS_DIR="$SCRIPT_DIR/HoundWidgets"
readonly HOUND_TESTS_DIR="$SCRIPT_DIR/HoundTests"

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

average_pair() {
  local first_value="$1"
  local second_value="$2"
  awk -v a="$first_value" -v b="$second_value" -v scale="$DECIMAL_PLACES" -v divisor="$HALF_DIVISOR" \
    'BEGIN { printf "%.*f", scale, (a + b) / divisor }'
}

gather_line_stats() {
  local directory="$1"
  local extension="$2"
  local -n count_ref="$3"
  local -n total_lines_ref="$4"
  local -n aggregate_lines_ref="$5"
  local -n ignored_names_ref="$6"

  count_ref=0
  total_lines_ref=0

  if [ ! -d "$directory" ]; then
    return
  fi

  local find_command=(find "$directory")

  if [ "${#ignored_names_ref[@]}" -gt 0 ]; then
    find_command+=("(" "-type" "d" "(")
    for idx in "${!ignored_names_ref[@]}"; do
      find_command+=("-name" "${ignored_names_ref[$idx]}")
      if [ "$idx" -lt $(( ${#ignored_names_ref[@]} - 1 )) ]; then
        find_command+=("-o")
      fi
    done
    find_command+=(")" "-prune" ")" "-o")
  fi

  find_command+=("(" "-type" "f" "-name" "*.${extension}" "-print0" ")")

  while IFS= read -r -d '' file_path; do
    local line_count
    line_count=$(wc -l < "$file_path")
    aggregate_lines_ref+=("$line_count")
    total_lines_ref=$((total_lines_ref + line_count))
    count_ref=$((count_ref + 1))
  done < <("${find_command[@]}")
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
  local -n all_lines_ref="$1"
  local count="${#all_lines_ref[@]}"

  if [ "$count" -eq 0 ]; then
    format_decimal 0
    return
  fi

  local IFS=$'\n'
  local sorted_lines=($(printf '%s\n' "${all_lines_ref[@]}" | sort -n))
  unset IFS

  local midpoint=$((count / HALF_DIVISOR))

  if (( count % HALF_DIVISOR == 1 )); then
    format_decimal "${sorted_lines[$midpoint]}"
    return
  fi

  average_pair "${sorted_lines[$((midpoint - 1))]}" "${sorted_lines[$midpoint]}"
}

declare -a swift_line_counts=()

hound_total_files=0
hound_total_lines=0

for index in "${!SWIFT_DIRECTORIES[@]}"; do
  directory="${SWIFT_DIRECTORIES[$index]}"
  label="${SWIFT_LABELS[$index]}"

  directory_file_count=0
  directory_line_total=0

  gather_line_stats "$directory" "$SWIFT_EXTENSION" directory_file_count directory_line_total swift_line_counts IGNORE_DIRECTORY_NAMES

  hound_total_files=$((hound_total_files + directory_file_count))
  hound_total_lines=$((hound_total_lines + directory_line_total))

  printf "%-${LABEL_WIDTH}s %6d (lines: %d)\n" "Swift files in ${label}:" "$directory_file_count" "$directory_line_total"
done

echo "$SEPARATOR"
printf "%-${LABEL_WIDTH}s %6d\n" "Total Swift files:" "$hound_total_files"
printf "%-${LABEL_WIDTH}s %6d\n" "Total Swift lines:" "$hound_total_lines"
printf "%-${LABEL_WIDTH}s %6s\n" "Mean lines per Swift file:" "$(calculate_mean "$hound_total_lines" "$hound_total_files")"
printf "%-${LABEL_WIDTH}s %6s\n" "Median lines per Swift file:" "$(calculate_median swift_line_counts)"

echo
printf "%s\n" "Press return to close..."
read

