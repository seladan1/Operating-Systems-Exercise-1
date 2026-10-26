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

# =============================================================================
# TODO: Implement this script according to Part2.md (Section 2.3: Behavior).
#
#   1. Set defaults: the passwd file is /etc/passwd, no shell filter.
#   2. Parse options with getopts:
#        -f <file>   read this file instead of /etc/passwd
#        -s <shell>  show only users whose shell is exactly <shell>
#      Unknown option or missing value → usage message on stderr, exit 1.
#      Then shift the options away: shift $((OPTIND - 1))
#   3. Any argument left after the options → usage message on stderr, exit 1.
#   4. If the file does not exist or is not readable → error on stderr, exit 1.
#   5. Keep only the real users:
#        - UID (3rd field) >= 1000
#        - shell (7th field) does NOT end with /nologin or /false
#        - if -s was given: shell is exactly the requested shell
#   6. Sort them NUMERICALLY by UID (careful: sort -t: -k3,3n, not just -k3).
#   7. Print the header and one row per user using EXACTLY:
#        printf '%-16s%-8s%-24s%s\n' "$user" "$uid" "$home" "$shell"
#   8. Print the summary line:  Total: N users
# =============================================================================
