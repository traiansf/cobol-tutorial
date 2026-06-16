# Lesson 2 — The PICTURE system

## What this lesson covers

- `PIC` as a description of **both** memory layout and display format, character
  by character: `X` (any char), `9` (a digit, stored as text), `V` (implied
  decimal point — takes no storage), `S` (signed).
- Why COBOL arithmetic on decimal digits is **exact** — no binary-float rounding
  — and why banks still run on it.
- **Edited pictures** as output templates: `Z` (zero-suppressed digit), and the
  insertion characters `, . $ + -`. You cannot do arithmetic on an edited field;
  you `MOVE` a number into it and the move performs the formatting.
- Arithmetic verbs: `COMPUTE`, `MULTIPLY … GIVING`, `ADD … TO … GIVING`, the
  `ROUNDED` phrase, and the `ON SIZE ERROR` / `END-…` scope terminators.
- The **input idiom**: console `ACCEPT` truncates input *as text* to the field
  width, so read into a `PIC X` buffer and convert with `FUNCTION NUMVAL`.

## Demo — `pictures.cob`

Shows raw vs edited display of a `9(4)V99` price (note the `V` holds no byte),
and a `MULTIPLY … GIVING` into a wide edited total.

```sh
cobc -x pictures.cob && ./pictures
```

## Exercise — `invoice.cob`

Compute an invoice from a quantity and a unit price.

1. Read **quantity** and **unit price** using the `NUMVAL` idiom (`ACCEPT` into a
   `PIC X(20)` buffer, then `COMPUTE … = FUNCTION NUMVAL(buffer)`).
2. Compute `NET = QUANTITY × UNIT-PRICE`, `TAX = NET × 0.19` (`ROUNDED`), and
   `GROSS = NET + TAX`.
3. Guard **every** arithmetic step with `ON SIZE ERROR` that prints a message
   and aborts (`STOP RUN`) — a silent high-order truncation must never pass.
4. Print each amount through an edited picture (`$ZZZ,ZZZ,ZZ9.99`).

### Acceptance test

```sh
$ printf '7\n1234.50\n' | ./invoice
enter quantity:
enter unit price:
NET:   $      8,641.50
TAX:   $      1,641.89
GROSS: $     10,283.39
```

The tax check: `8641.50 × 0.19 = 1641.885`, rounded **half-up** to `1641.89`.

## Gotchas to internalize

- **Silent high-order truncation.** Assigning a value too wide for the target
  drops the leading digits with no error *unless* you attach `ON SIZE ERROR`.
- **`ACCEPT` truncates as text.** `ACCEPT`-ing directly into a numeric field
  width-truncates the raw characters before conversion, producing nonsense for
  long input. The `PIC X` buffer + `NUMVAL` idiom sidesteps it.

## Predict-before-you-run puzzle

`X` is two digits wide. What does this print — and why is there no error?

```cobol
       01 X PIC 99 VALUE 0.
       ...
           COMPUTE X = 50 + 75
           DISPLAY "X = " X
```

It prints `X = 25`. The sum is `125`, but `X` holds only two digits, so the
**high-order** `1` is silently dropped — `125` becomes `25`. This is the
signature Lesson 2 trap: overflow into too-narrow a field is *not* an error by
default; the leading digits just vanish. Attach `ON SIZE ERROR` to the
`COMPUTE` and the same statement instead runs your handler. (`ROUNDED` would not
help here — it governs the *low*-order end, not the high-order overflow.)
