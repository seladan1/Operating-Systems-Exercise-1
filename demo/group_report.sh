#!/bin/bash
# =============================================================================
# Demo: Group Report
# Purpose:    List every group that a given user is a (secondary) member of.
# Usage:      ./group_report.sh [-f group_file] <username>
# Input:      A file in /etc/group format:  group_name:password:GID:user1,user2,...
# Output:     A header, one line per matching group, then a "Total:" line.
# Exit codes: 0 = success, 1 = usage error or unreadable file
# =============================================================================

GROUP_FILE="/etc/group"        # default value, can be overridden with -f

# ── 1. Parse options ──────────────────────────────────────────────────────────
while getopts "f:" opt; do
    case "$opt" in
        f) GROUP_FILE="$OPTARG" ;;
        *) echo "Usage: $0 [-f group_file] <username>" >&2
           exit 1 ;;
    esac
done
shift $((OPTIND - 1))

# ── 2. Validate positional arguments ──────────────────────────────────────────
if [ $# -ne 1 ]; then
    echo "Usage: $0 [-f group_file] <username>" >&2
    exit 1
fi
USER_NAME="$1"

# ── 3. Validate the input file ────────────────────────────────────────────────
if [ ! -f "$GROUP_FILE" ] || [ ! -r "$GROUP_FILE" ]; then
    echo "Error: cannot read file '$GROUP_FILE'" >&2
    exit 1
fi

# ── 4. Process the file line by line ──────────────────────────────────────────
printf '%-16s%s\n' "GROUP" "GID"
count=0
while IFS=: read -r group_name password gid members; do
    # Wrap both sides in commas so that "dan" does not match "danny"
    case ",$members," in
        *",$USER_NAME,"*)
            printf '%-16s%s\n' "$group_name" "$gid"
            count=$((count + 1))
            ;;
    esac
done < "$GROUP_FILE"

# ── 5. Summary ────────────────────────────────────────────────────────────────
echo "Total: $count groups"
exit 0
