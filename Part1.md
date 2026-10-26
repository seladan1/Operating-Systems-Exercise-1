# Part 1: Gradebook Calculator (`grades.sh`)

> Read the general instructions in [README.md](README.md) first: rules, allowed tools, the Bash Toolbox and the demo walkthrough. This part is independent of [Part 2](Part2.md) and [Part 3](Part3.md).

## Overview

You are a TA at the end of the semester. You have a CSV file with every student's homework and exam grades, and you need a script that:

1. computes each student's **final grade**,
2. decides **PASS / FAIL**,
3. prints a **sorted report** (or saves it as a **CSV file**), and
4. prints **class statistics**.

## At a Glance

| | |
|---|---|
| **File to implement** | `grades.sh` |
| **Usage** | `./grades.sh [-o out.csv] <file.csv> [pass_threshold]` |
| **Input** | a CSV gradebook (Section 1.1) |
| **Output** | a sorted table + statistics on stdout, **or** a CSV file + statistics (with `-o`) |
| **Exit codes** | `0` success, `1` any error |
| **Toolbox items you'll need** | [T1](README.md#t1-test-operators), [T2](README.md#t2-error-messages-and-exit-codes), [T3](README.md#t3-counting-arguments), [T4](README.md#t4-default-values), [T5](README.md#t5-integer-arithmetic), [T6](README.md#t6-printf), [T7](README.md#t7-reading-fields-with-ifs), [T8](README.md#t8-tail-from-line-k), [T11](README.md#t11-sort), [T12](README.md#t12-getopts), [T14](README.md#t14-regex-check) (optional: [T15](README.md#t15-temporary-files)) |

### Arguments

| Argument | Required? | Meaning |
|---|---|---|
| `<file.csv>` | **yes** | the gradebook file |
| `[pass_threshold]` | no | the minimal final grade needed to pass, an integer from 0 to 100. **Default: `56`** |
| `-o <out.csv>` | no | write the results to `<out.csv>` instead of printing the table (Section 1.4, mode B) |

Options come **before** the positional arguments: `./grades.sh -o out.csv grades.csv 60`.

---

## 1.1 Input File Format

```
id,name,hw1,hw2,hw3,hw4,exam
2081,Noa Levi,90,85,,100,72
2093,Amit Cohen,60,70,65,80,48
...
```

- **The first line is always the header.** Skip it, and never treat it as a student.
- Every other line is one student, with **7 comma-separated fields**.
- **A homework field may be empty** (`90,85,,100`), which means the student didn't submit it. **An empty homework grade counts as `0`.**
- **Empty lines** may appear anywhere after the header. Ignore them.

All test files are guaranteed to follow these rules, so you don't need to check them:

| Field | Guarantee |
|---|---|
| `id` | a positive integer, unique |
| `name` | letters and spaces only (no commas), at most 20 characters |
| `hw1`–`hw4` | an integer 0–100, or empty |
| `exam` | an integer 0–100, never empty |
| File | Unix line endings, ends with a newline, numbers have no leading zeros |

---

## 1.2 The Final Grade

```
homework_average = (hw1 + hw2 + hw3 + hw4) / 4
final            = round( 0.4 × homework_average  +  0.6 × exam )
status           = PASS   if final >= pass_threshold
                   FAIL   otherwise
```

Three rules:

1. **Round to the nearest integer; exactly `.5` rounds up** (`55.5 → 56`, `55.4 → 55`).
2. **Never round or truncate in the middle.** The homework average `68.75` must stay `68.75` until the final rounding.
3. **A final grade equal to the threshold is a PASS.**

> **⚠️ The integer-only challenge.** Bash can't compute `0.4 × 68.75` ([T5](README.md#t5-integer-arithmetic)), so you have to rewrite the formula so that **everything is multiplied first and divided once, at the end**.
> *Hint:* what is `0.4 × (sum / 4)` as a simple fraction? And `0.6`? Write the whole formula as `(integer expression) / (integer)`, then apply the rounding trick from T5.
> **Check your formula by hand** against the table in Section 1.6 before you continue.

---

## 1.3 Behavior

Your script performs these steps, **in this order**:

1. **Parse options** with `getopts` ([T12](README.md#t12-getopts)). The only option is `-o <out_file>`. Unknown option, or `-o` without a value → usage message on stderr, exit `1`. Then `shift $((OPTIND - 1))`.
2. **Check the number of positional arguments.** It must be 1 or 2; otherwise → usage message on stderr, exit `1`.
3. **Read the arguments:** the file is `$1`, and the threshold is `$2` or `56` if it was not given (`${2:-56}`, [T4](README.md#t4-default-values)).
4. **Validate the file.** If it doesn't exist, isn't a regular file, or isn't readable → error on stderr, exit `1`.
5. **Validate the threshold.** It must be an integer from 0 to 100 ([T14](README.md#t14-regex-check) + [T1](README.md#t1-test-operators)); otherwise → error on stderr, exit `1`.
6. **Read the students.** Skip the header ([T8](README.md#t8-tail-from-line-k)), read each line with `IFS=,` ([T7](README.md#t7-reading-fields-with-ifs)), skip empty lines, and treat empty homework as `0`.
7. **Compute** each student's `final` and `status` (Section 1.2).
8. **No students?** If the file has no student lines, print `No students found.`, don't create any output file, and exit `0`.
9. **Sort** the students by `final` **descending**; students with equal `final` grades by `id` **ascending** ([T11](README.md#t11-sort)).
10. **Output the results:** the table (mode A) or the CSV file (mode B), see Section 1.4.
11. **Print an empty line and the statistics block** (Section 1.4).
12. **Exit `0`.**

---

## 1.4 Output Format

The output depends on whether `-o` was given:

| | Mode A: no `-o` | Mode B: `-o out.csv` |
|---|---|---|
| **stdout** | the table, an empty line, the statistics block | `Results written to <out_file>`, an empty line, the statistics block |
| **Output file** | none | the results as CSV |

### Mode A: the table

A header row, then one row per student **in sorted order**. Print **every** row (including the header) with **exactly** this format:

```bash
printf '%-8s%-22s%-7s%s\n' "$id" "$name" "$final" "$status"
```

The header row is `ID`, `NAME`, `FINAL`, `STATUS`.

### Mode B: the CSV file

Write `<out_file>` (overwrite it if it already exists) with:
- the header line `id,name,final,status`, then
- one line per student, `id,name,final,status`, **in the same sorted order** as the table.

Don't print the table to stdout. Print only the line `Results written to <out_file>` (with the path exactly as given), then the empty line and the statistics block.

### The statistics block (both modes)

```
Students:  <number of students>
Average:   <average of the final grades, ONE decimal place>
Highest:   <highest final grade>
Lowest:    <lowest final grade>
Pass rate: <percent of students who PASS, ONE decimal place>% (<passed>/<students>)
```

- `Average` and `Pass rate` are rounded to **one decimal place**, with `.x5` rounding up (`70.25 → 70.3`). Always print the decimal digit: `50.0`, not `50` (see the "one decimal place" trick in [T5](README.md#t5-integer-arithmetic)).
- Copy the spacing exactly: all the values start in the same column (`Students:` + 2 spaces, `Average:` + 3 spaces, `Highest:` + 3, `Lowest:` + 4, `Pass rate:` + 1).

---

## 1.5 Errors

In each of these cases: print a message to **stderr**, print **nothing** to stdout, and **exit `1`**.

| Case | Example |
|---|---|
| No file argument | `./grades.sh` |
| Too many arguments | `./grades.sh a.csv 60 70` |
| Unknown option | `./grades.sh -x a.csv` |
| `-o` without a value | `./grades.sh -o` |
| File doesn't exist / not readable | `./grades.sh nope.csv` |
| Threshold isn't an integer 0–100 | `./grades.sh a.csv abc`, `./grades.sh a.csv 101`, `./grades.sh a.csv -5` |

The exact wording is not tested. We suggest:
```
Usage: ./grades.sh [-o out.csv] <file.csv> [pass_threshold]
Error: cannot read file 'nope.csv'
Error: pass threshold must be an integer between 0 and 100
```

---

## 1.6 Full Example

Input file `data/grades_sample.csv`:
```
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
```

### Mode A

```bash
./grades.sh data/grades_sample.csv
```
stdout, **exactly**:
```
ID      NAME                  FINAL  STATUS
2105    Dana Mizrahi          94     PASS
2117    Maya Shapiro          80     PASS
2140    Tamar Katz            73     PASS
2081    Noa Levi              71     PASS
2093    Amit Cohen            56     PASS
2152    Eden Azulay           56     PASS
2124    Omer Biton            54     FAIL
2131    Lior Friedman         54     FAIL
2110    Yossi Peretz          24     FAIL

Students:  9
Average:   62.4
Highest:   94
Lowest:    24
Pass rate: 66.7% (6/9)
```

### Mode B

```bash
./grades.sh -o results.csv data/grades_sample.csv
```
stdout, **exactly**:
```
Results written to results.csv

Students:  9
Average:   62.4
Highest:   94
Lowest:    24
Pass rate: 66.7% (6/9)
```
`results.csv`, **exactly**:
```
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
```

### Where the numbers come from

| Student | Homework sum → average | 0.4 × avg + 0.6 × exam | Final | What it tests |
|---|---|---|---|---|
| Noa Levi | 90+85+**0**+100 = 275 → 68.75 | 27.5 + 43.2 = 70.7 | **71** | Empty field = 0. Truncating the average to 68 gives 70 ✗ |
| Eden Azulay | 255 → 63.75 | 25.5 + 30.0 = **55.5** | **56** | Exactly `.5` rounds **up**, which turns FAIL into PASS |
| Amit Cohen | 275 → 68.75 | 27.5 + 28.8 = 56.3 | **56** | Equal to the threshold (56) → **PASS** |
| Dana Mizrahi | 393 → 98.25 | 39.3 + 54.6 = 93.9 | **94** | Round to the nearest, not down |
| Yossi Peretz | all empty → 0 | 0 + 24.0 | **24** | All homework missing |
| Omer Biton, Lior Friedman | 210, 230 | 54.0, 54.2 | **54, 54** | Equal finals → sorted by id: 2124 before 2131, even though Lior comes first in the file |

| Statistic | Value | Calculation |
|---|---|---|
| Average | `62.4` | (94+80+73+71+56+56+54+54+24) / 9 = 562 / 9 = 62.44… |
| Pass rate | `66.7% (6/9)` | 6 / 9 × 100 = 66.66… |

With threshold 70 (`./grades.sh data/grades_sample.csv 70`), Amit and Eden become `FAIL` and the last line becomes `Pass rate: 44.4% (4/9)`.

---

## 1.7 Try It Yourself

```bash
./grades.sh data/grades_sample.csv                     # mode A, threshold 56
./grades.sh data/grades_sample.csv 70                  # custom threshold
./grades.sh -o /tmp/results.csv data/grades_sample.csv && cat /tmp/results.csv   # mode B

./grades.sh;                             echo "exit code: $?"   # 1
./grades.sh nope.csv;                    echo "exit code: $?"   # 1
./grades.sh data/grades_sample.csv abc;  echo "exit code: $?"   # 1
./grades.sh nope.csv 2>/dev/null         # must print NOTHING (errors go to stderr only)
```

Then make your own small files to test: a file with only the header, a file with empty lines, two students with equal grades, a student with a `.5` final, and so on.

---

## 1.8 Checklist

- [ ] Starts with `#!/bin/bash`; no `awk`, `bc`, `python`, ...
- [ ] Usage / error messages go to **stderr**, nothing goes to stdout, and the exit code is **1** in every case of Section 1.5
- [ ] Default threshold is 56; `0` and `100` are valid thresholds
- [ ] Header skipped, empty lines ignored, empty homework counts as 0
- [ ] Integer-only formula, with a single division and rounding at the end; `.5` rounds up
- [ ] `final == threshold` → PASS
- [ ] Sorted by final descending, ties by id ascending
- [ ] Table printed with the exact `printf` format, header included
- [ ] Empty line before the statistics block; one decimal place for Average and Pass rate
- [ ] `-o`: CSV file with the header and sorted rows; stdout shows `Results written to ...` and the statistics block, with no table
- [ ] Header-only file → `No students found.`, exit 0
- [ ] Works when run from another directory
