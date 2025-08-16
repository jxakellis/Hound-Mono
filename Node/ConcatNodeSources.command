#!/bin/bash
# Concatenate all .ts files in /Node/src (recursively) into all_ts_sources.txt
find "$(dirname "$0")/Node/src" -type f -name "*.ts" -print0 | xargs -0 cat > "$(dirname "$0")/all_ts_sources.txt"
[ $? -eq 0 ] && exit