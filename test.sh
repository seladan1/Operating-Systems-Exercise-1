#!/bin/bash
# =============================================================================
# Test Suite for Exercise 1 — grades.sh, users.sh and perms.sh
# Usage: bash test.sh   (run it yourself — nothing runs it for you on submission)
# =============================================================================

# ── Colour codes ───────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
RESET='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
GRADES="$SCRIPT_DIR/grades.sh"
USERS="$SCRIPT_DIR/users.sh"
PERMS="$SCRIPT_DIR/perms.sh"

PASS=0
FAIL=0

# Ensure the student scripts are executable
chmod +x "$GRADES" "$USERS" "$PERMS" 2>/dev/null

# All fixtures live in a private temp dir; tests also run from there, so the
# scripts must not depend on the current working directory.
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
cd "$TMP_DIR" || exit 1

# ── Helper functions ───────────────────────────────────────────────────────────

record_pass() {
    printf '  %bPASS%b  %s\n' "$GREEN" "$RESET" "$1"
    PASS=$((PASS + 1))
}

record_fail() {
    printf '  %bFAIL%b  %s\n' "$RED" "$RESET" "$1"
    FAIL=$((FAIL + 1))
}

# run <script> [args...] — sets OUT (stdout), ERR (stderr) and RC (exit code)
run() {
    OUT="$(bash "$@" 2>"$TMP_DIR/.stderr")"
    RC=$?
    ERR="$(cat "$TMP_DIR/.stderr")"
}

# assert_exit <expected> <actual> <test_name>
assert_exit() {
    if [ "$2" -eq "$1" ]; then
        record_pass "$3"
    else
        record_fail "$3  (expected exit $1, got $2)"
    fi
}

# assert_equals <expected> <actual> <test_name> — exact match, shows a diff
assert_equals() {
    if [ "$1" == "$2" ]; then
        record_pass "$3"
    else
        record_fail "$3"
        printf '         %bdiff (< expected, > yours):%b\n' "$YELLOW" "$RESET"
        diff <(printf '%s\n' "$1") <(printf '%s\n' "$2") | sed 's/^/         /'
    fi
}

# assert_contains <fixed_string> <haystack> <test_name>
assert_contains() {
    if printf '%s\n' "$2" | grep -qF -- "$1"; then
        record_pass "$3"
    else
        record_fail "$3  (expected to find: \"$1\")"
    fi
}

# assert_not_contains <fixed_string> <haystack> <test_name>
assert_not_contains() {
    if printf '%s\n' "$2" | grep -qF -- "$1"; then
        record_fail "$3  (should NOT contain: \"$1\")"
    else
        record_pass "$3"
    fi
}

# assert_empty <value> <test_name>
assert_empty() {
    if [ -z "$1" ]; then
        record_pass "$2"
    else
        record_fail "$2  (got: \"$(printf '%s' "$1" | head -3)\")"
    fi
}

# assert_not_empty <value> <test_name>
assert_not_empty() {
    if [ -n "$1" ]; then
        record_pass "$2"
    else
        record_fail "$2  (was empty)"
    fi
}

# assert_before <first_line> <second_line> <haystack> <test_name>
assert_before() {
    local a b
    a="$(printf '%s\n' "$3" | grep -nF -- "$1" | head -1 | cut -d: -f1)"
    b="$(printf '%s\n' "$3" | grep -nF -- "$2" | head -1 | cut -d: -f1)"
    if [ -n "$a" ] && [ -n "$b" ] && [ "$a" -lt "$b" ]; then
        record_pass "$4"
    else
        record_fail "$4"
    fi
}

# Format helpers — build expected lines exactly as the README specifies
grow() { printf '%-8s%-22s%-7s%s' "$1" "$2" "$3" "$4"; }
urow() { printf '%-16s%-8s%-24s%s' "$1" "$2" "$3" "$4"; }
prow() { printf '%-6s%-24s%s' "$1" "$2" "$3"; }

# ══════════════════════════════════════════════════════════════════════════════
# Fixtures
# ══════════════════════════════════════════════════════════════════════════════
cat > "$TMP_DIR/sample.csv" <<'EOF'
id,name,hw1,hw2,hw3,hw4,exam
2081,Noa Levi,90,85,,100,72
2093,Amit Cohen,60,70,65,80,48
2105,Dana Mizrahi,100,95,98,100,91
2110,Yossi Peretz,,,,,40
2117,Maya Shapiro,80,80,80,80,80
2131,Lior Friedman,55,60,50,65,52
2124,Omer Biton,70,65,,75,55
2140,Tamar Katz,85,90,95,,77
2152,Eden Azulay,60,65,70,60,50
EOF

cat > "$TMP_DIR/edge.csv" <<'EOF'
id,name,hw1,hw2,hw3,hw4,exam
3001,Avi Ron,100,100,100,100,100
3002,Bat Sheva Golan,0,0,0,0,0
3003,Gil Navon,,,,,95

3004,Rina Bar,73,0,81,,64
3005,Ziv Har,99,98,97,96,59
3006,Ella Tal,50,50,50,55,55
EOF

cat > "$TMP_DIR/avg.csv" <<'EOF'
id,name,hw1,hw2,hw3,hw4,exam
4001,Shira Levin,90,90,90,90,90
4004,Adi Sason,60,60,60,60,60
4002,Tom Erez,71,71,71,71,71
4003,Noam Gal,60,60,60,60,60
EOF

printf 'id,name,hw1,hw2,hw3,hw4,exam\n' > "$TMP_DIR/header_only.csv"

cat > "$TMP_DIR/passwd_sample" <<'EOF'
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
bin:x:2:2:bin:/bin:/usr/sbin/nologin
sys:x:3:3:sys:/dev:/usr/sbin/nologin
sync:x:4:65534:sync:/bin:/bin/sync
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
sshd:x:105:65534::/run/sshd:/usr/sbin/nologin
nobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin
systemd-network:x:998:998:systemd Network Management:/:/usr/sbin/nologin
postgres:x:999:999:PostgreSQL administrator:/var/lib/postgresql:/bin/bash
noa:x:1000:1000:Noa Levi,,,:/home/noa:/bin/bash
backup_bot:x:1002:1002:Backup Bot:/srv/backup:/bin/false
amit:x:10000:10000:Amit Cohen,,,:/home/amit:/usr/bin/zsh
dana:x:1001:1001:Dana Mizrahi,,,:/home/dana:/bin/bash
guest:x:1003:1003:Guest:/home/guest:/sbin/nologin
lab:x:1500:1500:Lab Account:/home/lab:/bin/sh
EOF

cat > "$TMP_DIR/passwd_test" <<'EOF'
root:x:0:0:root:/root:/bin/bash
nobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin
alice:x:2000:2000:Alice,,,:/home/alice:/bin/bash
bob:x:999:999:Bob:/home/bob:/bin/bash
carol:x:1000:1000:Carol:/home/carol:/usr/bin/fish
dave:x:20000:20000:Dave:/home/dave:/bin/bash
erin:x:3000:3000:Erin:/home/erin:/usr/bin/false
frank:x:100000:100000:Frank:/home/frank:/bin/bash
grace:x:1234:1234:Grace Hopper,Room 1,,:/home/grace:/bin/zsh
heidi:x:4000:4000:Heidi:/var/heidi:/sbin/nologin
ivan:x:900000:900000:Ivan:/home/ivan:/bin/false
EOF

cat > "$TMP_DIR/ls_test" <<'EOF'
total 64
-rwsr-xr-x 1 root root   68208 Feb  6  2024 passwd
-rwxr-xr-x 1 root root  125688 Apr  5  2024 ls
-rwxr-sr-x 1 root shadow 72184 Feb  6  2024 chage
drwxrwxrwt 18 root root   4096 Oct 21 09:12 tmp
lrwxrwxrwx 1 root root       7 Apr 22  2024 bin -> usr/bin
-rw-rw-rw- 1 noa  noa      220 Oct 20 14:02 shared notes.txt
-rwSr--r-- 1 noa  noa       12 Oct 21 08:30 weird
-rw-r--r-- 1 noa  noa     3771 Oct 20 14:02 .bashrc
-rwsrwsrwx 1 dana dana    1024 Oct 19 11:00 danger.sh
drwxr-x--- 2 noa  noa     4096 Oct 20 14:05 private
EOF

cat > "$TMP_DIR/ls_clean" <<'EOF'
total 12
-rw-r--r-- 1 noa noa  220 Oct 20 14:02 a.txt
lrwxrwxrwx 1 noa noa    5 Oct 20 14:03 link -> a.txt
drwxr-xr-x 2 noa noa 4096 Oct 20 14:04 my dir
-rwx------ 1 noa noa  512 Oct 20 14:05 run.sh
EOF

printf 'total 0\n' > "$TMP_DIR/ls_empty"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b════════════════════════════════════════════%b\n' "$BOLD" "$RESET"
printf '%b  Exercise 1 — Bash Scripting Test Suite     %b\n' "$BOLD" "$RESET"
printf '%b════════════════════════════════════════════%b\n\n' "$BOLD" "$RESET"

# ══════════════════════════════════════════════════════════════════════════════
printf '%b── 0. Rules ─────────────────────────────────%b\n' "$BOLD" "$RESET"

for f in "$GRADES" "$USERS" "$PERMS"; do
    name="$(basename "$f")"
    if [ ! -f "$f" ]; then
        record_fail "$name exists"
        continue
    fi
    record_pass "$name exists"

    # Ignore comment lines, then look for forbidden tools used as whole words
    if grep -v '^[[:space:]]*#' "$f" | grep -qwE 'awk|gawk|mawk|nawk|bc|dc|python|python3|perl|ruby|jq'; then
        record_fail "$name does not use forbidden tools (awk, bc, python, perl, ...)"
    else
        record_pass "$name does not use forbidden tools (awk, bc, python, perl, ...)"
    fi

    if head -1 "$f" | grep -q '^#!/bin/bash'; then
        record_pass "$name starts with #!/bin/bash"
    else
        record_fail "$name starts with #!/bin/bash"
    fi
done

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 1. grades.sh — argument handling ─────────%b\n' "$BOLD" "$RESET"

run "$GRADES"
assert_exit 1 "$RC" "No arguments → exit 1"
assert_not_empty "$ERR" "No arguments → usage message on stderr"
assert_empty "$OUT" "No arguments → nothing on stdout"

run "$GRADES" "$TMP_DIR/no_such_file.csv"
assert_exit 1 "$RC" "Non-existent file → exit 1"
assert_not_empty "$ERR" "Non-existent file → error message on stderr"

run "$GRADES" "$TMP_DIR/sample.csv" abc
assert_exit 1 "$RC" "Threshold 'abc' → exit 1"

run "$GRADES" "$TMP_DIR/sample.csv" 101
assert_exit 1 "$RC" "Threshold 101 → exit 1"

run "$GRADES" "$TMP_DIR/sample.csv" -5
assert_exit 1 "$RC" "Threshold -5 → exit 1"

run "$GRADES" "$TMP_DIR/sample.csv" 60 70
assert_exit 1 "$RC" "Too many arguments → exit 1"

run "$GRADES" -x "$TMP_DIR/sample.csv"
assert_exit 1 "$RC" "Unknown option -x → exit 1"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 2. grades.sh — computing final grades ────%b\n' "$BOLD" "$RESET"

run "$GRADES" "$TMP_DIR/sample.csv"
assert_exit 0 "$RC" "Sample file → exit 0"
assert_empty "$ERR" "Sample file → nothing on stderr"
assert_contains "$(grow ID NAME FINAL STATUS)" "$OUT" "Table header line"
assert_contains "$(grow 2117 "Maya Shapiro" 80 PASS)" "$OUT" "Simple case: all 80 → 80"
assert_contains "$(grow 2081 "Noa Levi" 71 PASS)" "$OUT" "Empty homework counts as 0 and averages are not truncated (Noa Levi → 71)"
assert_contains "$(grow 2110 "Yossi Peretz" 24 FAIL)" "$OUT" "All homework empty (Yossi Peretz → 24)"
assert_contains "$(grow 2152 "Eden Azulay" 56 PASS)" "$OUT" "Exactly .5 rounds up (Eden Azulay 55.5 → 56)"
assert_contains "$(grow 2093 "Amit Cohen" 56 PASS)" "$OUT" "Final equal to threshold is PASS (Amit Cohen 56)"
assert_contains "$(grow 2105 "Dana Mizrahi" 94 PASS)" "$OUT" "Rounds to nearest (Dana Mizrahi 93.9 → 94)"
assert_before "$(grow 2105 "Dana Mizrahi" 94 PASS)" "$(grow 2117 "Maya Shapiro" 80 PASS)" "$OUT" \
    "Sorted by final grade, descending"
assert_before "$(grow 2124 "Omer Biton" 54 FAIL)" "$(grow 2131 "Lior Friedman" 54 FAIL)" "$OUT" \
    "Equal grades are ordered by id ascending (Omer 2124 before Lior 2131)"

EXPECTED="$(cat <<EOF
$(grow ID NAME FINAL STATUS)
$(grow 2105 "Dana Mizrahi" 94 PASS)
$(grow 2117 "Maya Shapiro" 80 PASS)
$(grow 2140 "Tamar Katz" 73 PASS)
$(grow 2081 "Noa Levi" 71 PASS)
$(grow 2093 "Amit Cohen" 56 PASS)
$(grow 2152 "Eden Azulay" 56 PASS)
$(grow 2124 "Omer Biton" 54 FAIL)
$(grow 2131 "Lior Friedman" 54 FAIL)
$(grow 2110 "Yossi Peretz" 24 FAIL)

Students:  9
Average:   62.4
Highest:   94
Lowest:    24
Pass rate: 66.7% (6/9)
EOF
)"
assert_equals "$EXPECTED" "$OUT" "Full output for the sample file matches exactly"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 3. grades.sh — threshold & statistics ────%b\n' "$BOLD" "$RESET"

run "$GRADES" "$TMP_DIR/sample.csv" 70
assert_exit 0 "$RC" "Custom threshold 70 → exit 0"
assert_contains "$(grow 2093 "Amit Cohen" 56 FAIL)" "$OUT" "Threshold 70: Amit Cohen (56) now FAILs"
assert_contains "$(grow 2081 "Noa Levi" 71 PASS)" "$OUT" "Threshold 70: Noa Levi (71) still PASSes"
assert_contains "Pass rate: 44.4% (4/9)" "$OUT" "Threshold 70: pass rate"

run "$GRADES" "$TMP_DIR/sample.csv" 0
assert_contains "Pass rate: 100.0% (9/9)" "$OUT" "Threshold 0: everybody passes"

run "$GRADES" "$TMP_DIR/sample.csv" 100
assert_contains "Pass rate: 0.0% (0/9)" "$OUT" "Threshold 100: nobody passes"

run "$GRADES" "$TMP_DIR/edge.csv"
EXPECTED="$(cat <<EOF
$(grow ID NAME FINAL STATUS)
$(grow 3001 "Avi Ron" 100 PASS)
$(grow 3005 "Ziv Har" 74 PASS)
$(grow 3003 "Gil Navon" 57 PASS)
$(grow 3004 "Rina Bar" 54 FAIL)
$(grow 3006 "Ella Tal" 54 FAIL)
$(grow 3002 "Bat Sheva Golan" 0 FAIL)

Students:  6
Average:   56.5
Highest:   100
Lowest:    0
Pass rate: 50.0% (3/6)
EOF
)"
assert_exit 0 "$RC" "Edge-case file → exit 0"
assert_equals "$EXPECTED" "$OUT" "Edge cases: 0, 100, empty line, all-empty homework, ties"

run "$GRADES" "$TMP_DIR/avg.csv" 75
assert_contains "Average:   70.3" "$OUT" "Average 70.25 is rounded half-up to 70.3"
assert_contains "Pass rate: 25.0% (1/4)" "$OUT" "Pass rate with one decimal (25.0%)"
assert_contains "Lowest:    60" "$OUT" "Lowest grade"

run "$GRADES" "$TMP_DIR/header_only.csv"
assert_exit 0 "$RC" "Header-only file → exit 0"
assert_equals "No students found." "$OUT" "Header-only file → 'No students found.'"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 4. grades.sh — CSV output (-o) ───────────%b\n' "$BOLD" "$RESET"

rm -f "$TMP_DIR/out.csv"
run "$GRADES" -o "$TMP_DIR/out.csv" "$TMP_DIR/sample.csv"
assert_exit 0 "$RC" "-o out.csv → exit 0"
assert_empty "$ERR" "-o out.csv → nothing on stderr"
if [ -f "$TMP_DIR/out.csv" ]; then
    record_pass "-o out.csv creates the file"
else
    record_fail "-o out.csv creates the file"
fi
EXPECTED="$(cat <<'EOT'
id,name,final,status
2105,Dana Mizrahi,94,PASS
2117,Maya Shapiro,80,PASS
2140,Tamar Katz,73,PASS
2081,Noa Levi,71,PASS
2093,Amit Cohen,56,PASS
2152,Eden Azulay,56,PASS
2124,Omer Biton,54,FAIL
2131,Lior Friedman,54,FAIL
2110,Yossi Peretz,24,FAIL
EOT
)"
assert_equals "$EXPECTED" "$(cat "$TMP_DIR/out.csv" 2>/dev/null)" "CSV file content matches exactly"
EXPECTED="$(cat <<EOT
Results written to $TMP_DIR/out.csv

Students:  9
Average:   62.4
Highest:   94
Lowest:    24
Pass rate: 66.7% (6/9)
EOT
)"
assert_equals "$EXPECTED" "$OUT" "stdout with -o: confirmation line + statistics, no table"

printf 'old content\n' > "$TMP_DIR/out70.csv"
run "$GRADES" -o "$TMP_DIR/out70.csv" "$TMP_DIR/sample.csv" 70
assert_contains "2093,Amit Cohen,56,FAIL" "$(cat "$TMP_DIR/out70.csv" 2>/dev/null)" "-o works together with a threshold"
assert_not_contains "old content" "$(cat "$TMP_DIR/out70.csv" 2>/dev/null)" "-o overwrites an existing file"

run "$GRADES" -o
assert_exit 1 "$RC" "-o without a value → exit 1"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 5. users.sh — filtering & sorting ────────%b\n' "$BOLD" "$RESET"

run "$USERS" -f "$TMP_DIR/passwd_sample"
EXPECTED="$(cat <<EOF
$(urow USERNAME UID HOME SHELL)
$(urow noa 1000 /home/noa /bin/bash)
$(urow dana 1001 /home/dana /bin/bash)
$(urow lab 1500 /home/lab /bin/sh)
$(urow amit 10000 /home/amit /usr/bin/zsh)
Total: 4 users
EOF
)"
assert_exit 0 "$RC" "Sample passwd file → exit 0"
assert_empty "$ERR" "Sample passwd file → nothing on stderr"
assert_equals "$EXPECTED" "$OUT" "Full output for the sample passwd file matches exactly"

run "$USERS" -f "$TMP_DIR/passwd_test"
assert_not_contains "nobody" "$OUT" "'nobody' (UID 65534, nologin) is excluded"
assert_not_contains "bob" "$OUT" "UID 999 is excluded even with /bin/bash"
assert_contains "$(urow carol 1000 /home/carol /usr/bin/fish)" "$OUT" "UID exactly 1000 is included"
assert_not_contains "erin" "$OUT" "/usr/bin/false is excluded"
assert_not_contains "heidi" "$OUT" "/sbin/nologin is excluded"
assert_before "$(urow grace 1234 /home/grace /bin/zsh)" "$(urow dave 20000 /home/dave /bin/bash)" "$OUT" \
    "UIDs are sorted numerically (1234 before 20000)"
assert_before "$(urow dave 20000 /home/dave /bin/bash)" "$(urow frank 100000 /home/frank /bin/bash)" "$OUT" \
    "UIDs are sorted numerically (20000 before 100000)"
EXPECTED="$(cat <<EOF
$(urow USERNAME UID HOME SHELL)
$(urow carol 1000 /home/carol /usr/bin/fish)
$(urow grace 1234 /home/grace /bin/zsh)
$(urow alice 2000 /home/alice /bin/bash)
$(urow dave 20000 /home/dave /bin/bash)
$(urow frank 100000 /home/frank /bin/bash)
Total: 5 users
EOF
)"
assert_equals "$EXPECTED" "$OUT" "Full output for a second passwd file matches exactly"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 6. users.sh — options ────────────────────%b\n' "$BOLD" "$RESET"

EXPECTED="$(cat <<EOF
$(urow USERNAME UID HOME SHELL)
$(urow alice 2000 /home/alice /bin/bash)
$(urow dave 20000 /home/dave /bin/bash)
$(urow frank 100000 /home/frank /bin/bash)
Total: 3 users
EOF
)"
run "$USERS" -f "$TMP_DIR/passwd_test" -s /bin/bash
assert_equals "$EXPECTED" "$OUT" "-s /bin/bash shows only bash users"

run "$USERS" -s /bin/bash -f "$TMP_DIR/passwd_test"
assert_equals "$EXPECTED" "$OUT" "Options work in any order (-s before -f)"

EXPECTED="$(cat <<EOF
$(urow USERNAME UID HOME SHELL)
Total: 0 users
EOF
)"
run "$USERS" -f "$TMP_DIR/passwd_test" -s /usr/bin/zsh
assert_exit 0 "$RC" "No matching users → exit 0"
assert_equals "$EXPECTED" "$OUT" "-s must match the shell exactly (/usr/bin/zsh ≠ /bin/zsh)"

run "$USERS" -f "$TMP_DIR/passwd_test" -s /bin/false
assert_equals "$EXPECTED" "$OUT" "-s /bin/false still shows nobody (not a login shell)"

run "$USERS" -f "$TMP_DIR/no_such_passwd"
assert_exit 1 "$RC" "Non-existent passwd file → exit 1"
assert_not_empty "$ERR" "Non-existent passwd file → error message on stderr"
assert_empty "$OUT" "Non-existent passwd file → nothing on stdout"

run "$USERS" -x
assert_exit 1 "$RC" "Unknown option -x → exit 1"

run "$USERS" -s
assert_exit 1 "$RC" "-s without a value → exit 1"

run "$USERS" -f "$TMP_DIR/passwd_test" extra
assert_exit 1 "$RC" "Unexpected extra argument → exit 1"

# Default file: the real /etc/passwd of the machine running the tests
run "$USERS"
EXPECTED_COUNT="$(awk -F: '$3 >= 1000 && $7 !~ /\/(nologin|false)$/' /etc/passwd | wc -l | tr -d ' ')"
assert_exit 0 "$RC" "No -f → reads /etc/passwd, exit 0"
assert_equals "Total: $EXPECTED_COUNT users" "$(printf '%s\n' "$OUT" | tail -1)" \
    "No -f → total matches the real /etc/passwd"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 7. perms.sh — convert (mode A) ───────────%b\n' "$BOLD" "$RESET"

# check_mode <input> <octal> <symbolic> <test_name>
check_mode() {
    run "$PERMS" "$1"
    assert_equals "$(printf 'Octal:    %s\nSymbolic: %s' "$2" "$3")" "$OUT" "$4"
}

check_mode 754        754  rwxr-xr--  "754 → rwxr-xr--"
check_mode 000        000  ---------  "000 → ---------"
check_mode 0644       644  rw-r--r--  "0644 → octal printed as 644 (no special bits = 3 digits)"
check_mode 4755       4755 rwsr-xr-x  "4755 → rwsr-xr-x (setuid with x = s)"
check_mode 4644       4644 rwSr--r--  "4644 → rwSr--r-- (setuid without x = S)"
check_mode 2750       2750 rwxr-s---  "2750 → rwxr-s--- (setgid)"
check_mode 6711       6711 rws--s--x  "6711 → rws--s--x (setuid + setgid)"
check_mode 1777       1777 rwxrwxrwt  "1777 → rwxrwxrwt (sticky with x = t)"
check_mode 1776       1776 rwxrwxrwT  "1776 → rwxrwxrwT (sticky without x = T)"
check_mode 7777       7777 rwsrwsrwt  "7777 → rwsrwsrwt"
check_mode rw-r--r--  644  rw-r--r--  "rw-r--r-- → 644"
check_mode rwx------  700  rwx------  "rwx------ → 700"
check_mode rwsr-xr-x  4755 rwsr-xr-x  "rwsr-xr-x → 4755"
check_mode rwSr-Sr-T  7644 rwSr-Sr-T  "rwSr-Sr-T → 7644"
check_mode --s--x--t  5111 --s--x--t  "--s--x--t → 5111"
check_mode ---------  000  ---------  "--------- → 000 (a mode that starts with '-')"
check_mode -w--w--w-  222  -w--w--w-  "-w--w--w- → 222 (a mode that starts with '-')"

run "$PERMS" 754
assert_empty "$ERR" "Valid mode → stderr is empty"
assert_exit 0 "$RC" "Valid mode → exit 0"

for bad in 8 75 77777 0x7 rwxrwxrw rwxrwxrwxr xwr------ rwtr-xr-x rwxrwxrws abc; do
    run "$PERMS" "$bad"
    if [ "$RC" -eq 1 ] && [ -z "$OUT" ]; then
        record_pass "Invalid mode '$bad' → exit 1, no stdout"
    else
        record_fail "Invalid mode '$bad' → exit 1, no stdout  (got exit $RC)"
    fi
done

run "$PERMS"
assert_exit 1 "$RC" "No arguments → exit 1"
assert_empty "$OUT" "No arguments → nothing on stdout"
assert_not_empty "$ERR" "No arguments → usage message on stderr"

run "$PERMS" 755 644
assert_exit 1 "$RC" "Two modes → exit 1"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 8. perms.sh — umask (mode B) ─────────────%b\n' "$BOLD" "$RESET"

# check_umask <umask> <file_oct> <file_sym> <dir_oct> <dir_sym> <test_name>
check_umask() {
    run "$PERMS" -u "$1"
    assert_equals "$(printf 'umask:     %s\nNew file:  %s %s\nNew dir:   %s %s' "$1" "$2" "$3" "$4" "$5")" \
        "$OUT" "$6"
}

check_umask 022 644 rw-r--r-- 755 rwxr-xr-x "umask 022 → file 644, dir 755"
check_umask 027 640 rw-r----- 750 rwxr-x--- "umask 027 → file 640, dir 750"
check_umask 077 600 rw------- 700 rwx------ "umask 077 → file 600, dir 700"
check_umask 000 666 rw-rw-rw- 777 rwxrwxrwx "umask 000 → file 666, dir 777"
check_umask 777 000 --------- 000 --------- "umask 777 → file 000, dir 000"
check_umask 033 644 rw-r--r-- 744 rwxr--r-- "umask 033 → file 644, not 633 (bit by bit, not subtraction)"
check_umask 135 642 rw-r---w- 642 rw-r---w- "umask 135 → file 642, dir 642"

run "$PERMS" -u 022
assert_empty "$ERR" "Valid umask → stderr is empty"
assert_exit 0 "$RC" "Valid umask → exit 0"

for bad in 22 0022 088 abc; do
    run "$PERMS" -u "$bad"
    if [ "$RC" -eq 1 ] && [ -z "$OUT" ]; then
        record_pass "Invalid umask '$bad' → exit 1, no stdout"
    else
        record_fail "Invalid umask '$bad' → exit 1, no stdout  (got exit $RC)"
    fi
done

run "$PERMS" -u
assert_exit 1 "$RC" "-u without a value → exit 1"

run "$PERMS" -u 022 extra
assert_exit 1 "$RC" "-u with an extra argument → exit 1"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b── 9. perms.sh — audit (mode C) ─────────────%b\n' "$BOLD" "$RESET"

run "$PERMS" -l "$TMP_DIR/ls_test"
EXPECTED="$(cat <<EOT
$(prow MODE NAME WARNINGS)
$(prow 4755 passwd SETUID)
$(prow 2755 chage SETGID)
$(prow 1777 tmp WORLD-WRITABLE)
$(prow 666 "shared notes.txt" WORLD-WRITABLE)
$(prow 4644 weird SETUID)
$(prow 6777 danger.sh SETUID,SETGID,WORLD-WRITABLE)
Flagged: 6 of 9 entries
EOT
)"
assert_exit 0 "$RC" "Listing → exit 0"
assert_empty "$ERR" "Listing → stderr is empty"
assert_equals "$EXPECTED" "$OUT" "Listing → exact output"
assert_contains "$(prow 666 "shared notes.txt" WORLD-WRITABLE)" "$OUT" "Name with a space is printed in full"
assert_contains "$(prow 6777 danger.sh SETUID,SETGID,WORLD-WRITABLE)" "$OUT" "Several warnings, in order, comma-separated"
assert_contains "$(prow 4644 weird SETUID)" "$OUT" "S (setuid without x) counts as SETUID"
assert_not_contains "bin" "$OUT" "Symbolic link is skipped"
assert_not_contains "total" "$OUT" "The total line is skipped"
assert_contains "Flagged: 6 of 9 entries" "$OUT" "Entry count excludes total and links"

run "$PERMS" -l "$TMP_DIR/ls_clean"
EXPECTED="$(cat <<EOT
$(prow MODE NAME WARNINGS)
Flagged: 0 of 3 entries
EOT
)"
assert_equals "$EXPECTED" "$OUT" "Nothing risky → header + Flagged: 0 of 3 entries"

run "$PERMS" -l "$TMP_DIR/ls_empty"
EXPECTED="$(cat <<EOT
$(prow MODE NAME WARNINGS)
Flagged: 0 of 0 entries
EOT
)"
assert_equals "$EXPECTED" "$OUT" "Empty directory listing → Flagged: 0 of 0 entries"

run "$PERMS" -l "$TMP_DIR/nope"
assert_exit 1 "$RC" "Missing listing file → exit 1"
assert_empty "$OUT" "Missing listing file → nothing on stdout"
assert_not_empty "$ERR" "Missing listing file → error on stderr"

run "$PERMS" -l
assert_exit 1 "$RC" "-l without a value → exit 1"

run "$PERMS" -l "$TMP_DIR/ls_test" extra
assert_exit 1 "$RC" "-l with an extra argument → exit 1"

# ══════════════════════════════════════════════════════════════════════════════
printf '\n%b────────────────────────────────────────────%b\n' "$BOLD" "$RESET"
TOTAL=$((PASS + FAIL))
printf '%bTest Results: %d / %d passed%b\n' "$BOLD" "$PASS" "$TOTAL" "$RESET"

if [ "$FAIL" -eq 0 ]; then
    printf '%bAll tests passed!%b\n\n' "$GREEN" "$RESET"
    exit 0
else
    printf '%b%d test(s) failed.%b\n\n' "$RED" "$FAIL" "$RESET"
    exit 1
fi
