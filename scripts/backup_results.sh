#!/usr/bin/env bash
#
# backup_results.sh - make a dated, compressed backup of a folder.
#
# Usage: backup_results.sh SOURCE_DIR BACKUP_DIR [KEEP]
#
# Creates BACKUP_DIR/<name>_YYYYmmdd_HHMMSS.tar.gz and deletes all but the
# newest KEEP archives (default 7). Safe to run from cron: it logs with
# timestamps, never runs twice at the same time, and never leaves a
# half-written archive behind.

set -euo pipefail

usage="Usage: $(basename "$0") SOURCE_DIR BACKUP_DIR [KEEP]"
src="${1:?$usage}"
dest="${2:?$usage}"
keep="${3:-7}"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

# only one copy at a time: a second run exits straight away
exec 9> "${TMPDIR:-/tmp}/backup_results.lock"
if ! flock -n 9; then
    log "another backup is still running; exiting"
    exit 0
fi

[[ -d "$src" ]] || { log "ERROR: $src is not a folder"; exit 1; }
mkdir -p "$dest"

base=$(basename "$src")
archive="$dest/${base}_$(date +%Y%m%d_%H%M%S).tar.gz"

# write to a temporary name, then rename: a failed run never looks complete
tar -czf "$archive.part" -C "$(dirname "$src")" "$base"
mv "$archive.part" "$archive"
log "created $archive ($(du -h "$archive" | cut -f1))"

# keep only the newest $keep archives
find "$dest" -maxdepth 1 -name "${base}_*.tar.gz" -printf '%T@ %p\n' \
    | sort -rn | tail -n +$(( keep + 1 )) | cut -d' ' -f2- \
    | while IFS= read -r old; do
        rm -f -- "$old"
        log "removed old backup $old"
    done
