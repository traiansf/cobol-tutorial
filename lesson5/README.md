# Lesson 5 — Sequential file I/O

## What this lesson covers

- **A file touches three divisions** — COBOL's most un-C-like wiring:
  - `FILE-CONTROL` (in `ENVIRONMENT DIVISION`): `SELECT` names a logical file,
    `ASSIGN TO` binds it to a physical name, and you pick an `ORGANIZATION`.
  - `FD` (in `FILE SECTION`): the record layout — a Lesson 4 group item, now
    mapped onto disk.
  - `PROCEDURE DIVISION`: `OPEN` / `READ` / `WRITE` / `CLOSE`.
- **The FD record is a file-owned buffer**, not your variable. It is invalid
  before `OPEN` and after `CLOSE`, and every `READ` overwrites it. Hence
  `READ INTO` / `WRITE FROM` (a `MOVE` fused onto the I/O) when you need the data
  to live in `WORKING-STORAGE`.
- **`FILE STATUS`** — the 2-char result code set after every file op
  (`00` ok, `10` end-of-file, `35` file-not-found on `OPEN INPUT`). The
  professional alternative to letting a bad `OPEN` crash the run; wire it to
  88-levels so the loop reads like English.
- **`OPEN` modes**: `OUTPUT` (create/truncate), `INPUT`, `EXTEND` (append),
  `I-O` (read + rewrite).

Dialect note: `ORGANIZATION IS LINE SEQUENTIAL` (used here) is a
GnuCOBOL/Micro Focus newline-delimited text file. Classic mainframe COBOL uses
plain `ORGANIZATION SEQUENTIAL`: fixed-length records, no line terminators, in a
dataset. The difference bites — line sequential strips trailing spaces on write;
record sequential does not.

## Demo — `files.cob`

Writes three employee records (`OPEN OUTPUT`, `WRITE`, `WRITE FROM`), reads them
back with the canonical priming-read loop (`READ INTO` + `AT END` flag), and
shows the `FILE STATUS` pattern.

```sh
cobc -x files.cob && ./files
cat -A employees.dat      # see the raw fixed-width record bytes
```

In the raw dump, the salary `4200.50` is stored as the seven digits `0420050` —
no decimal point on disk, exactly the Lesson 4 lesson about `V`.

## Exercise — `report.cob`

Lesson 4's sales report, except the twelve numbers now come from a file.
`sales.dat` is **provided** (tracked in the repo): 12 lines of `MON amount`,
human-readable.

1. **Two files** — `SELECT` `sales.dat` as input and `report.txt` as output,
   both `LINE SEQUENTIAL`, each with its own `FILE STATUS`.
2. **Input record** — `R-MONTH PIC X(3)`, a filler byte, `R-AMT-TEXT PIC X(10)`;
   convert the amount with `FUNCTION NUMVAL` (lines vary in length, so read the
   text and `NUMVAL` it).
3. **Read loop** — use the **correct priming-read shape** (see the puzzle).
   Accumulate a total and a record count.
4. **Write** one formatted line per month to `report.txt` (name + edited amount),
   then a `TOTAL` line.
5. **`FILE STATUS` discipline** — if `sales.dat` cannot be opened, display the
   status and stop cleanly; do not let it crash.
6. `CLOSE` both files and `DISPLAY` a summary (count + total) to the screen.

### Acceptance test

```sh
$ ./report
Records: 12
TOTAL     $16,183.00
$ head -2 report.txt
JAN   $1,000.00
FEB   $1,250.50
```

**Robustness check** — rename the input and re-run; it must report the status,
not abort:

```sh
$ mv sales.dat sales.dat.bak && ./report
Cannot open sales.dat, status=35
$ mv sales.dat.bak sales.dat
```

## Predict-before-you-run puzzle

`nums.dat` holds three lines: `010`, `020`, `030`. The record is `REC PIC 9(3)`.
What does this print — and why isn't it `00060`?

```cobol
           OPEN INPUT F
           PERFORM UNTIL EOF
               READ F AT END SET EOF TO TRUE END-READ
               ADD REC TO TOTAL
           END-PERFORM
           CLOSE F
           DISPLAY "TOTAL = " TOTAL
```

It prints `TOTAL = 00090`. This is the **process-after-EOF / missing-priming-read
bug** — the most common COBOL file mistake. The `READ` that hits end-of-file sets
the flag but leaves `REC` holding the previous record (`030`), and `ADD` runs
unconditionally before `UNTIL EOF` is re-tested, so the last record is counted
twice: `10 + 20 + 30 + 30 = 90`. Two fixes: the **priming read** (one `READ`
before the loop, the loop's own `READ` at the bottom) or `READ … NOT AT END
ADD …` so the body only runs when a record was actually delivered.
