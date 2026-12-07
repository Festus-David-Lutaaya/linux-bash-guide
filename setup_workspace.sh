#!/usr/bin/env bash
# Create (or reset) the course workspace at ~/course.
#
#   bash setup_workspace.sh            create ~/course if it does not exist
#   bash setup_workspace.sh --reset    delete ~/course and start again
#
# The lessons assume you work inside ~/course, so that mistakes never touch the
# original files in this repository.

set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
workspace="$HOME/course"

if [[ "${1:-}" == "--reset" && -d "$workspace" ]]; then
    echo "Removing $workspace"
    rm -rf "$workspace"
fi

if [[ -d "$workspace" ]]; then
    echo "$workspace already exists. Use --reset to start again."
    exit 0
fi

mkdir -p "$workspace"
cp -r "$repo_dir/data" "$workspace/data"
rm -f "$workspace/data/make_data.py"
cp -r "$repo_dir/scripts" "$workspace/scripts"

echo "Workspace ready: $workspace"
echo "Next:  cd ~/course"
