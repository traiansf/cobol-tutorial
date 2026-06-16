# Lesson 4 — Tables, group items, and REDEFINES

## What this lesson covers

- **A group item is a memory map, not a struct.** Level numbers express
  containment; elementary items lay out byte-by-byte, in source order, with no
  padding and no alignment (for `USAGE DISPLAY`). The `DATA DIVISION` *is* the
  record/file format — this is the deep reason COBOL maps cleanly onto flat
  files and punch-card columns.
- **Group `MOVE` is a byte copy** (`memcpy`), treating both sides as `PIC X(n)`,
  whereas an elementary numeric `MOVE` aligns decimal points. Same field names,
  very different bytes.
- **`OCCURS`** — the table. The clause goes on the repeated *element*; the
  enclosing group is "the array." Subscripts are **1-based**, parenthesized, and
  may be literals, names, or `±` expressions. A subscript compiles to raw offset
  arithmetic — **no bounds checking** unless you build with `-debug`/`-fec=bound`
  (IBM: `SSRANGE`).
- **`REDEFINES`** — type punning as a declaration (a C `union`). It overlays a
  second layout on the same bytes, must immediately follow the redefined item at
  the same level, and takes no `VALUE`. The classic idiom: write constants as one
  literal blob, then redefine it as a table (pre-2002 COBOL had no table
  literals, so this *was* the constant array — still the most portable form).

Dialect note: `VALUE` on an `OCCURS` item is COBOL-2002+/GnuCOBOL/modern IBM;
COBOL-85 forbade it, which is exactly why the `REDEFINES` constant-table idiom
exists.

## Demo — `tables.cob`

Four sections, matching the topics above: group layout (with a raw-byte dump
showing `V` holds no storage), group vs elementary `MOVE`, `OCCURS` with
1-based subscripts, and the `REDEFINES` month-name constant table.

```sh
cobc -x tables.cob && ./tables
# turn on runtime bounds checking:
cobc -x -debug tables.cob && ./tables
```

## Exercise — `sales.cob`

A monthly sales report driven by two tables.

1. **Month-name constant table** — `JAN`–`DEC` via the FILLER + `REDEFINES` +
   `OCCURS 12` idiom from the demo.
2. **Sales table** — `PIC 9(5)V99 OCCURS 12`.
3. **Input** — 12 `ACCEPT`s with the `NUMVAL` idiom, prompting with the month
   table itself (`"Sales for JAN:"`).
4. **Compute** with `PERFORM VARYING`: total, average (`ROUNDED`), and the **best
   month** — track the winning *subscript*, not just the value, so you can print
   both name and amount. Prime the scan with element 1 and loop from 2.
5. **Output** — one line per month (name + edited amount), then `TOTAL`,
   `AVERAGE`, and `BEST MONTH`.

### Acceptance test

Inputs `1000.00 1250.50 980.25 1100.00 2100.50 1200.00 900.00 1350.25 1450.50
1600.00 1750.25 1500.75`:

```sh
$ printf '%s\n' 1000.00 1250.50 980.25 1100.00 2100.50 1200.00 \
    900.00 1350.25 1450.50 1600.00 1750.25 1500.75 | ./sales | tail -4
Sales for Dec: $ 1,500.75
TOTAL:      $   16,183.00
AVERAGE:       $ 1,348.58
BEST MONTH May $ 2,100.50
```

The maximum is **mid-table** (May) on purpose — it catches scan-initialization
bugs that "last month wins" inputs would hide.

## Predict-before-you-run puzzle

`RAW` is `PIC X(5) VALUE "123AB"`, redefined as `ITM PIC 9 OCCURS 3` followed by
`TAG PIC XX`, with `I PIC 9 VALUE 4`. What do these print — plain `cobc -x`, and
with `cobc -x -debug`?

```cobol
           DISPLAY "ITM(2) = " ITM(2)
           DISPLAY "ITM(I) = " ITM(I)
           DISPLAY "TAG    = " TAG
```

Plain: `ITM(2)=2`, then `ITM(4)` reads one byte past the table — straight into
`TAG`'s first byte — and prints `A`; `TAG=AB`. `PIC 9` enforces nothing on read;
declarations describe layout, not invariants. With `-debug`, the second line
aborts: *subscript of 'ITM' out of bounds: 4* — but only **after** `ITM(2)=2`
has printed, because the check fires per access at run time. Out-of-bounds
*writes* are how COBOL silently corrupts neighboring fields; there is no
segfault to save you.
