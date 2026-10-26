# Part 2: Who Can Actually Log In? (`users.sh`)

> Read the general instructions in [README.md](README.md) first: rules, allowed tools, the Bash Toolbox and the demo walkthrough. This part is independent of [Part 1](Part1.md) and [Part 3](Part3.md).

## Overview

`/etc/passwd` lists **every** account on a Linux machine, but most of them aren't people: they are system accounts used by services (`daemon`, `www-data`, `sshd`, ...). Your script finds the accounts that belong to **real humans who can actually log in**, and prints them sorted by UID.

## At a Glance

| | |
|---|---|
| **File to implement** | `users.sh` |
| **Usage** | `./users.sh [-f passwd_file] [-s shell]` |
| **Input** | a file in `/etc/passwd` format (default: `/etc/passwd`) |
| **Output** | a table of users sorted by UID, then `Total: N users` |
| **Exit codes** | `0` success, `1` any error |
| **Toolbox items you'll need** | [T1](README.md#t1-test-operators), [T2](README.md#t2-error-messages-and-exit-codes), [T3](README.md#t3-counting-arguments), [T6](README.md#t6-printf), [T7](README.md#t7-reading-fields-with-ifs) or [T9](README.md#t9-cut), [T10](README.md#t10-more-grep-options), [T11](README.md#t11-sort), [T12](README.md#t12-getopts) (optional: [T13](README.md#t13-case), [T15](README.md#t15-temporary-files)) |

### Options

| Option | Meaning |
|---|---|
| `-f <file>` | read `<file>` instead of `/etc/passwd`. **Default: `/etc/passwd`.** It works like `-f` in the demo, and it lets us test your script with our own files. |
| `-s <shell>` | show only users whose shell is **exactly** `<shell>`, e.g. `-s /bin/bash` |

Both options are optional and may come in any order. The script takes **no** other arguments.

---

## 2.1 Background: the /etc/passwd Format

From Session 1, every line of `/etc/passwd` describes one account with 7 fields separated by `:`

```
noa:x:1000:1000:Noa Levi,,,:/home/noa:/bin/bash
```

| # | Field | Example | Notes |
|---|---|---|---|
| 1 | username | `noa` | |
| 2 | password | `x` | the real hash is in `/etc/shadow` |
| 3 | **UID** | `1000` | |
| 4 | GID | `1000` | |
| 5 | user info | `Noa Levi,,,` | may contain **spaces and commas** |
| 6 | **home directory** | `/home/noa` | |
| 7 | **shell** | `/bin/bash` | |

Two facts about Linux that you need:
- **UIDs 0–999 are reserved** for root and system accounts. **Human users get UIDs from 1000 up.**
- An account whose shell is **`nologin`** or **`false`** **cannot log in**: that "shell" refuses or exits immediately.

All test files are guaranteed to be valid: every line has exactly 7 fields, the UID is an integer, there are no empty lines or comments, and no two users share a UID.

---

## 2.2 Which Users to Print

A user is printed **only if all three** conditions hold:

| # | Condition | Examples |
|---|---|---|
| 1 | **UID ≥ 1000** | `1000` ✓ (included!), `999` ✗ |
| 2 | **The shell does not end with `/nologin` or `/false`** | `/usr/sbin/nologin` ✗, `/sbin/nologin` ✗, `/bin/false` ✗, `/usr/bin/false` ✗, `/bin/bash` ✓, `/bin/sh` ✓ |
| 3 | **If `-s` was given:** the shell is **exactly** the requested string | `-s /bin/zsh` does **not** match `/usr/bin/zsh` |

> **⚠️ The `nobody` trap:** on most distributions the user `nobody` has UID **65534**, which is above 1000. Only its shell (`/usr/sbin/nologin`) shows that it isn't a real user. **Filter by shell.** Don't special-case the name `nobody` or cap the UID.

---

## 2.3 Behavior

Your script performs these steps, **in this order**:

1. **Set defaults:** the passwd file is `/etc/passwd`, and there is no shell filter.
2. **Parse options** with `getopts` ([T12](README.md#t12-getopts)): `-f <file>` and `-s <shell>`. Unknown option, or an option without its value → usage message on stderr, exit `1`. Then `shift $((OPTIND - 1))`.
3. **No extra arguments allowed.** If anything is left after the options ([T3](README.md#t3-counting-arguments)) → usage message on stderr, exit `1`.
4. **Validate the file.** If it doesn't exist, isn't a regular file, or isn't readable → error on stderr, exit `1`.
5. **Filter** the users by the three conditions of Section 2.2 ([T7](README.md#t7-reading-fields-with-ifs) / [T9](README.md#t9-cut), [T10](README.md#t10-more-grep-options)).
6. **Sort** them by UID, **numerically, ascending** ([T11](README.md#t11-sort)).
7. **Print the table:** the header row and one row per user (Section 2.4).
8. **Print the summary line** `Total: N users`.
9. **Exit `0`**, even when no user matched.

---

## 2.4 Output Format

Print **every** row (including the header) with **exactly** this format:

```bash
printf '%-16s%-8s%-24s%s\n' "$user" "$uid" "$home" "$shell"
```

- The header row is `USERNAME`, `UID`, `HOME`, `SHELL`.
- After the rows, print `Total: N users`, always with the word `users`, even for `0` or `1`.
- If no user matches, print the header and `Total: 0 users`.

> **⚠️ Numeric sort:** `sort -t: -k3` compares UIDs **as text** and puts `10000` before `1001` (because the character `0` comes before `1`). Use `-k3,3n` ([T11](README.md#t11-sort)).

---

## 2.5 Errors

In each of these cases: print a message to **stderr**, print **nothing** to stdout, and **exit `1`**.

| Case | Example |
|---|---|
| File doesn't exist / not readable | `./users.sh -f nope` |
| Unknown option | `./users.sh -x` |
| Option without a value | `./users.sh -s` |
| Extra argument | `./users.sh hello` |

The exact wording is not tested. We suggest:
```
Usage: ./users.sh [-f passwd_file] [-s shell]
Error: cannot read file 'nope'
```

---

## 2.6 Full Example

Input file `data/passwd_sample`:
```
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
```

### All real users

```bash
./users.sh -f data/passwd_sample
```
stdout, **exactly**:
```
USERNAME        UID     HOME                    SHELL
noa             1000    /home/noa               /bin/bash
dana            1001    /home/dana              /bin/bash
lab             1500    /home/lab               /bin/sh
amit            10000   /home/amit              /usr/bin/zsh
Total: 4 users
```

### Only bash users

```bash
./users.sh -f data/passwd_sample -s /bin/bash
```
stdout, **exactly**:
```
USERNAME        UID     HOME                    SHELL
noa             1000    /home/noa               /bin/bash
dana            1001    /home/dana              /bin/bash
Total: 2 users
```

### Why each interesting line is in or out

| User | UID | Shell | Printed? | Reason |
|---|---|---|---|---|
| `root` | 0 | `/bin/bash` | ✗ | UID < 1000 |
| `postgres` | 999 | `/bin/bash` | ✗ | UID < 1000, just below the limit |
| `nobody` | 65534 | `/usr/sbin/nologin` | ✗ | high UID, **but** its shell is `nologin` |
| `noa` | 1000 | `/bin/bash` | ✓ | UID **exactly** 1000 is included |
| `backup_bot` | 1002 | `/bin/false` | ✗ | shell is `false` |
| `guest` | 1003 | `/sbin/nologin` | ✗ | shell is `nologin` |
| `amit` | 10000 | `/usr/bin/zsh` | ✓ | printed **last**: numerically, 10000 > 1500. It appears before `dana` in the file, so you must sort |

---

## 2.7 Try It Yourself

```bash
./users.sh -f data/passwd_sample
./users.sh -f data/passwd_sample -s /bin/bash
./users.sh -s /bin/bash -f data/passwd_sample     # same result: option order doesn't matter
./users.sh -f data/passwd_sample -s /bin/false    # header + "Total: 0 users"
./users.sh                                        # your real machine!

./users.sh -f nope;  echo "exit code: $?"         # 1
./users.sh -s;       echo "exit code: $?"         # 1
./users.sh hello;    echo "exit code: $?"         # 1
```

---

## 2.8 Checklist

- [ ] Starts with `#!/bin/bash`; no `awk`, `bc`, `python`, ...
- [ ] Reads `/etc/passwd` by default, or the file given with `-f`
- [ ] Usage / error messages go to **stderr**, nothing goes to stdout, and the exit code is **1** in every case of Section 2.5
- [ ] UID ≥ 1000 (1000 included)
- [ ] Shells ending with `/nologin` or `/false` are excluded, so `nobody` doesn't appear
- [ ] `-s` matches the shell exactly
- [ ] Options work in any order
- [ ] Sorted **numerically** by UID
- [ ] Every row printed with the exact `printf` format, header included
- [ ] `Total: N users` at the end, including `Total: 0 users`
- [ ] Works when run from another directory
