# Lesson 1 — Anatomy of a COBOL program

## What this lesson covers

- COBOL's **fixed-format** column rules (the punch-card legacy) and why every
  line looks indented by seven spaces.
- The **four divisions**, always in order: `IDENTIFICATION`, `ENVIRONMENT`,
  `DATA`, `PROCEDURE`. Empty divisions may be omitted.
- The two most basic verbs: `DISPLAY` (write to console) and `ACCEPT` (read a
  line from console).
- A first taste of the `DATA DIVISION`: `WORKING-STORAGE` and `PIC X(n)` for a
  fixed-width text field.

The column rules, which the strict compiler config enforces as hard errors:

```
cols 1-6   sequence area      (leave blank)
col  7     indicator          '*' = comment, '-' = continuation
cols 8-11  Area A             division / section / paragraph / 01 & 88 levels
cols 12-72 Area B             statements
cols 73+   ignored entirely
```

## Demo — `hello.cob`

The smallest complete program: just `IDENTIFICATION` and `PROCEDURE` divisions,
a `DISPLAY`, and `STOP RUN`. Read the header comment for the column rules and
the division roster.

```sh
cobc -x hello.cob && ./hello
```

## Exercise — `greet.cob`

Write a program that reads a name from the console and greets the user.

1. Declare `USER-NAME PIC X(20)` in `WORKING-STORAGE`.
2. `ACCEPT` a name into it, then `DISPLAY "Hello, " USER-NAME "!"`.

### Acceptance test

```sh
$ echo 'Ada' | ./greet
Hello, Ada                 !
```

Note the trailing spaces before `!`: `USER-NAME` is a fixed 20-byte field, so a
short name is space-padded to the full width. That padding *is* the lesson —
COBOL text fields have no length, only width. (Trimming it is a Lesson 2/3
topic.)

## Predict-before-you-run puzzle

Two five-byte fields, each holding a short value. What does this print?

```cobol
       01 FIRST-NAME PIC X(5) VALUE "Jo".
       01 LAST-NAME  PIC X(5) VALUE "Doe".
       ...
           DISPLAY "[" FIRST-NAME LAST-NAME "]".
```

It prints `[Jo   Doe  ]`. Each field is exactly five bytes, **left-justified and
space-padded** — so `FIRST-NAME` is `"Jo   "` and `LAST-NAME` is `"Doe  "`. The
padding lands *between* the two values, not just at the end: there is no
delimiter and no concatenation operator, `DISPLAY` simply emits each field's raw
bytes in turn. A fixed-width field has a width, never a length.
