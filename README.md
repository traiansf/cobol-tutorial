# Learning COBOL — a hands-on tutorial

An exercise-driven COBOL course aimed at **experienced programmers** picking up
the language for the first time. Each lesson contrasts COBOL with concepts you
already know from other languages, explains the historical "why," and flags
what is dialect-specific (GnuCOBOL vs IBM mainframe, COBOL-85 vs 2002+).

This is not a reference manual. It is a worked path: read a heavily annotated
demo, then write a program from scratch against a spec, then check it against an
acceptance test.

## How each lesson is structured

| Piece | What it is |
|-------|------------|
| **Annotated demo** (`*.cob`, tracked) | A runnable program whose comments *are* the lesson. Read it top to bottom, compile it, run it. |
| **Exercise** (described in the lesson README) | You write this one yourself. The solution file is git-ignored on purpose so the repo stays a clean starting point. |
| **Predict-before-you-run puzzle** | A short snippet with a subtle gotcha. Predict the output before compiling — that is where the learning sticks. |
| **Acceptance test** | A concrete `printf … | ./prog` invocation with expected output, so "done" is unambiguous. |

## Lessons

| # | Topic | Demo | Exercise |
|---|-------|------|----------|
| [1](lesson1/README.md) | Program anatomy, the four divisions, fixed-format columns, `DISPLAY`/`ACCEPT` | `hello.cob` | `greet.cob` |
| [2](lesson2/README.md) | The `PICTURE` system, implied decimals, edited fields, arithmetic, `ON SIZE ERROR`, the `NUMVAL` input idiom | `pictures.cob` | `invoice.cob` |
| [3](lesson3/README.md) | Paragraphs, `PERFORM` (call + all loop forms), `EVALUATE TRUE`, 88-level condition names, the period trap | `flow.cob` | `fizzbuzz.cob` |
| [recap 1–3](lesson3.5-recap/README.md) | Integrative review of lessons 1–3 | — | `savings.cob` |
| [4](lesson4/README.md) | Tables (`OCCURS`), group items as memory layout, `REDEFINES`, 1-based subscripting | `tables.cob` | `sales.cob` |
| [5](lesson5/README.md) | Sequential file I/O: `SELECT`/`FD`, `OPEN`/`READ`/`WRITE`/`CLOSE`, `FILE STATUS` | `files.cob` | `report.cob` |
| [6](lesson6/README.md) | Indexed files: `ORGANIZATION INDEXED`, `RECORD KEY`, `READ`/`REWRITE`/`DELETE`/`READ NEXT`, `INVALID KEY` | `master.cob` | `catalog.cob` |
| [7](lesson7/README.md) | Indexed files pt. 2: `START` range scans, `ALTERNATE RECORD KEY`, the key of reference | `altkey.cob` | `directory.cob` |
| [recap 4–7](lesson7.5-recap/README.md) | Integrative review of lessons 4–7 | — | `ledger.cob` |

## Toolchain

- **GnuCOBOL 3.2.0**, built from source into `/usr/local`. (The distro packages
  `gnucobol3` 3.1.2 and the `gnucobol4` snapshot were removed — neither exposes
  `-fareacheck`, which this tutorial relies on.)
- `libdb` is installed for indexed-file support in a future lesson.

### Fixed format is enforced on purpose

The compiler default config (`/usr/local/share/gnucobol/config/default.conf`)
has been set to be strict, so the column discipline is a hard rule, not a
suggestion:

```
format:     cobol85
areacheck:  yes
```

With `areacheck: yes`, a statement that strays into **Area A** (columns 8–11)
is a hard error, not a warning — which is exactly the mainframe behavior worth
building muscle memory for. **Caveat:** re-running `make install` for GnuCOBOL
overwrites `default.conf`; reapply those two lines afterward.

The column rules (a punch-card legacy) every source file obeys:

```
cols 1-6   sequence area      (leave blank)
col  7     indicator          '*' = comment, '-' = continuation
cols 8-11  Area A             division / section / paragraph / 01 & 88 levels
cols 12-72 Area B             statements
cols 73+   ignored entirely
```

The `.vscode/settings.json` in this repo draws rulers at columns 7, 11, and 72
to make those boundaries visible.

## Building and running

Every program is a standalone `cobc -x` build:

```sh
cd lesson1
cobc -x hello.cob      # produces ./hello
./hello
```

Add `-Wall` for more warnings (the bundled VSCode build task does this), or
`-debug` to turn on runtime subscript-bounds and other checks:

```sh
cobc -x -debug lesson4/tables.cob
```

In VSCode, **Run Build Task** (`Ctrl+Shift+B`) compiles the current file with
`cobc -x -Wall` and routes errors to the Problems panel.

## What's ignored

`.gitignore` keeps the repo a clean starting point: it excludes the compiled
binaries, the exercise *solution* files (you write those), and generated data
(`employees.dat`, `report.txt`). The annotated demos, lesson READMEs, and
provided data files (`lesson5/sales.dat`) are tracked.
