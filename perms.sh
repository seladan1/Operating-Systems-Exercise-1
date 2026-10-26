#!/bin/bash
# =============================================================================
# Part 3: Permission Calculator
# Purpose:    Convert permission modes (octal <-> symbolic), show the effect of
#             a umask, and audit a saved `ls -l` listing for risky entries.
# Usage:      ./perms.sh <mode>
#             ./perms.sh -u <umask>
#             ./perms.sh -l <listing_file>
# Exit codes: 0 = success
#             1 = usage error / invalid mode or umask / unreadable file
# =============================================================================

# =============================================================================
# TODO: Implement this script according to Part3.md (Section 3.5: Behavior).
#
#   0. Write your conversion functions first (and test each one on its own):
#        - one octal digit  → rwx triplet     e.g. 5   → r-x
#        - one rwx triplet  → octal digit     e.g. r-x → 5
#        - octal mode       → symbolic        e.g. 4755 → rwsr-xr-x
#        - symbolic mode    → octal           e.g. rwsr-xr-x → 4755
#      A function returns a string with echo; catch it with $( ).
#   1. Look at $1 with case (NOT getopts: a mode like --------- starts with -):
#        -u   → mode B, exactly 2 arguments
#        -l   → mode C, exactly 2 arguments
#        *    → mode A, exactly 1 argument
#      Wrong number of arguments → usage message on stderr, exit 1.
#   2. Mode A: octal → convert to symbolic; symbolic → convert to octal;
#      neither → error on stderr, exit 1. Print EXACTLY:
#        printf 'Octal:    %s\n' "$octal"
#        printf 'Symbolic: %s\n' "$symbolic"
#      (3 octal digits without special bits, 4 digits with them.)
#   3. Mode B: the umask must be exactly 3 digits 0-7. Work bit by bit:
#      a bit stays if it is in 666 (file) / 777 (dir) and NOT in the umask.
#      Print EXACTLY:
#        printf 'umask:     %s\n' "$umask"
#        printf 'New file:  %s %s\n' "$file_octal" "$file_symbolic"
#        printf 'New dir:   %s %s\n' "$dir_octal" "$dir_symbolic"
#   4. Mode C: the file must exist and be readable. Print the header and one
#      row per flagged entry with EXACTLY:
#        printf '%-6s%-24s%s\n' "$octal" "$name" "$warnings"
#      Read with: while read -r perms links owner group size month day when name
#      Skip the "total" line and symbolic links (type l).
#      Warnings, in this order: SETUID,SETGID,WORLD-WRITABLE
#      Finish with:  Flagged: N of M entries
# =============================================================================
