#!/bin/bash
# =============================================================================
# Part 1: Gradebook Calculator
# Purpose:    Compute final course grades from a CSV gradebook and print a
#             sorted report followed by class statistics.
# Usage:      ./grades.sh [-o out.csv] <file.csv> [pass_threshold]
# Input:      CSV file whose first line is the header:
#               id,name,hw1,hw2,hw3,hw4,exam
# Exit codes: 0 = success
#             1 = usage error / unreadable file / invalid threshold
# =============================================================================

# =============================================================================
# TODO: Implement this script according to Part1.md (Section 1.3: Behavior).
#
#   1. Parse options with getopts. The only option is -o <out_file>.
#      Unknown option → usage message on stderr, exit 1.
#      Then shift the options away: shift $((OPTIND - 1))
#   2. Validate positional arguments: 1 or 2 are allowed.
#        $1 — the CSV file
#        $2 — pass threshold (optional, default 56 — use ${2:-56})
#      Wrong number → usage message on stderr, exit 1.
#   3. If the file does not exist or is not readable → error on stderr, exit 1.
#   4. If the threshold is not an integer between 0 and 100 → error on stderr,
#      exit 1.
#   5. Skip the header line (tail -n +2) and read the rest line by line with
#        while IFS=, read -r id name hw1 hw2 hw3 hw4 exam
#      Skip empty lines. Treat an empty homework field as 0 (${hw1:-0}).
#   6. For each student compute:
#        final = round( 0.4 × (hw1+hw2+hw3+hw4)/4  +  0.6 × exam )
#      using INTEGER arithmetic only (see "Integer arithmetic" in the README).
#      status = PASS if final >= threshold, otherwise FAIL.
#   7. If there are no students → print "No students found." and exit 0.
#   8. Sort by final grade (descending); equal grades by id (ascending).
#   9. Output the results:
#        Mode A (no -o): the table header and one row per student, EXACTLY:
#          printf '%-8s%-22s%-7s%s\n' "$id" "$name" "$final" "$status"
#        Mode B (-o out_file): write out_file as CSV (header id,name,final,status
#          + sorted rows), and print "Results written to <out_file>" instead of
#          the table.
#  10. Print an empty line and then the statistics block:
#        Students:  N
#        Average:   X.X
#        Highest:   N
#        Lowest:    N
#        Pass rate: X.X% (P/N)
# =============================================================================
