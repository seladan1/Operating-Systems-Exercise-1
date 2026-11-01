#!/bin/bash
# =============================================================================
# Part 2: Who can actually log in?
# Purpose:    List the real human users on the system: UID >= 1000 and a shell
#             that is not nologin / false. Sorted numerically by UID.
# Usage:      ./users.sh [-f passwd_file] [-s shell]
# Input:      A file in /etc/passwd format (default: /etc/passwd)
#               username:password:UID:GID:info:home_dir:shell
# Exit codes: 0 = success
#             1 = usage error / unreadable file
# =============================================================================

# ── 1. Set defaults ──────────────────────────────────────────────────────────
PASSWD_FILE="/etc/passwd"        # default value, can be overridden with -f
SHELL_FILTER=""                  # default value, can be overridden with -s

# ── 2. Parse options ──────────────────────────────────────────────────────────
while getopts "f:s:" opt; do
    case "$opt" in
        f) PASSWD_FILE="$OPTARG" ;;
        s) SHELL_FILTER="$OPTARG" ;;
        *) echo "Usage: $0 [-f passwd_file] [-s shell]" >&2
           exit 1 ;;
    esac
done
shift $((OPTIND - 1))

# ── 3. Validate positional arguments ──────────────────────────────────────────
if [ $# -ne 0 ]; then
    echo "Usage: $0 [-f passwd_file] [-s shell]" >&2
    exit 1
fi

# ── 4. Validate the input file ────────────────────────────────────────────────
if [ ! -f "$PASSWD_FILE" ] || [ ! -r "$PASSWD_FILE" ]; then
    echo "Error: cannot read file '$PASSWD_FILE'" >&2
    exit 1
fi

# ── 5. Filter the users by UID and shell ───────────────────────────────────────
TMP_FILTERED="$(mktemp)"
TMP_SORTED="$(mktemp)"
trap 'rm -f "$TMP_FILTERED" "$TMP_SORTED"' EXIT

while IFS=: read -r username password uid gid info home shell; do
    # Filter by UID
    if [ "$uid" -lt 1000 ]; then
        continue
    fi

    # Filter by shell's ending
    case "$shell" in
        */nologin|*/false)
            continue
            ;;
    esac

    # Filter by shell exactly, if -s was given
    if [ -n "$SHELL_FILTER" ] && [ "$shell" != "$SHELL_FILTER" ]; then
        continue
    fi

    # Add the user to the temporary file
    echo "$username:$uid:$home:$shell" >> "$TMP_FILTERED"
done < "$PASSWD_FILE"

# ── 6. Sort the users by UID, ascending ───────────────────────────────────────
sort -t: -k2,2n "$TMP_FILTERED" > "$TMP_SORTED"

# ── 7. Print the table of users ───────────────────────────────────────────────
user="USERNAME"
uid="UID"
home="HOME"
shell="SHELL"
printf '%-16s%-8s%-24s%s\n' "$user" "$uid" "$home" "$shell"
count=0

while IFS=: read -r username uid home shell; do
    printf '%-16s%-8s%-24s%s\n' "$username" "$uid" "$home" "$shell"
    count=$((count + 1))
done < "$TMP_SORTED"

# ── 8. Print the summary line and exit ────────────────────────────────────────
echo "Total: $count users"

exit 0