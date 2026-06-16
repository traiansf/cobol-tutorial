# Lesson 6 — Indexed files (keyed records)

## What this lesson covers

Lesson 5 read a flat file front to back. An **indexed file** is a keyed store:
you `READ`/`REWRITE`/`DELETE` a record *by its key* in O(log n), and the file
stays sorted by key no matter what order you insert. It is COBOL's built-in
on-disk B-tree / key-value store — the mainframe calls it **VSAM KSDS**.

- **Three `SELECT` clauses** turn a file indexed:
  - `ORGANIZATION IS INDEXED`
  - `ACCESS MODE IS DYNAMIC` — mix random (`READ` by key) and sequential
    (`READ NEXT`) on one open. (`SEQUENTIAL`/`RANDOM` lock you into one style.)
  - `RECORD KEY IS <field>` — the primary key, which **must** be a field inside
    the `FD` record. `ALTERNATE RECORD KEY … WITH DUPLICATES` adds a second
    lookup path.
- **The verbs**:
  - `WRITE` — insert. A duplicate primary key is **rejected** (status `22`); the
    existing record is untouched. `WRITE` never overwrites.
  - `READ … KEY IS <key>` — random fetch; `INVALID KEY` / status `23` if absent.
  - `READ … NEXT` — sequential step in ascending key order.
  - `REWRITE` — update the record whose key matches. It does **not** insert a
    missing key.
  - `DELETE` — remove the keyed record.
  - `START` — position the cursor (e.g. `KEY >= x`) for a subsequent ranged
    `READ NEXT`.
- **`OPEN` modes**: `OUTPUT` (create/load), `I-O` (read + write + rewrite +
  delete), `INPUT`, `EXTEND`.

### Status codes

| code | meaning |
|------|---------|
| `00` | ok |
| `10` | end of file (`READ NEXT`) |
| `22` | duplicate key on `WRITE` |
| `23` | record not found (`READ` / `DELETE` / `START`) |
| `35` | file not found on `OPEN INPUT`/`I-O` |

**Prefer the `INVALID KEY` phrase to hard-coding a number.** GnuCOBOL reports a
missing-key `REWRITE` as **`21`** (sequence error), not `23` — yet `INVALID KEY`
catches `READ`, `REWRITE`, and `DELETE` failures alike. Hard-coding `= "23"`
would silently miss the `REWRITE` case.

Dialect note: GnuCOBOL implements indexed files as an ISAM layer over Berkeley
DB (`libdb`) — a single `*.idx` file here. On the mainframe these are VSAM KSDS
datasets, defined out-of-band via JCL/IDCAMS rather than created by `OPEN
OUTPUT`. The COBOL verbs are the same; the provisioning is not.

## Demo — `master.cob`

Loads three employee records out of order, then in an `OPEN I-O` session does a
random `READ`, a `REWRITE` (raise), an insert, a rejected duplicate `WRITE`
(status `22`), and a `DELETE` — then dumps everything with `READ NEXT` to show
the file is sorted by key and reflects every change.

```sh
cobc -x master.cob && ./master
```

## Exercise — `catalog.cob`

A product catalog that ties Lesson 5 (sequential read) to Lesson 6 (indexed
store). `products.dat` is **provided** (tracked) — four products, deliberately
out of code order:

```
P003 Widget       12.50
P001 Gadget       45.00
P004 Gizmo         7.25
P002 Doohickey   100.00
```

1. **Load**: read `products.dat` (`LINE SEQUENTIAL`) and `WRITE` each product
   into `catalog.idx` (`INDEXED`, `RECORD KEY` = 4-char product code; record =
   code + name `X(12)` + price `9(5)V99`). Convert the price text with
   `FUNCTION NUMVAL`.
2. **Update** in an `OPEN I-O` session:
   - `REWRITE` P001's price to `49.99` (read it first, then rewrite).
   - `WRITE` a new product `P005` `Sprocket` at `3.00`.
   - `DELETE` P003.
   - Random-`READ` `P099` and report *not found* via the `INVALID KEY` phrase
     (do not crash, do not hard-code `"23"`).
3. **Dump**: `READ NEXT` the whole catalog in key order — one line per product
   (code + name + edited price) — then an items count and a price total.
4. **`FILE STATUS` discipline** throughout; if `products.dat` can't be opened,
   report the status and stop cleanly.

### Acceptance test

```sh
$ ./catalog
lookup P099: not found (status 23)
--- catalog (key order) ---
  P001 Gadget           $49.99
  P002 Doohickey       $100.00
  P004 Gizmo             $7.25
  P005 Sprocket          $3.00
Items:  4   Total:    $160.24
```

Note P003 is gone, P001 reflects the rewrite, P005 appears in sorted position —
and the output is in **key order** even though the input file was not. (Exact
wording/spacing is yours; the set of rows, the count `4`, and the total
`$160.24` are what matter.)

## Predict-before-you-run puzzle

An indexed file is loaded with a single record: key `5`, value `"AAAAA"`. Then,
in an `OPEN I-O` session:

```cobol
           MOVE 5 TO K  MOVE "BBBBB" TO V  WRITE REC      *> key 5 again
           MOVE 9 TO K  MOVE "CCCCC" TO V  REWRITE REC    *> key 9 absent
```

What does a subsequent `READ NEXT` dump show — and what status does each verb
return?

The dump shows exactly one record: **`5 AAAAA`**. The `WRITE` of key `5` is a
duplicate, **rejected with status `22`** — `WRITE` never overwrites, so `AAAAA`
survives (not `BBBBB`). The `REWRITE` of key `9` finds no such record, so it is
**rejected and inserts nothing** — and in GnuCOBOL its status is **`21`**, *not*
the `23` you might predict from `READ`/`DELETE`. The lesson: `WRITE` and
`REWRITE` are not interchangeable, neither one is an upsert, and the failure
status isn't even consistent across verbs — which is exactly why you handle
"no such key" with the `INVALID KEY` phrase rather than a magic number.
