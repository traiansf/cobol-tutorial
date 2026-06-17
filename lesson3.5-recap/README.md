# Recap — integrative review of lessons 1–3

A single exercise that exercises everything from the first three lessons at
once, before moving on to tables. No new concepts — just consolidation.

## Exercise — `savings.cob`

A savings-account simulator that projects a balance year by year with compound
interest.

**Input** (three `ACCEPT`s, via the `NUMVAL` buffer idiom):

1. Starting balance (e.g. `1000.00`)
2. Annual interest rate in percent (e.g. `5.0`)
3. Number of years (1–99)

**Requirements:**

1. **Input** (L2): `ACCEPT` into a `PIC X` buffer, convert with `FUNCTION
   NUMVAL`.
2. **Validation loop** (L2+L3): re-prompt until the rate is in range, driven by
   a `PERFORM UNTIL` over an **88-level** (`VALID-RATE VALUE 0 THRU 25`).
3. **Projection** (L2+L3): a `PERFORM VARYING` over the years; each year
   `COMPUTE` the new balance `ROUNDED` to cents with an `ON SIZE ERROR` that
   exits the loop early.
4. **Output** (L2): one line per year through an edited picture.
5. **Classification** (L3): `EVALUATE TRUE` with 88-levels on the final balance
   — `< $2,000` → `KEEP SAVING`, `$2,000–$9,999.99` → `NICE NEST EGG`,
   `$10,000+` → `TIME TO INVEST`.
6. **Structure** (L3): separate paragraphs per phase, called from a main.

### Acceptance test

```sh
$ printf '%s\n' 1000.00 5.0 10 | ./savings | tail -3
year  9:              $1,551.34
year 10:              $1,628.91
KEEP SAVING
```

The balance must be rounded **each year**, not once at the end — the year-by-year
cents (`…1157.63`, `…1276.29`, …) catch the difference.

## Robustness notes worth keeping

Two input gotchas this exercise surfaced, both worth defending against:

- **Sign stripping.** `FUNCTION NUMVAL("-500")` stored into an *unsigned* field
  silently becomes `500` — it is not a size error. Validate on a signed work
  field (`PIC S…`) before moving into the unsigned target.
- **Non-numeric input.** `FUNCTION NUMVAL("abc")` returns `0` with no complaint.
  Guard input with a user-defined `CLASS` (a COBOL-85, portable approach) or
  `FUNCTION TEST-NUMVAL` (COBOL-2014) before trusting it.
