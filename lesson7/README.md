# Lesson 7 — Indexed files, part 2: START & alternate keys

## What this lesson covers

Lesson 6 read records by their primary key. Two more tools complete the picture:

- **`START`** positions the cursor for a **range scan**, then you `READ NEXT`
  from there. Forms use relational spellings: `KEY NOT < x` (≥), `KEY > x`,
  `KEY = x`, `KEY NOT > x` (≤). `INVALID KEY` fires if no record qualifies.
  `START` only sets the **lower bound** of a forward scan — the *upper* bound is
  your loop's job (stop when the key passes your limit).
- **`ALTERNATE RECORD KEY`** gives a second sorted access path. `WITH
  DUPLICATES` lets many records share one alternate value (without it, the second
  record with that value fails `WRITE` with status `22`). A keyed `READ` on the
  alternate lands on the *first* match (lowest primary key among them).
- **The key of reference.** A `START` or a keyed `READ` selects *which index*
  subsequent `READ NEXT`s follow. `START` on the primary → `READ NEXT` walks ids;
  `READ KEY IS EMP-DEPT` → `READ NEXT` walks the dept index instead, rolling
  through the duplicates (in primary order) and then into the next dept value.

Status note: `02` means a `READ` succeeded **and** another record with the same
alternate key follows — still a success, treat it like `00`.

Dialect note: same VSAM-family concepts on the mainframe — an alternate index is
a separate VSAM AIX cluster `DEFINE`d and built (`BLDINDEX`) out-of-band; in
GnuCOBOL the alternate index lives in the same BDB store and is maintained
automatically.

## Demo — `altkey.cob`

Loads five employees (primary key = id, alternate = dept `WITH DUPLICATES`),
then (1) a `START` range scan of ids 1002–1004, and (2) an alternate-key walk of
everyone in `ENG`.

```sh
cobc -x altkey.cob && ./altkey
```

## Exercise — `directory.cob`

A staff directory with two query styles. `staff.dat` is **provided** (tracked),
deliberately out of id order:

```
1001 ENG Ada
1004 SAL Kay
1002 ENG Linus
1005 OPS Grace
1003 SAL Hopper
```

1. **Load** `staff.dat` (`LINE SEQUENTIAL`) into `directory.idx` — `RECORD KEY`
   = badge id `9(4)`, `ALTERNATE RECORD KEY` = dept `X(3) WITH DUPLICATES`,
   record = id + dept + name.
2. **Query A** — everyone in dept `ENG`: keyed `READ` on the alternate, then
   `READ NEXT` while the dept stays `ENG`.
3. **Query B** — badge ids 1002–1004: `START` on the primary (`KEY NOT < 1002`),
   then `READ NEXT` until the id passes 1004.
4. **`FILE STATUS` discipline**; graceful stop if `staff.dat` can't open.

### Acceptance test

```sh
$ ./directory
Dept ENG:
  1001 ENG Ada
  1002 ENG Linus
Badges 1002-1004:
  1002 ENG Linus
  1003 SAL Hopper
  1004 SAL Kay
```

Note Query A returns the `ENG` staff in **id order** (1001, 1002) even though the
file was loaded out of order, and Query B's range is bounded on the low side by
`START` and on the high side by your loop test.

## Predict-before-you-run puzzle

Five employees, primary key = id, alternate = dept `WITH DUPLICATES`:

```
1001 ENG Ada     1002 OPS Grace   1003 ENG Linus
1004 OPS Hopper  1005 ENG Turing
```

```cobol
           MOVE "OPS" TO EMP-DEPT
           READ F KEY IS EMP-DEPT END-READ      *> (a)
           READ F NEXT END-READ                 *> (b)
           READ F NEXT END-READ                 *> (c)
```

Which record (and status) does each line produce?

- **(a)** lands on **1002 Grace** — the first (lowest-id) `OPS` record; the key
  of reference is now `EMP-DEPT`.
- **(b)** is **1004 Hopper**, *not* 1003 — `READ NEXT` follows the **dept**
  index, so it yields the next `OPS` record, skipping the lower-id `ENG` ones.
- **(c)** returns **status `10` (EOF)**: `OPS` sorts after `ENG`, so `1004` was
  the last entry in the alternate index — there is nothing after it. (The record
  area still shows `1004 Hopper`; an at-end `READ` doesn't clear it.) The trap is
  expecting primary-id order (1003/1005) after a *keyed* read — the key of
  reference decides, not the primary key.
