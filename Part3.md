# Part 3: Permission Calculator (`perms.sh`)

> Read the general instructions in [README.md](README.md) first: rules, allowed tools, the Bash Toolbox and the demo walkthrough. This part is independent of [Part 1](Part1.md) and [Part 2](Part2.md).

## Overview

In Session 1 you converted permissions by hand: `644` is `rw-r--r--`, a umask of `022` turns a new file into `644`, and the `s` in `rwsr-xr-x` means setuid. Your script does these conversions for you. It has **three modes**:

| Mode | Command | What it does |
|---|---|---|
| **A: convert** | `./perms.sh <mode>` | converts a mode from octal to symbolic (`754` → `rwxr-xr--`) or from symbolic to octal (`rwxr-xr--` → `754`) |
| **B: umask** | `./perms.sh -u <umask>` | shows the permissions that new files and new directories get under this umask |
| **C: audit** | `./perms.sh -l <listing_file>` | reads a saved `ls -l` listing and reports the **risky** entries: setuid, setgid and world-writable |

**No new commands are needed.** Everything here is arithmetic, `if`, `case`, functions and `cut`, all of which you already know. The challenge is the logic.

## At a Glance

| | |
|---|---|
| **File to implement** | `perms.sh` |
| **Usage** | `./perms.sh <mode>` **or** `./perms.sh -u <umask>` **or** `./perms.sh -l <listing_file>` |
| **Input** | a mode or umask on the command line, or a file with `ls -l` output |
| **Output** | Mode A: 2 lines. Mode B: 3 lines. Mode C: a table, then `Flagged: N of M entries` |
| **Exit codes** | `0` success, `1` any error |
| **Toolbox items you'll need** | [T1](README.md#t1-test-operators), [T2](README.md#t2-error-messages-and-exit-codes), [T3](README.md#t3-counting-arguments), [T5](README.md#t5-integer-arithmetic), [T6](README.md#t6-printf), [T7](README.md#t7-reading-fields-with-ifs), [T9](README.md#t9-cut) (`cut -c`), [T13](README.md#t13-case), [T14](README.md#t14-regex-check), and **functions** (Session 2) |

### Arguments

Exactly one of these three forms is allowed:

| Form | Meaning |
|---|---|
| `./perms.sh <mode>` | one argument: a mode, octal or symbolic (Section 3.2) |
| `./perms.sh -u <umask>` | two arguments: `-u` and a umask (Section 3.3) |
| `./perms.sh -l <listing_file>` | two arguments: `-l` and a file (Section 3.4) |

Anything else (no arguments, too many arguments, `-u` or `-l` without a value) is a usage error.

> **⚠️ Don't use `getopts` here.** A symbolic mode can start with `-`: the mode `000` is `---------` and `222` is `-w--w--w-`. `getopts` would try to read `./perms.sh -w--w--w-` as the options `-w`, `--`, ... Look at `$1` with `case` instead ([T13](README.md#t13-case)): if it is `-u` or `-l` it's mode B or C, and otherwise it's a mode for mode A.

---

## 3.1 Background: Permissions (from Session 1)

**The three digits.** Each octal digit is the sum of `r = 4`, `w = 2`, `x = 1`. The digits are, in order, for the **owner** (user), the **group** and **others**:

```
 7  5  4          rwx r-x r--
 │  │  └ other:   r-- = 4 + 0 + 0
 │  └─── group:   r-x = 4 + 0 + 1
 └────── owner:   rwx = 4 + 2 + 1
```

**Taking a digit apart.** To find which bits a digit `d` (0–7) has, use the integer arithmetic from [T5](README.md#t5-integer-arithmetic):

| Bit | Formula | Example for `d = 5` (`r-x`) |
|---|---|---|
| read (4) | `$(( d / 4 ))` | `1` → `r` |
| write (2) | `$(( d / 2 % 2 ))` | `0` → `-` |
| execute (1) | `$(( d % 2 ))` | `1` → `x` |

**The special digit.** A mode can have a **fourth digit in front**, as in `chmod 4755`:

| Digit | Bit | Shown as | Where |
|---|---|---|---|
| `4` | setuid | `s`, or `S` if there is no `x` | instead of the **owner's** `x` |
| `2` | setgid | `s`, or `S` if there is no `x` | instead of the **group's** `x` |
| `1` | sticky | `t`, or `T` if there is no `x` | instead of **others'** `x` |

The special digit is a sum too: `6` = setuid + setgid, `7` = all three. You saw setuid and setgid in Session 1. The **sticky bit** is new: on a directory, it means only a file's owner may delete it. That's why `/tmp` is `rwxrwxrwt` (`1777`): everyone can write there, but nobody can delete someone else's files.

```
4755 → rwsr-xr-x      setuid, owner has x   → s
4644 → rwSr--r--      setuid, owner has no x → S
2750 → rwxr-s---      setgid, group has x   → s
1777 → rwxrwxrwt      sticky, others have x → t
```

**umask.** A new file is requested with mode `666` and a new directory with `777`. The umask **removes** bits: a bit stays only if it is in the requested mode **and not** in the umask. Work digit by digit, and bit by bit inside each digit:

```
                    owner  group  other
requested file:      rw-    rw-    rw-     666
umask 027:           ---    -w-    rwx     027   ← the bits to remove
new file:            rw-    r--    ---     640

requested dir:       rwx    rwx    rwx     777
umask 027:           ---    -w-    rwx     027
new dir:             rwx    r-x    ---     750
```

> **⚠️ The shortcut "mode − umask" works only when the umask removes bits that are actually there.** With umask `033`, a new file gets `644`, **not** `633`: the digit `3` (`-wx`) removes `w` and `x`, but a file has no `x` to remove, so `6` (`rw-`) becomes `4` (`r--`). Work bit by bit.

---

## 3.2 Mode A: Convert a Mode

```bash
./perms.sh <mode>
```

`<mode>` is **either**:

| Kind | Valid form | Examples |
|---|---|---|
| **Octal** | 3 digits from `0`–`7`, or 4 digits where the first one is the special digit | `754`, `000`, `0644`, `4755`, `1777` |
| **Symbolic** | exactly 9 characters: `r` or `-`, then `w` or `-`, then the execute character, for owner, group and others | `rwxr-xr--`, `---------`, `rwsr-xr-x` |

The execute character (3rd, 6th and 9th position) may be:

| Position | Allowed characters |
|---|---|
| 3 (owner) and 6 (group) | `x`, `s`, `S` or `-` |
| 9 (others) | `x`, `t`, `T` or `-` |

Anything else is an invalid mode: `8`, `75`, `77777`, `0x7`, `rwxrwxrw` (8 characters), `xwr------` (wrong order), `rwtr-xr-x` (`t` in the owner's position).

**Output:** exactly two lines, for octal **and** symbolic input:

```bash
printf 'Octal:    %s\n' "$octal"
printf 'Symbolic: %s\n' "$symbolic"
```

The octal value is printed with **3 digits if there are no special bits**, and with **4 digits otherwise**. So `0644` prints `Octal:    644`, and `rwsr-xr-x` prints `Octal:    4755`.

---

## 3.3 Mode B: umask

```bash
./perms.sh -u <umask>
```

`<umask>` is **exactly 3 digits** from `0`–`7` (`022`, `027`, `000`, `777`, ...). Anything else is invalid: `22`, `0022`, `088`, `abc`.

**Output:** exactly three lines:

```bash
printf 'umask:     %s\n' "$umask"
printf 'New file:  %s %s\n' "$file_octal" "$file_symbolic"
printf 'New dir:   %s %s\n' "$dir_octal" "$dir_symbolic"
```

The octal values always have 3 digits (`000` too). A new file starts from `666` and a new directory from `777` (Section 3.1).

---

## 3.4 Mode C: Audit an `ls -l` Listing

```bash
./perms.sh -l <listing_file>
```

The file contains the output of `ls -l`, saved with `ls -l some_dir > listing.txt`:

```
total 40
-rwsr-xr-x 1 root root 68208 Feb  6  2024 passwd
lrwxrwxrwx 1 noa  noa      9 Oct 20 14:06 latest -> notes.txt
-rw-r----- 1 noa  noa   1024 Oct 21 08:30 grades 2026.csv
```

Each line has 9 fields separated by spaces:

| # | Field | Example |
|---|---|---|
| 1 | **type + permissions** (10 characters) | `-rwsr-xr-x` |
| 2 | number of links | `1` |
| 3 | owner | `root` |
| 4 | group | `root` |
| 5 | size | `68208` |
| 6–8 | month, day, time or year | `Feb`, `6`, `2024` |
| 9 | **name**: the rest of the line, may contain spaces | `passwd`, `grades 2026.csv` |

The first character of field 1 is the **type**: `-` for a file, `d` for a directory, `l` for a symbolic link. The other 9 characters are the permissions in symbolic form.

> **💡 Reading the fields.** `read` splits on spaces by default, just like `IFS=, read` splits on commas ([T7](README.md#t7-reading-fields-with-ifs)). Several spaces in a row count as one separator, and **the last variable gets the rest of the line**, spaces included. So with 9 variables, the 9th one is the full name:
> ```bash
> while read -r perms links owner group size month day when name; do
>     ...
> done < "$LISTING"
> ```

**Which lines to check:**
- Skip the line that starts with `total`.
- Skip symbolic links (type `l`). Their permissions are always `rwxrwxrwx` and mean nothing.
- Check every other line. These are the **entries**.

**The warnings.** An entry gets:

| Warning | When |
|---|---|
| `SETUID` | the owner's execute character is `s` or `S` |
| `SETGID` | the group's execute character is `s` or `S` |
| `WORLD-WRITABLE` | others have `w` |

If an entry has more than one warning, print them **in the order of this table**, separated by commas **without spaces**: `SETUID,SETGID,WORLD-WRITABLE`.

**Output:**
1. The header row and one row for **each entry that has at least one warning**, in the order of the file. Use **exactly** this format, with the mode in octal as in mode A (3 digits, or 4 with special bits):
   ```bash
   printf '%-6s%-24s%s\n' "$octal" "$name" "$warnings"
   ```
   The header row is `MODE`, `NAME`, `WARNINGS`.
2. The summary line `Flagged: N of M entries`, where `N` is the number of rows you printed and `M` is the number of entries checked (not counting the `total` line or the links). If nothing is flagged, print the header and `Flagged: 0 of M entries`.

All listing files we use are guaranteed to be valid: no empty lines, only regular files, directories and symbolic links, and every line except `total` has a valid 10-character type + permissions field and at least 9 fields.

---

## 3.5 Behavior

Your script performs these steps, **in this order**:

1. **Look at `$1` with `case`** ([T13](README.md#t13-case)):
   - `-u`: mode B. There must be **exactly 2** arguments ([T3](README.md#t3-counting-arguments)); otherwise → usage message on stderr, exit `1`.
   - `-l`: mode C. There must be **exactly 2** arguments; otherwise → usage, exit `1`.
   - anything else: mode A. There must be **exactly 1** argument; otherwise → usage, exit `1`. (This also covers running the script with no arguments.)
2. **Mode A:**
   1. If the mode is octal ([T14](README.md#t14-regex-check)), convert it to symbolic. If it is symbolic, convert it to octal. If it is neither → error on stderr, exit `1`.
   2. Print the two output lines (Section 3.2).
3. **Mode B:**
   1. Validate the umask; if invalid → error on stderr, exit `1`.
   2. For each of the 3 digits, compute the new file's digit (from `6`) and the new directory's digit (from `7`).
   3. Print the three output lines (Section 3.3).
4. **Mode C:**
   1. Validate the file. If it doesn't exist, isn't a regular file, or isn't readable → error on stderr, exit `1`.
   2. Print the header row.
   3. Read the file line by line. Skip `total` and links, count the entry, find its warnings, and print a row if there are any.
   4. Print `Flagged: N of M entries`.
5. **Exit `0`.**

> **💡 Write functions.** You need the same conversions in more than one mode: mode B prints symbolic forms, and mode C prints octal forms. Write each conversion **once**, as a function (Session 2), and call it wherever you need it. A function "returns" a string by printing it with `echo`, and you catch the output with `$( )`, just like `$(ls)`:
> ```bash
> to_symbolic() {
>     ...                        # compute the 9 characters from "$1"
>     echo "$result"
> }
>
> sym=$(to_symbolic 754)         # sym=rwxr-xr--
> ```
> Some functions worth writing: one octal digit → `rwx` triplet, one triplet → digit, octal mode → symbolic, symbolic → octal. Test each function on its own before you use it.

> **💡 Taking a string apart.** `cut -c` picks characters by position ([T9](README.md#t9-cut)): `echo "rwsr-xr-x" | cut -c3` prints `s`, and `echo "4755" | cut -c2-4` prints `755`. That works for octal strings too: take each digit as a character, and only then do arithmetic on it.

---

## 3.6 Errors

In each of these cases: print a message to **stderr**, print **nothing** to stdout, and **exit `1`**.

| Case | Example |
|---|---|
| No arguments | `./perms.sh` |
| Too many arguments | `./perms.sh 755 644`, `./perms.sh -u 022 extra` |
| `-u` or `-l` without a value | `./perms.sh -u` |
| Invalid mode | `./perms.sh 8`, `./perms.sh 77777`, `./perms.sh rwxrwxrw` |
| Invalid umask | `./perms.sh -u 22`, `./perms.sh -u 088` |
| Listing file doesn't exist / not readable | `./perms.sh -l nope` |

The exact wording is not tested. We suggest:
```
Usage: ./perms.sh <mode> | -u <umask> | -l <listing_file>
Error: invalid mode '8'
Error: invalid umask '22'
Error: cannot read file 'nope'
```

---

## 3.7 Full Examples

### Mode A

| Command | stdout, **exactly** |
|---|---|
| `./perms.sh 754` | `Octal:    754`<br>`Symbolic: rwxr-xr--` |
| `./perms.sh rw-r--r--` | `Octal:    644`<br>`Symbolic: rw-r--r--` |
| `./perms.sh 4755` | `Octal:    4755`<br>`Symbolic: rwsr-xr-x` |
| `./perms.sh rwSr--r--` | `Octal:    4644`<br>`Symbolic: rwSr--r--` |
| `./perms.sh 2750` | `Octal:    2750`<br>`Symbolic: rwxr-s---` |
| `./perms.sh 1777` | `Octal:    1777`<br>`Symbolic: rwxrwxrwt` |
| `./perms.sh 0640` | `Octal:    640`<br>`Symbolic: rw-r-----` |
| `./perms.sh ---------` | `Octal:    000`<br>`Symbolic: ---------` |

### Mode B

```bash
./perms.sh -u 027
```
stdout, **exactly**:
```
umask:     027
New file:  640 rw-r-----
New dir:   750 rwxr-x---
```

```bash
./perms.sh -u 033
```
stdout, **exactly**:
```
umask:     033
New file:  644 rw-r--r--
New dir:   744 rwxr--r--
```

### Mode C

Input file `data/ls_sample`:
```
total 40
drwxr-xr-x 2 noa  noa   4096 Oct 20 14:05 bin
-rwxr-xr-x 1 noa  noa    512 Oct 20 14:05 backup.sh
-rwsr-xr-x 1 root root 68208 Feb  6  2024 passwd
-rw-rw-rw- 1 noa  noa    220 Oct 20 14:02 notes.txt
lrwxrwxrwx 1 noa  noa      9 Oct 20 14:06 latest -> notes.txt
-rwxr-sr-x 1 root tty  22912 Apr  9  2024 wall
drwxrwxrwt 9 root root  4096 Oct 21 09:12 tmp
-rw-r----- 1 noa  noa   1024 Oct 21 08:30 grades 2026.csv
```

```bash
./perms.sh -l data/ls_sample
```
stdout, **exactly**:
```
MODE  NAME                    WARNINGS
4755  passwd                  SETUID
666   notes.txt               WORLD-WRITABLE
2755  wall                    SETGID
1777  tmp                     WORLD-WRITABLE
Flagged: 4 of 7 entries
```

### Why each line is in or out

| Line | Printed? | Reason |
|---|---|---|
| `total 40` | not an entry | skipped |
| `bin`, `backup.sh` | ✗ | no special bits, others can't write |
| `passwd` | ✓ | `s` in the owner's execute position |
| `notes.txt` | ✓ | others have `w` (`rw-rw-rw-`) |
| `latest -> notes.txt` | not an entry | a symbolic link (type `l`), skipped |
| `wall` | ✓ | `s` in the group's execute position |
| `tmp` | ✓ | others have `w`. The sticky bit `t` doesn't change that: it isn't one of the three warnings |
| `grades 2026.csv` | ✗ | `rw-r-----`, nothing risky. Its name has a space, and the 9th variable of `read` gets all of it |

`M = 7`: all the lines except `total` and the link.

---

## 3.8 Try It Yourself

```bash
./perms.sh 754
./perms.sh rwxr-xr--
./perms.sh 4755
./perms.sh -w--w--w-                    # starts with '-', but it's a mode!
./perms.sh -u 022
./perms.sh -u 033                       # 644, not 633
./perms.sh -l data/ls_sample

ls -l /usr/bin > /tmp/usr_bin.txt       # your real machine!
./perms.sh -l /tmp/usr_bin.txt          # sudo, passwd, su, ... are setuid (hundreds of lines: may take a few seconds)

touch somefile; chmod 4750 somefile; ls -l somefile     # compare with: ./perms.sh 4750

./perms.sh;          echo "exit code: $?"   # 1
./perms.sh 8;        echo "exit code: $?"   # 1
./perms.sh -u 0022;  echo "exit code: $?"   # 1
./perms.sh -l nope;  echo "exit code: $?"   # 1
```

> **💡 Check yourself with the real system.** `chmod <mode> somefile` followed by `ls -l somefile` shows you the correct symbolic form of any mode, and `bash -c 'umask 027; touch newf; mkdir newd; ls -ld newf newd'` shows what a umask really does (running it inside `bash -c` keeps your own shell's umask unchanged).

---

## 3.9 Checklist

- [ ] Starts with `#!/bin/bash`; no `awk`, `bc`, `python`, ...
- [ ] Usage / error messages go to **stderr**, nothing goes to stdout, and the exit code is **1** in every case of Section 3.6
- [ ] `$1` is examined with `case`, not `getopts`, so modes starting with `-` work
- [ ] Octal → symbolic and symbolic → octal both work, including `s`/`S`/`t`/`T`
- [ ] Octal output has 3 digits without special bits, 4 digits with them (`0644` → `644`)
- [ ] Invalid modes and umasks are rejected
- [ ] umask computed bit by bit: `033` gives a new file `644`
- [ ] `-l`: `total` and links skipped; names with spaces printed in full
- [ ] Warnings in the order `SETUID,SETGID,WORLD-WRITABLE`
- [ ] Every row printed with the exact `printf` format, header included
- [ ] `Flagged: N of M entries` at the end, including `Flagged: 0 of M entries`
- [ ] Works when run from another directory
