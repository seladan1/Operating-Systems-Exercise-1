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

# ── 0. Conversion functions ───────────────────────────────────────────────────
# Function: Convert a single octal digit (0-7) to a 3-character rwx string.
digit_to_triplet() {
    local d="$1"
    local r w x

    # Check Read (4)
    if [ $(( d / 4 )) -eq 1 ]; then
        r="r";
    else
        r="-";
    fi

    # Check Write (2)
    if [ $(( d / 2 % 2 )) -eq 1 ]; then
        w="w";
    else
        w="-";
    fi

    # Check Execute (1)
    if [ $(( d % 2 )) -eq 1 ]; then
        x="x";
    else
        x="-";
    fi

    echo "$r$w$x"
}

# Function: Convert a 3-character rwx string to a single octal digit.
triplet_to_digit() {
    local triplet="$1"
    local sum=0

    # Extract each of the 3 chars
    local c1=$(echo "$triplet" | cut -c1)
    local c2=$(echo "$triplet" | cut -c2)
    local c3=$(echo "$triplet" | cut -c3)

    # Check read permission
    if [ "$c1" = "r" ]; then
        sum=$((sum + 4));
    fi

    # Check write permission
    if [ "$c2" = "w" ]; then
        sum=$((sum + 2));
    fi

    # Check execute permission. Lowercase 's' or 't' means the execute bit is ON.
    if [ "$c3" = "x" ] || [ "$c3" = "s" ] || [ "$c3" = "t" ]; then
        sum=$((sum + 1));
    fi

    echo "$sum"
}

# Function: Convert an octal mode (3 or 4 digits) to a 9-character symbolic string.
octal_to_symbolic() {
    local octal="$1"

    # Pad to 4 digits if it's only 3 digits long
    if [ ${#octal} -eq 3 ]; then
        octal=0"$octal"
    fi

    # Extract the 4 digits
    local special=$(echo "$octal" | cut -c1)
    local owner=$(echo "$octal" | cut -c2)
    local group=$(echo "$octal" | cut -c3)
    local other=$(echo "$octal" | cut -c4)

    # Convert the digits to triplets
    local owner_sym=$(digit_to_triplet "$owner")
    local group_sym=$(digit_to_triplet "$group")
    local other_sym=$(digit_to_triplet "$other")

    # Combine them into a 9-character string
    local full_sym="${owner_sym}${group_sym}${other_sym}"

    # Handle special bits (Setuid=4, Setgid=2, Sticky=1)
    # Check Setuid (4): affects the 3rd character
    if [ $(( special / 4 )) -eq 1 ]; then
        local char3=$(echo "$full_sym" | cut -c3)
        if [ "$char3" = "x" ]; then
            char3="s"
        else
            char3="S"
        fi
        # Rebuild the string with the new 3rd character
        full_sym="$(echo "$full_sym" | cut -c1-2)$char3$(echo "$full_sym" | cut -c4-9)"
    fi

    # Check Setgid (2): affects the 6th character
    if [ $(( special / 2 % 2 )) -eq 1 ]; then
        local char6=$(echo "$full_sym" | cut -c6)
        if [ "$char6" = "x" ]; then
            char6="s"
        else
            char6="S"
        fi
        # Rebuild the string with the new 6th character
        full_sym="$(echo "$full_sym" | cut -c1-5)$char6$(echo "$full_sym" | cut -c7-9)"
    fi

    # Check Sticky (1): affects the 9th character
    if [ $(( special % 2 )) -eq 1 ]; then
        local char9=$(echo "$full_sym" | cut -c9)
        if [ "$char9" = "x" ]; then
            char9="t"
        else
            char9="T"
        fi
        # Rebuild the string with the new 9th character
        full_sym="$(echo "$full_sym" | cut -c1-8)$char9"
    fi

    echo "$full_sym"
}

# Function: Convert a 9-character symbolic string to an octal mode (3 or 4 digits).
symbolic_to_octal() {
    local symbol="$1"
    local special=0

    # Calculating special value
    local char3=$(echo "$symbol" | cut -c3)
    if [ "$char3" = "s" ] || [ "$char3" = "S" ]; then
        special=$((special + 4));
    fi

    local char6=$(echo "$symbol" | cut -c6)
    if [ "$char6" = "s" ] || [ "$char6" = "S" ]; then
        special=$((special + 2));
    fi

    local char9=$(echo "$symbol" | cut -c9)
    if [ "$char9" = "t" ] || [ "$char9" = "T" ]; then
        special=$((special + 1));
    fi

    # Extracting triplets of permissions
    local owner=$(echo "$symbol" | cut -c1-3)
    local group=$(echo "$symbol" | cut -c4-6)
    local other=$(echo "$symbol" | cut -c7-9)

    # Converting each triplet to a digit
    local owner_oct=$(triplet_to_digit "$owner")
    local group_oct=$(triplet_to_digit "$group")
    local other_oct=$(triplet_to_digit "$other")

    # Building the final number
    local final_oct="${owner_oct}${group_oct}${other_oct}"

    # Add the special value if not 0
    if [ "$special" -ne 0 ]; then
        final_oct="${special}${final_oct}"
    fi

    echo "$final_oct"
}

# ── 1. Parse arguments ───────────────────────────────────────────────────
case "$1" in
    "-u")
        # Mode B: umask
        if [ $# -ne 2 ]; then
            echo "Usage: $0 <mode> | -u <umask> | -l <listing_file>" >&2
            exit 1
        fi

        umask="$2"
        mode_flag="B"
        ;;
    "-l")
        # Mode C: listing file
        if [ $# -ne 2 ]; then
            echo "Usage: $0 <mode> | -u <umask> | -l <listing_file>" >&2
            exit 1
        fi

        listing_file="$2"
        mode_flag="C"
        ;;
    *)
        # Mode A: convert mode
        if [ $# -ne 1 ]; then
            echo "Usage: $0 <mode> | -u <umask> | -l <listing_file>" >&2
            exit 1
        fi

        mode_val="$1"
        mode_flag="A"
        ;;
esac

# ── 2. Mode A: convert mode ───────────────────────────────────────────────────
if [ "$mode_flag" = "A" ]; then

    # Check if input is octal (3 or 4 digits from 0-7)
    if [[ "$mode_val" =~ ^[0-7]{3,4}$ ]]; then
        symbolic=$(octal_to_symbolic "$mode_val")
        # Normalize the output to 3 digits for octal
        octal=$(symbolic_to_octal "$symbolic")
    
    # Check if input is symbolic (9 characters from rwxstST- with allowed combinations)
    elif [[ "$mode_val" =~ ^[r-][w-][xsS-][r-][w-][xsS-][r-][w-][xtT-]$ ]]; then
        symbolic="$mode_val"
        octal=$(symbolic_to_octal "$mode_val")
        
    # Invalid mode
    else
        echo "Error: Invalid mode '$mode_val'" >&2
        exit 1
    fi

    # Print the results
    printf 'Octal:    %s\n' "$octal"
    printf 'Symbolic: %s\n' "$symbolic"
fi

# ── 3. Mode B: umask ───────────────────────────────────────────────────
if [ "$mode_flag" = "B" ]; then

    # Validate umask value
    if ! [[ "$umask" =~ ^[0-7]{3}$ ]]; then
        echo "Error: Invalid umask '$umask'" >&2
        exit 1
    fi

    dir_oct=""
    file_oct=""

    # Process each digit of the umask
    for i in 1 2 3; do
        # Extract the specific digit
        d=$(echo "$umask" | cut -c$i)

        # Directory digit: Simple subtraction from 7
        dir_d=$((7 - d))

        # File digit: Same as directory, but clear the execute bit (make it even)
        file_d=$dir_d
        if [ $(( dir_d % 2 )) -eq 1 ]; then
            file_d=$(( file_d - 1 ))
        fi

        # Append digits to build the full 3-digit octal strings
        dir_oct="${dir_oct}${dir_d}"
        file_oct="${file_oct}${file_d}"
    done

    # Get the symbolic versions
    dir_sym=$(octal_to_symbolic "$dir_oct")
    file_sym=$(octal_to_symbolic "$file_oct")

    # Print the results
    printf 'umask:     %s\n' "$umask"
    printf 'New file:  %s %s\n' "$file_oct" "$file_sym"
    printf 'New dir:   %s %s\n' "$dir_oct" "$dir_sym"

fi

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
