# OS Course — Exercise 1: Bash Scripting

| | |
|---|---|
| **Deadline** | **Thursday, 5/11/2026 (November 5), 23:59** |
| **Submission** | Google Form. **The link will be published on the course Moodle page during the week of 25/10**. Nothing is tested when you submit, so **test your code yourself** before submitting ([Section 6](#6-testing-your-work)) |
| **Type** | Solo assignment |
| **Language** | Bash only |
| **TA** | Yoav Geva |
| **Questions** | The course forum on Moodle |
| **Deadline extensions** | Email yoav.geva.bari@gmail.com (see below) |

> **⚠️ Read ALL instructions (this file, [Part1.md](Part1.md), [Part2.md](Part2.md) and [Part3.md](Part3.md)) before you start coding.**

> **Working on Windows (WSL/Git Bash)?** If you see `\r: command not found` or `bad interpreter`, run this once after extracting the files:
> ```bash
> dos2unix test.sh grades.sh users.sh perms.sh demo/*.sh data/*
> ```
> (Install it with `sudo apt install dos2unix` if needed.)

**Submission:** upload your three scripts, `grades.sh`, `users.sh` and `perms.sh`, to the submission Google Form before the deadline. The link isn't ready yet: **it will be published on the course Moodle page during the week of 25/10**, long before the deadline. You don't need it to start working. **No tests run when you submit, and you get no feedback until grades are published.** Whether your code works is up to you to check before you submit. See [Section 7](#7-submission-and-grading).

**Deadline extensions:** email **yoav.geva.bari@gmail.com** with your **full name**, **ID**, **how many extra days** you need and a **short reason**. A request is approved unless you get a reply that rejects it. Reserve-duty students: see the reserve-duty arrangement (מתווה מילואים) on the course Moodle page.

**Questions:** ask **only on the course forum on Moodle**, so everyone sees the answer. Questions sent by email will not be answered. If you can answer someone else's question, go ahead!

---

## Table of Contents

1. [The Exercise](#1-the-exercise)
2. [What You Receive](#2-what-you-receive)
3. [Rules for All Parts](#3-rules-for-all-parts)
4. [Bash Toolbox](#4-bash-toolbox): tools you need that were not covered in class
5. [Walkthrough: the Demo Script](#5-walkthrough-the-demo-script)
6. [Testing Your Work](#6-testing-your-work)
7. [Submission and Grading](#7-submission-and-grading)
8. [Suggested Workflow](#8-suggested-workflow)
9. [Common Pitfalls](#9-common-pitfalls)
10. [About AI Usage](#10-about-ai-usage)

---

## 1. The Exercise

You will write **three command-line tools** in Bash:

| Part | Script | What it does | Instructions |
|---|---|---|---|
| **1** | `grades.sh` | Reads a CSV gradebook, computes each student's final grade, prints a sorted report with class statistics, and can save the results as a CSV file. | **[Part1.md](Part1.md)** |
| **2** | `users.sh` | Reads `/etc/passwd` and lists the human users who can actually log in to the machine. | **[Part2.md](Part2.md)** |
| **3** | `perms.sh` | A permission calculator: converts modes between octal and `rwx` form, shows what a umask does, and audits an `ls -l` listing for setuid, setgid and world-writable entries. | **[Part3.md](Part3.md)** |

**The three parts are independent.** They don't share any code or files, and you can solve them in any order. Part 2 is the shortest and the closest to the demo script, so it is a good warm-up. Part 3 needs **no new commands**: it is built on the permissions material from Session 1 and on tools you already use in Parts 1 and 2. The challenge there is the logic.

What you will practice: parsing text files, integer arithmetic, sorting, command-line options, functions, Linux permissions, and correct use of `stdout`, `stderr` and exit codes.

> **Some tools you need were not covered in class.** That is intentional: learning a new command from its `man` page and from examples is part of the exercise. [Section 4](#4-bash-toolbox) explains every one of them, and [Section 5](#5-walkthrough-the-demo-script) walks you through a working script that uses most of them.

---

## 2. What You Receive

```
├── README.md                  ← general instructions (this file)
├── Part1.md                   ← instructions for grades.sh
├── Part2.md                   ← instructions for users.sh
├── Part3.md                   ← instructions for perms.sh
├── grades.sh                  ← IMPLEMENT: Part 1 (starter template with TODOs)
├── users.sh                   ← IMPLEMENT: Part 2 (starter template with TODOs)
├── perms.sh                   ← IMPLEMENT: Part 3 (starter template with TODOs)
├── test.sh                    ← PROVIDED: automated tests, run them yourself
├── demo/
│   └── group_report.sh        ← PROVIDED: fully working demo script (study this!)
└── data/
    ├── grades_sample.csv      ← PROVIDED: example input for grades.sh
    ├── passwd_sample          ← PROVIDED: example input for users.sh
    ├── ls_sample              ← PROVIDED: example input for perms.sh -l
    └── group_sample           ← PROVIDED: example input for the demo
```

You implement **3 files**: `grades.sh`, `users.sh` and `perms.sh`. Don't rename them or move them.

The data files are **examples only**. The tests use other input files, with different names, values and numbers of lines. **Do not hardcode anything from the example files.**

---

## 3. Rules for All Parts

### 3.1 Allowed and forbidden tools

| ✅ Allowed | 🚫 Forbidden |
|---|---|
| Bash itself (variables, `if`, loops, functions, `$(( ))`, ...) | `awk` (and `gawk`, `mawk`, `nawk`) |
| Everything from the practice sessions | `bc`, `dc` |
| Everything in the [Bash Toolbox](#4-bash-toolbox) | `python`, `perl`, `ruby` |
| Other standard text tools: `tr`, `sed`, `uniq`, ... | `jq` |

**Using a forbidden tool fails the rules check in `test.sh`.** The check ignores comment lines, so mentioning a tool in a comment is fine. Bash arithmetic is integer-only on purpose: handling that correctly is part of Part 1.

### 3.2 General requirements

1. All scripts start with the line `#!/bin/bash`.
2. All scripts work **from any directory**. The tests run them from a temporary folder.
3. **Options come before positional arguments** (Parts 1 and 2): `./grades.sh -o out.csv grades.csv 60` ✓, but `./grades.sh grades.csv -o out.csv` ✗. This is how `getopts` works ([T12](#t12-getopts)).

### 3.3 Output channels and exit codes

```
             ┌─────────────┐ ──► stdout     the normal output (the report)
arguments ──►│ your script │ ──► stderr     error and usage messages ONLY
             └─────────────┘ ──► exit code  0 = success, 1 = error
```

| Situation | stdout | stderr | Exit code |
|---|---|---|---|
| Success | the report, **exactly** as specified | nothing | `0` |
| Any error | **nothing** | an error / usage message | `1` |

The tests compare `stdout` **character by character**. Never leave debug prints on `stdout`. While debugging, print to `stderr` instead (`echo "debug: x=$x" >&2`), and remove those lines before you submit.

---

## 4. Bash Toolbox

### 4.1 What you already know (from class)

| Topic | Commands / syntax | Session |
|---|---|---|
| Files & directories | `ls`, `cd`, `pwd`, `mkdir`, `cp`, `mv`, `cat`, `chmod +x` | 1 |
| Users and groups | `/etc/passwd` and `/etc/group` formats | 1 |
| Redirection | `>`, `>>`, `<`, `2>`, `<<` | 2 |
| Pipes | `cmd1 \| cmd2 \| cmd3` | 2 |
| Text tools | `wc -l/-w/-c`, `head -n N`, `tail -n N`, `grep -c/-i` | 2 |
| Variables & arguments | `X="value"`, `"$X"`, `$0`, `$1`, `$2`, ... | 2 |
| Arithmetic | `$[ expr ]`, `$(( expr ))` | 2 |
| Input | `read first second rest` | 2 |
| Conditions | `test`, `$?`, `-eq`, `-ge`, `=`, `!=`, `-z`, `-n`, `-e`, `-d` | 2 |
| Flow control | `if/then/else/fi`, `while`, `for`, functions | 2 |
| Command substitution | `$(ls)`, `$(seq 1 5)` | 2 |

### 4.2 New tools (not covered in class)

Each tool has a number (T1–T15) that the Part files refer to. Paste the examples into your terminal and play with them. For full details, see `man <command>`.

| # | Tool | Part 1 | Part 2 | Part 3 |
|---|---|:---:|:---:|:---:|
| [T1](#t1-test-operators) | `[ ]` and more `test` operators | ✓ | ✓ | ✓ |
| [T2](#t2-error-messages-and-exit-codes) | `>&2` and `exit N` | ✓ | ✓ | ✓ |
| [T3](#t3-counting-arguments) | `$#` | ✓ | ✓ | ✓ |
| [T4](#t4-default-values) | `${var:-default}` | ✓ | |  |
| [T5](#t5-integer-arithmetic) | Integer arithmetic and rounding | ✓ | | ✓ |
| [T6](#t6-printf) | `printf` | ✓ | ✓ | ✓ |
| [T7](#t7-reading-fields-with-ifs) | `while IFS=, read -r ...` | ✓ | ✓ | ✓ |
| [T8](#t8-tail-from-line-k) | `tail -n +2` | ✓ | |  |
| [T9](#t9-cut) | `cut` | | optional | ✓ |
| [T10](#t10-more-grep-options) | `grep -v`, `-E`, `-q` | | ✓ |  |
| [T11](#t11-sort) | `sort` | ✓ | ✓ |  |
| [T12](#t12-getopts) | `getopts` | ✓ | ✓ | ✗ (see Part3.md) |
| [T13](#t13-case) | `case` | optional | optional | ✓ |
| [T14](#t14-regex-check) | `[[ "$x" =~ regex ]]` | ✓ | | ✓ |
| [T15](#t15-temporary-files) | `mktemp` and `trap` | optional | optional |  |

---

#### T1. Test operators

`[ "$x" -ge 5 ]` is **exactly** `test "$x" -ge 5`. Put a space after `[` and before `]`.

| Operator | True when... |
|---|---|
| `-gt`, `-lt`, `-le`, `-ne` | integer `>`, `<`, `<=`, `!=` (you already know `-eq`, `-ge`) |
| `-f FILE` | FILE exists and is a regular file |
| `-r FILE` | FILE exists and is readable |
| `cmd1 && cmd2` | both succeed |
| `cmd1 \|\| cmd2` | at least one succeeds |

```bash
if [ ! -f "$FILE" ] || [ ! -r "$FILE" ]; then
    echo "Error: cannot read file '$FILE'" >&2
    exit 1
fi
```

---

#### T2. Error messages and exit codes

In class you saw `2>`, which **redirects** a command's error stream **into a file**. The opposite is `>&2`: it sends **your own message to the error stream**. `exit N` ends the script with exit code `N`, the value the caller later sees in `$?`.

```bash
echo "Usage: $0 <file>" >&2
exit 1
```

Try it: `bash -c 'echo oops >&2; exit 1'; echo "exit code: $?"`

---

#### T3. Counting arguments

```bash
if [ $# -ne 1 ]; then
    echo "Usage: $0 <file>" >&2
    exit 1
fi
```

---

#### T4. Default values

`${var:-default}` gives the value of `var`, or `default` if `var` is empty or unset.

```bash
NAME="${1:-World}"          # first argument, or "World" if none was given
echo "Hello $NAME"

x=""
echo $(( ${x:-0} + 5 ))     # 5. Without :-0 this becomes "$(( + 5 ))", a syntax error!
```

---

#### T5. Integer arithmetic

Bash arithmetic works **only with integers**. Division **drops the fraction**, and `%` gives the remainder:

```bash
echo $(( 7 / 2 ))     # 3   (not 3.5!)
echo $(( 7 % 2 ))     # 1
```

There is no `0.4` in Bash. To work with fractions, **rearrange the formula so you divide only once, at the very end.**

**Rounding to the nearest integer** (for non-negative `a`, `b`; exactly `.5` rounds **up**):

```
round(a / b)  =  (2*a + b) / (2*b)        ← integer division
```

```bash
# Average of 7, 8, 8 = 23/3 = 7.67 → 8
a=23; b=3
echo $(( (2 * a + b) / (2 * b) ))                     # 8
```

**One decimal place:** compute the value in *tenths* (10× the value), round it, then print the two parts:

```bash
# 23/3 = 7.666… → 7.7
a=23; b=3
tenths=$(( (20 * a + b) / (2 * b) ))                  # round(10 * a / b) = 77
printf '%d.%d\n' $(( tenths / 10 )) $(( tenths % 10 ))   # 7.7
```

> **Rule:** never divide or round in the middle of a calculation. Each intermediate division loses information.

---

#### T6. printf

`printf FORMAT ARGS...` prints the arguments according to the format. **It does not add a newline**, so write `\n` yourself.

| Format | Meaning | Example | Output |
|---|---|---|---|
| `%s` | string | `printf '%s\n' hi` | `hi` |
| `%d` | integer | `printf '%d\n' 42` | `42` |
| `%-6s` | left-aligned, padded to 6 chars | `printf '[%-6s]\n' ab` | `[ab    ]` |
| `%5s` | right-aligned, padded to 5 chars | `printf '[%5s]\n' ab` | `[   ab]` |
| `%%` | a literal `%` | `printf '%d%%\n' 50` | `50%` |

```bash
printf '%-10s%-5s%s\n' "NAME" "AGE" "CITY"
printf '%-10s%-5s%s\n' "Noa Levi" "23" "Haifa"
```
```
NAME      AGE  CITY
Noa Levi  23   Haifa
```

**Always quote the arguments** (`"$name"`): `Noa Levi` contains a space.

---

#### T7. Reading fields with IFS

You know `read first second rest`, which splits a line on spaces. The variable `IFS` (Internal Field Separator) selects **which character to split on**. Writing it right before `read` affects only that one command.

```bash
echo "Noa Levi,90,,100" | while IFS=, read -r name a b c; do
    echo "[$name] [$a] [$b] [$c]"
done
```
```
[Noa Levi] [90] [] [100]
```

- `IFS=,` splits on commas, so the space in `Noa Levi` is kept.
- An empty field (`,,`) gives an **empty** variable. Combine it with `${b:-0}` ([T4](#t4-default-values)).
- `-r` keeps backslashes as they are. Always use it.
- The **last** variable gets the rest of the line.

**To read a whole file**, redirect it into the loop:

```bash
while IFS=: read -r name password gid members; do
    echo "group $name has GID $gid"
done < /etc/group
```

---

#### T8. tail from line K

You know `tail -n 3` (the last 3 lines). With a **`+`**, `tail -n +K` prints everything **starting at line K**. It's perfect for skipping a header:

```bash
printf 'header\nrow1\nrow2\n' | tail -n +2        # row1, row2
```

---

#### T9. cut

```bash
line="noa:x:1000:1000:Noa Levi:/home/noa:/bin/bash"
echo "$line" | cut -d: -f3        # 1000
echo "$line" | cut -d: -f1,7      # noa:/bin/bash
```

`-d` sets the delimiter and `-f` selects the field numbers. You can use either `cut` or `IFS=: read` ([T7](#t7-reading-fields-with-ifs)) to split lines.

`-c` selects **characters** by position instead of fields (counting from 1):

```bash
echo "rwsr-xr-x" | cut -c3        # s
echo "rwsr-xr-x" | cut -c4-6      # r-x
echo "4755" | cut -c2-4           # 755
```

---

#### T10. More grep options

| Option / symbol | Meaning |
|---|---|
| `-v` | in**v**ert: print lines that do **not** match |
| `-E` | extended regex: allows `a\|b` (or), `+`, `?`, `( )` |
| `-q` | quiet: print nothing, only set the exit code (useful in `if`) |
| `^`, `$` | in the pattern: start / end of the line |

```bash
grep -v '^#' config.txt               # all lines that are not comments
grep -E '(cat|dog)$' animals.txt      # lines that end with "cat" or "dog"
if grep -q 'root' /etc/passwd; then echo "found"; fi
```

---

#### T11. sort

By default `sort` compares lines **as text, character by character**. That works for words, but **it's wrong for numbers**:

```bash
printf '9\n10\n100\n' | sort        # 10  100  9    ← text order!
printf '9\n10\n100\n' | sort -n     # 9   10   100  ← numeric order
```

| Option | Meaning |
|---|---|
| `-n` | numeric comparison |
| `-r` | reverse (descending) |
| `-t X` | fields are separated by the character `X` |
| `-k N,N` | sort by field `N` **only** |
| `-k N,Nnr` | sort by field `N`, numerically, descending (the flags apply to this key only) |

Several `-k` keys mean "sort by the first key, and if equal, by the second":

```bash
printf 'dan:70\nalice:95\nbob:70\n' | sort -t: -k2,2nr -k1,1
```
```
alice:95
bob:70
dan:70
```

That is, by score descending, with equal scores ordered by name.

> **⚠️** `-k2` means "from field 2 **to the end of the line**", while `-k2,2` means "field 2 only". Always use the `N,N` form.

---

#### T12. getopts

`getopts` is the built-in way to parse options like `-f file`. The standard pattern is:

```bash
FILE="/etc/group"            # default value
VERBOSE=0

while getopts "f:v" opt; do
    case "$opt" in
        f) FILE="$OPTARG" ;;      # -f takes a value → it is in $OPTARG
        v) VERBOSE=1 ;;           # -v is an on/off flag
        *) echo "Usage: $0 [-f file] [-v] <name>" >&2
           exit 1 ;;              # unknown option, or a missing value
    esac
done
shift $((OPTIND - 1))        # drop the parsed options → $1 = first non-option argument
```

- `"f:v"` lists the allowed letters. **A `:` after a letter means the option takes a value.**
- For an unknown option (`-x`) or a missing value (`-f` at the end), `getopts` prints its own error and sets `opt` to `?`, which is caught by `*)`.
- `getopts` stops at the first argument that is not an option. That's why options must come first.
- After the `shift`, `$#` counts only the remaining positional arguments.

---

#### T13. case

```bash
case "$filename" in
    *.txt)       echo "a text file" ;;
    *.sh|*.bash) echo "a script" ;;
    *)           echo "something else" ;;
esac
```

The patterns use the same `*` as in `cp *.txt`. Each branch ends with `;;`, and the block ends with `esac` (`case` backwards, like `fi`).

---

#### T14. Regex check

```bash
if [[ "$x" =~ ^[0-9]+$ ]]; then
    echo "$x is a non-negative integer"
fi
```

`^[0-9]+$` means: from the start (`^`) to the end (`$`), one or more (`+`) digits.

---

#### T15. Temporary files

`mktemp` creates a new empty file with a unique name and prints that name. `trap '...' EXIT` runs a command when the script ends, for any reason, which makes it ideal for cleanup:

```bash
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

sort data.txt > "$TMP"
wc -l < "$TMP"
```

Temporary files are the easiest way around "the pipe trap" ([Section 9](#9-common-pitfalls)).

---

## 5. Walkthrough: the Demo Script

Before you implement anything, study `demo/group_report.sh`. It is fully working and uses the same skeleton you need in Parts 1 and 2 and in mode C of Part 3: options → validation → reading a file line by line → output → exit code.

**What it does:** given a username, it lists every group in `/etc/group` that lists that user as a member.

### Full source code

```bash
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
```

### Step-by-step breakdown

| Step | Code | What to learn from it |
|---|---|---|
| **1. Options** | `GROUP_FILE="/etc/group"` then `while getopts "f:" ...` and `shift $((OPTIND - 1))` | A default value that `-f` can override. This is how we test the script with our own file instead of the real `/etc/group`, and `users.sh` works the same way. After the `shift`, `$1` is the username. ([T12](#t12-getopts)) |
| **2. Arguments** | `if [ $# -ne 1 ]; then ... >&2; exit 1; fi` | Validate **before** doing any work. Errors go to stderr with exit code 1, and every error in this exercise follows this pattern. ([T2](#t2-error-messages-and-exit-codes), [T3](#t3-counting-arguments)) |
| **3. File check** | `[ ! -f "$GROUP_FILE" ] \|\| [ ! -r "$GROUP_FILE" ]` | "Not a regular file, or not readable". You need the same check in Parts 1, 2 and 3 (mode C). ([T1](#t1-test-operators)) |
| **4a. Reading** | `while IFS=: read -r group_name password gid members; do ... done < "$GROUP_FILE"` | The line `plugdev:x:46:noa,dana,amit` gives `group_name=plugdev`, `gid=46`, `members=noa,dana,amit`. The file is redirected in **at the end of the loop**, not piped in with `cat file \|`, and that's why `count` keeps its value after the loop. ([T7](#t7-reading-fields-with-ifs), [Section 9](#9-common-pitfalls)) |
| **4b. Matching** | `case ",$members," in *",$USER_NAME,"*)` | `",noa,dana,amit,"` vs. `*",dan,"*` does **not** match. Without the extra commas, `dan` would wrongly match `dana`. ([T13](#t13-case)) |
| **4c. Output** | `printf '%-16s%s\n' ...` and `count=$((count + 1))` | Aligned columns and a counter. ([T6](#t6-printf)) |
| **5. Summary** | `echo "Total: ..."; exit 0` | Success = exit code 0. |

### Try it

```bash
bash demo/group_report.sh -f data/group_sample noa
```
```
GROUP           GID
adm             4
sudo            27
video           44
plugdev         46
lab-team        2000
Total: 5 groups
```
```bash
bash demo/group_report.sh -f data/group_sample dan   # Total: 0 groups  (dan ≠ dana, danny)
bash demo/group_report.sh; echo "exit code: $?"      # usage on stderr, exit code 1
bash demo/group_report.sh "$USER"                    # your real groups!
```

---

## 6. Testing Your Work

**Testing is your job.** You submit through a Google Form, so nothing runs your code when you submit and nobody will warn you that it fails. `test.sh` is the only feedback you get before the grades come out. Run it often while you work, and **always** run it one last time on the exact files you are about to upload.

Run it from the folder that contains your three scripts, **on Linux** (a VM, WSL or a Linux machine):

```bash
bash test.sh
```

You don't need to read or change `test.sh`. It is fully written for you, and you only run it. It first checks the rules (no forbidden tools, `#!/bin/bash`), then runs many cases for each part and prints `PASS`/`FAIL` for each, and a summary line `Test Results: X / Y passed` at the end. When an exact-output test fails, it shows a **diff**: lines with `<` are what was expected, and lines with `>` are what your script printed.

```
── 2. grades.sh — computing final grades ────
  PASS  Sample file → exit 0
  FAIL  Exactly .5 rounds up (Eden Azulay 55.5 → 56)  (expected to find: "2152    Eden Azulay           56     PASS")
```

> **Note:** the Part files are the full specification, and `test.sh` checks the main cases of each part. Make sure your code does **everything** described in Part1.md, Part2.md and Part3.md, and try your own edge cases too.

Useful debugging tricks:

```bash
bash -x ./grades.sh data/grades_sample.csv      # print every command as it runs
diff <(./users.sh -f data/passwd_sample) my_expected.txt   # compare with a file you wrote by hand
cat -A data/grades_sample.csv                   # show hidden characters (^M = Windows line ending!)
```

---

## 7. Submission and Grading

### 7.1 What to submit

Upload **exactly three files** to the submission Google Form (the link will be published on Moodle during the week of 25/10):

| File | |
|---|---|
| `grades.sh` | Part 1 |
| `users.sh` | Part 2 |
| `perms.sh` | Part 3 |

- Keep these **exact file names**.
- Don't upload `test.sh`, the `data/` files or the demo.
- Before uploading, make sure each file is the version that passed `bash test.sh`.

### 7.2 How you are graded

**In the course:** there are 4 programming exercises, which together make up **25% of the course grade**.

**In this exercise**, your grade comes from two things:

1. **Correctness.** Your scripts must do **everything** described in Part1.md, Part2.md and Part3.md, with output **exactly** as specified, character by character. `test.sh` checks this, including the rules (no forbidden tools, `#!/bin/bash`). Make sure all of its tests pass on the files you submit. A script that doesn't run, or prints a single extra debug line, is not correct.
2. **The AI oral examination.** For at least two of the course exercises, each student takes an automated oral examination with an AI examiner:
   - You register for a **15-minute timeslot**.
   - The exam is in a room in the department building with a computer and **two cameras**. Phones and any other materials are **strictly forbidden**.
   - An LLM reads the code **you submitted** and asks you **three questions** about it: design choices, why you wrote line X in function Y, what happens if line Z is changed or deleted, and so on.
   - The transcripts are saved and reviewed by the course staff afterwards.
   - **A student who cannot explain their own code gets a low grade in the exercise (or worse).** A student who tries to manipulate the system is treated as a student who copied.

In short: correctness means your code **works**, and the oral exam checks that it is **yours** and that you **understand** it.

---

## 8. Suggested Workflow

1. **Read everything first:** this file, [Part1.md](Part1.md), [Part2.md](Part2.md) and [Part3.md](Part3.md).
2. **Play with the toolbox:** paste the examples from Section 4 into your terminal, especially T5 (arithmetic), T7 (`IFS=, read`) and T11 (`sort`).
3. **Study the demo** ([Section 5](#5-walkthrough-the-demo-script)) until you understand every line.
4. **Part 2 (`users.sh`).** It is shorter and very close to the demo. Follow its "Behavior" steps in order and test after each one.
5. **Part 1 (`grades.sh`).** Again follow the "Behavior" steps in order. Check your final-grade formula **by hand** against the example table in Part1.md before moving on.
6. **Part 3 (`perms.sh`).** Write and test the conversion functions **first**, one by one (Section 3.5 of Part3.md). Then modes A, B and C are short.
7. **Run `bash test.sh`** and fix the failures one by one.
8. **Test your own edge cases:** create small input files of your own (ties, empty homework, a file with only a header, a UID of exactly 1000, a mode that starts with `-`, your own `ls -l` listings, ...).
9. **Go over the checklist** at the end of each Part file.
10. **Run `bash test.sh` one last time** on the final versions of your files.
11. **Submit** `grades.sh`, `users.sh` and `perms.sh` through the Google Form ([Section 7](#7-submission-and-grading)).

---

## 9. Common Pitfalls

**The pipe trap: variables lost after a `while` loop.** Each part of a pipeline runs in a separate process (a *subshell*), so variables changed inside a piped loop are **lost** when the loop ends:

```bash
count=0
cat file.txt | while read -r line; do
    count=$((count + 1))
done
echo "$count"        # prints 0!
```

How to avoid it:
- Redirect the file into the loop: `done < file.txt` (as in the demo).
- If you need a pipeline before the loop (`tail`, `sort`, ...), write its output to a temporary file first ([T15](#t15-temporary-files)), then redirect that file into the loop.
- Or let the loop only print lines, and count them afterwards with `wc -l`.

**Other common mistakes:**

| Mistake | Fix |
|---|---|
| `printf '%s\n' $name` prints `Noa` and `Levi` on separate lines | Quote it: `"$name"` |
| `x = 5` | `x=5` (no spaces around `=`) |
| `[ $x -ge 5]` | `[ $x -ge 5 ]` (spaces inside the brackets) |
| `$(( $hw3 + 1 ))` crashes when `hw3` is empty | `${hw3:-0}` |
| Dividing in the middle of a formula | Divide **once**, at the end ([T5](#t5-integer-arithmetic)) |
| `sort` puts `10000` before `1001` | Add `-n` ([T11](#t11-sort)) |
| `sort -k3` uses everything from field 3 to the end of the line | `-k3,3` |
| Values look right but comparisons fail | Windows line endings (`\r`): check with `cat -A`, fix with `dos2unix` |
| Every exact-output test fails | A forgotten debug `echo` on stdout |
| `$(( 022 ))` is `18`, and `$(( 08 ))` is an error | Bash reads a number that starts with `0` as **octal**. Take permission digits apart **one character at a time** (`cut -c`) and do arithmetic on single digits |
| `getopts` breaks on `./perms.sh -w--w--w-` | Part 3 uses `case "$1"`, not `getopts` (see Part3.md) |

---

## 10. About AI Usage

You may use AI tools, the right way:
- **Good:** asking an LLM to explain a concept (*"what does `IFS` do?"*, *"why does `sort -k3` put 10000 before 1001?"*) or to check code you wrote.
- **Bad:** sending the exercise to an LLM and asking for a working solution.

**You are fully responsible for every line you submit.** You may be called to the AI oral examination ([Section 7.2](#72-how-you-are-graded)) and asked to explain any line of your code. A student who cannot explain their own code gets a low grade (or worse).

This exercise is a real opportunity to learn Bash in practice. Put in the work and you'll come out with skills you'll use for years.

---

*Good luck and have fun!*
