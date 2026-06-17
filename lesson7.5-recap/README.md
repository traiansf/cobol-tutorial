# Recap — integrative review of lessons 4–7

One exercise that exercises everything from tables through indexed files at once.
No new concepts — consolidation across four lessons.

## Exercise — `ledger.cob`

A regional sales ledger that ingests a flat transaction file, accumulates totals
into a keyed master, and reports them with month names.

What it integrates:

- **Lesson 4** — a `REDEFINES` month-name constant table for output.
- **Lesson 5** — sequential read of the transaction file.
- **Lesson 6** — an indexed master, `OPEN I-O`, and the **upsert** pattern
  (`READ` by key → `REWRITE` if found, `WRITE` if `INVALID KEY`).
- **Lesson 7** — a **composite primary key** (region+month) plus an **alternate
  key** on region `WITH DUPLICATES` for the subtotal query.

`ledger.dat` is **provided** (tracked); note `NW 01` appears twice and must
accumulate:

```
NW 01 1000.00
SE 01 1500.00
NW 03 800.00
NW 01 250.00
SE 02 600.00
```

### Requirements

1. **Read** `ledger.dat` (`LINE SEQUENTIAL`): region `X(2)`, month `9(2)`,
   amount (text → `FUNCTION NUMVAL`).
2. **Build** `master.idx` (`INDEXED`): `RECORD KEY` = a composite group of
   region+month (4 bytes); `ALTERNATE RECORD KEY` = region `WITH DUPLICATES`.
   For each input line, **upsert**: `READ` by the composite key; if found, `ADD`
   to its amount and `REWRITE`; on `INVALID KEY`, `MOVE` the amount and `WRITE`.
3. **Report** every entry in key order (`READ NEXT`), translating the month
   number to a name through a `REDEFINES` table.
4. **Subtotal**: for region `NW`, `READ` on the alternate key and walk its
   duplicates, summing the amounts.
5. `FILE STATUS` discipline throughout; graceful stop if `ledger.dat` is missing.

### Acceptance test

```sh
$ ./ledger
--- ledger (key order) ---
  NW Jan     $1,250.00
  NW Mar       $800.00
  SE Jan     $1,500.00
  SE Feb       $600.00
--- region NW subtotal ---
  NW total:     $2,050.00
```

`NW Jan` is `1,250.00` — the two `NW 01` lines accumulated. Exact spacing is
yours; the values and key order are what matter.

## The trap this exercise is built to catch

The upsert is the crux, and there is a subtle scope bug waiting in it. If you
write:

```cobol
           READ MST-FILE KEY IS MST-KEY
               INVALID KEY
                   MOVE AMT TO M-AMOUNT
                   WRITE MST-REC
               NOT INVALID KEY          *> binds to WRITE, not READ!
                   ADD AMT TO M-AMOUNT
                   REWRITE MST-REC
           END-READ
```

…the inner `WRITE` (which itself accepts `INVALID KEY`/`NOT INVALID KEY`)
**swallows the `READ`'s `NOT INVALID KEY`**. A successful `WRITE` then runs the
`ADD`+`REWRITE`, so brand-new records get counted twice and existing keys never
update. This is the Lesson 3 scope-terminator lesson resurfacing inside file I/O.

The fix is the standard idiom: don't nest key-bearing verbs in the `READ`'s
phrases. Set a flag, then branch after `END-READ`:

```cobol
           SET REC-NEW TO TRUE
           READ MST-FILE KEY IS MST-KEY
               INVALID KEY SET REC-NEW TO TRUE
               NOT INVALID KEY SET REC-FOUND TO TRUE
           END-READ
           IF REC-FOUND
               ADD AMT TO M-AMOUNT
               REWRITE MST-REC
           ELSE
               MOVE AMT TO M-AMOUNT
               WRITE MST-REC
           END-IF
```

The acceptance numbers are chosen to expose the bug: hit it and `NW Jan` reads
`$2,000.00` instead of `$1,250.00`.
