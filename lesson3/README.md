# Lesson 3 — Control flow

## What this lesson covers

- **Paragraphs** as both labels and callable units. `PERFORM <para>` is a gosub:
  no arguments, no locals, no stack frames — all data is global.
- `PERFORM` as the loop construct in every form: `… N TIMES`, `… UNTIL cond`,
  `… VARYING v FROM a BY s UNTIL cond`, and each one **inline** (body between
  `PERFORM` and `END-PERFORM`, no paragraph needed).
- The **fall-through danger**: paragraphs are just labels, so execution runs off
  the end of one paragraph straight into the next unless something (`STOP RUN`,
  `GOBACK`, or a `PERFORM` boundary) stops it.
- `EVALUATE TRUE` — a switch with guards; the first `WHEN` whose condition holds
  wins, so order matters (`100` satisfies both a "perfect" and a "passing" rule).
- **88-level condition names**: named boolean *views* over a field, occupying no
  storage. `THRU` gives ranges; multiple values are allowed; conditions can be
  composed with `AND`. An 88 cannot hold an *expression* — to test a computed
  quantity, materialize it into a field and attach the 88 there.

## Demo — `flow.cob`

Walks through `PERFORM` (call form, `VARYING` driving a paragraph, and inline
`VARYING` with a negative step), `EVALUATE TRUE` with ordered `WHEN`s, and 88s
over a score field. The header comment explains the gosub semantics.

```sh
cobc -x flow.cob && ./flow
```

## Exercise — `fizzbuzz.cob`

The classic, COBOL-flavored: for 1 through 30, print `Fizz` (÷3), `Buzz` (÷5),
`FizzBuzz` (÷15), else the number.

Constraints that make it teach:

1. **One paragraph per concern** — a `MAIN-PARA` whose loop `PERFORM`s a
   `CLASSIFY-ONE` paragraph.
2. Use `EVALUATE TRUE`; test divisibility with `FUNCTION MOD(N, 3) = 0`, via
   88-levels on the remainder fields (`88 DIV-BY-3 VALUE 0`).
3. Print plain numbers **without leading zeros** — a Lesson 2 callback: `MOVE`
   through an edited `PIC Z9` field.

### Acceptance test

```sh
$ ./fizzbuzz | head -16
 1
 2
Fizz
 4
Buzz
Fizz
 7
 8
Fizz
Buzz
11
Fizz
13
14
FizzBuzz
16
```

## The period trap

In COBOL-85, a period **terminates every open scope** — an `IF`, a `PERFORM`, an
`EVALUATE`. A stray period in the middle of an `IF` silently ends it early, so
statements you meant to be conditional run unconditionally. Prefer the explicit
scope terminators (`END-IF`, `END-PERFORM`, `END-EVALUATE`) and place a single
period only at the true end of the sentence.

## Predict-before-you-run puzzle

`N` is `0`, so the `IF` is false. What does this print?

```cobol
       01 N PIC 9 VALUE 0.
       ...
           IF N = 1
               DISPLAY "one"
               DISPLAY "uno".
               DISPLAY "always".
           STOP RUN.
```

It prints `always` — nothing else. The period after `"uno"` **ends the `IF`**, so
only `"one"` and `"uno"` are conditional (and both are skipped, since `N ≠ 1`).
`DISPLAY "always"` sits *outside* the `IF` and runs unconditionally. This is the
period trap made concrete: the indentation lies, but the period rules. Replace
the inner period with `END-IF` and `"always"` becomes conditional like you
intended.
