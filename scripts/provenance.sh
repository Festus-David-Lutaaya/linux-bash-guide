#!/usr/bin/env bash
#
# provenance.sh - record when, where and with what an analysis was run.
#
# Usage: provenance.sh [--param name=value ...] > logs/run_info.txt
#
# Prints the date, user, machine, folder, git commit (if inside a git
# repository), the parameters given, and the versions of common tools.
# Add the tools your own analysis uses to the list below.

set -euo pipefail

params=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --param) params+=("$2"); shift 2 ;;
        *) echo "unknown argument: $1" >&2; exit 1 ;;
    esac
done

echo "run_date:    $(date -Iseconds)"
echo "user:        ${USER:-$(id -un)}"
echo "host:        $(hostname)"
echo "folder:      $PWD"

if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    commit=$(git rev-parse --short HEAD 2>/dev/null || echo "no commits")
    if [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then commit="$commit (uncommitted changes)"; fi
    echo "git_commit:  $commit"
else
    echo "git_commit:  not a git repository"
fi

for p in "${params[@]}"; do
    echo "param:       $p"
done

echo "versions:"
for tool in bash awk sort parallel snakemake python3; do
    if command -v "$tool" > /dev/null 2>&1; then
        case "$tool" in
            bash) v="$BASH_VERSION" ;;
            *)    v=$("$tool" --version 2>&1 | head -1) ;;
        esac
        printf "  %-10s %s\n" "$tool" "$v"
    else
        printf "  %-10s %s\n" "$tool" "not installed"
    fi
done
