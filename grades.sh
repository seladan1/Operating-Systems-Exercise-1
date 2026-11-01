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

OUT_FILE=""             # default output file

# ── 1. Parse options ──────────────────────────────────────────────────────────
while getopts "o:" opt; do
    case "$opt" in
        o) OUT_FILE="$OPTARG" ;;
        *) echo "Usage: $0 [-o out_file] <file.csv> [pass_threshold]" >&2
           exit 1 ;;
    esac
done
shift $((OPTIND - 1))

# ── 2. Validate positional arguments ──────────────────────────────────────────
if [ $# -ne 1 ] && [ $# -ne 2 ]; then
    echo "Usage: $0 [-o out_file] <file.csv> [pass_threshold]" >&2
    exit 1
fi
CSV_FILE="$1"
THRESHOLD="${2:-56}"

# ── 3. Validate the input file ────────────────────────────────────────────────
if [ ! -f "$CSV_FILE" ] || [ ! -r "$CSV_FILE" ]; then
    echo "Error: cannot read file '$CSV_FILE'" >&2
    exit 1
fi

# ── 4. Validate the threshold ────────────────────────────────────────────────
if ! [[ "$THRESHOLD" =~ ^[0-9]+$ ]] || [ "$THRESHOLD" -gt 100 ]; then
    echo "Error: invalid threshold '$THRESHOLD'" >&2
    exit 1
fi

# ── 5. Skip the header line and read the rest line by line ─────────────────────
TMP_CSV=$(mktemp)
TMP_PROCESSED=$(mktemp)
TMP_SORTED=$(mktemp)
trap 'rm -f "$TMP_CSV" "$TMP_PROCESSED" "$TMP_SORTED"' EXIT

student_count=0
pass_count=0
sum_final=0
highest_final=-1
lowest_final=101

tail -n +2 "$CSV_FILE" > "$TMP_CSV"
while IFS=, read -r id name hw1 hw2 hw3 hw4 exam; do
    # Skip empty lines
    if [ -z "$id" ]; then
        continue
    fi

    student_count=$(( student_count + 1 ))

    hw1=${hw1:-0}
    hw2=${hw2:-0}
    hw3=${hw3:-0}
    hw4=${hw4:-0}

# ── 6. Calculate final grade and status ────────────────────────────────────────────────
    hw_sum=$(( hw1 + hw2 + hw3 + hw4 ))
    a=$(( hw_sum + 6*exam ))
    b=10
    final=$(( (2*a + b) / (2*b) ))
    
    if [ "$final" -ge "$THRESHOLD" ]; then
        status="PASS"
        pass_count=$(( pass_count + 1 ))
    else
        status="FAIL"
    fi

    sum_final=$(( sum_final + final ))
    if [ "$final" -gt "$highest_final" ]; then
        highest_final=$final
    fi
    if [ "$final" -lt "$lowest_final" ]; then
        lowest_final=$final
    fi

    echo "$id,$name,$final,$status" >> "$TMP_PROCESSED"

done < "$TMP_CSV"

# ── 7. If no students found ───────────────────────────────────────────────────
if [ "$student_count" -eq 0 ]; then
    echo "No students found."
    exit 0
fi

# ── 8. Sort by final grade (descending); equal grades by id (ascending) ──────────
sort -t, -k3,3nr -k1,1n "$TMP_PROCESSED" > "$TMP_SORTED"

# ── 9. Output the results ────────────────────────────────────────────────────────
if [ -z "$OUT_FILE" ]; then
    # Mode A: Print to screen
    id="ID"
    name="NAME"
    final="FINAL"
    status="STATUS"
    printf '%-8s%-22s%-7s%s\n' "$id" "$name" "$final" "$status"

    while IFS=, read -r id name final status; do
        printf '%-8s%-22s%-7s%s\n' "$id" "$name" "$final" "$status"
    done < "$TMP_SORTED"

else
    # Mode B: Write to CSV file
    echo "id,name,final,status" > "$OUT_FILE"
    cat "$TMP_SORTED" >> "$OUT_FILE"
    echo "Results written to $OUT_FILE"
fi

# ── 10. Print the statistics block ──────────────────────────────────────────────────
a1=$sum_final
a2=$pass_count
b=$student_count

# Calculate average value
avg_tenths=$(( (20*a1 + b) / (2*b) ))
avg_int=$(( avg_tenths / 10 ))
avg_remainder=$(( avg_tenths % 10 ))

# Calculate pass rate value
rate_tenths=$(( (20*a2*100 + b) / (2*b) ))
rate_int=$(( rate_tenths / 10 ))
rate_remainder=$(( rate_tenths % 10 ))

echo ""
echo "Students:  $student_count"
printf 'Average:   %d.%d\n' "$avg_int" "$avg_remainder"
echo "Highest:   $highest_final"
echo "Lowest:    $lowest_final"
printf 'Pass rate: %d.%d%% (%d/%d)\n' "$rate_int" "$rate_remainder" "$pass_count" "$student_count"

exit 0