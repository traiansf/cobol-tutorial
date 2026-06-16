      ******************************************************************
      *  LESSON 6 -- INDEXED FILES (keyed records)                     *
      *                                                                *
      *  Lesson 5 read a flat file front to back. An INDEXED file is a *
      *  keyed store: you READ/REWRITE/DELETE a record BY ITS KEY in   *
      *  O(log n), and the file stays sorted by key no matter what     *
      *  order you insert. This is COBOL's built-in key-value store /  *
      *  on-disk B-tree -- the mainframe calls it VSAM KSDS.           *
      *                                                                *
      *      cobc -x master.cob && ./master                            *
      *                                                                *
      *  FILE STATUS codes you will meet here:                         *
      *      00 ok    10 EOF (READ NEXT)   22 duplicate key on WRITE   *
      *      23 record-not-found (READ/DELETE/START)                   *
      *      35 file not found on OPEN INPUT/I-O                       *
      *  Prefer the INVALID KEY phrase over hard-coding a number: a    *
      *  missing-key REWRITE reports 21 in GnuCOBOL, not 23, yet       *
      *  INVALID KEY catches all of them.                              *
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. MASTER.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EMP-FILE
               ASSIGN TO "employees.idx"
      *  Three clauses make a file indexed instead of sequential:
               ORGANIZATION IS INDEXED
      *  ACCESS DYNAMIC = mix random (READ by key) and sequential
      *  (READ NEXT) on the same open. SEQUENTIAL or RANDOM lock you
      *  into one style; DYNAMIC is the everyday choice.
               ACCESS MODE IS DYNAMIC
      *  RECORD KEY names the PRIMARY key -- it MUST be a field
      *  inside the FD record below. Duplicates are rejected (22).
               RECORD KEY IS EMP-ID
      *  An ALTERNATE key gives a second lookup path; WITH DUPLICATES
      *  lets several records share an alternate value (status 02 on
      *  write signals a stored duplicate, not an error).
               ALTERNATE RECORD KEY IS EMP-DEPT WITH DUPLICATES
               FILE STATUS IS WS-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  EMP-FILE.
       01  EMP-RECORD.
           05 EMP-ID     PIC 9(4).
           05 EMP-DEPT   PIC X(4).
           05 EMP-NAME   PIC X(12).
           05 EMP-SAL    PIC 9(5)V99.

       WORKING-STORAGE SECTION.
       01 WS-STATUS      PIC XX.
           88 IO-OK          VALUE "00".
           88 END-OF-FILE    VALUE "10".
           88 DUP-KEY        VALUE "22".
           88 NOT-FOUND      VALUE "23".
       01 WS-SAL-PRETTY  PIC $$$,$$9.99.

       PROCEDURE DIVISION.
       MAIN-PARA.
           PERFORM LOAD-FILE
           PERFORM RANDOM-OPS
           PERFORM DUMP-IN-KEY-ORDER
           STOP RUN.

       LOAD-FILE.
           DISPLAY "=== 1. load (OPEN OUTPUT, WRITE), out of order ==="
      *  OPEN OUTPUT creates/truncates the indexed file.
           OPEN OUTPUT EMP-FILE
           PERFORM WRITE-1003
           PERFORM WRITE-1001
           PERFORM WRITE-1002
           CLOSE EMP-FILE
           DISPLAY "loaded 3 records (ids 1003, 1001, 1002)"
           DISPLAY " "
           .

       WRITE-1003.
           MOVE 1003 TO EMP-ID    MOVE "ENG"  TO EMP-DEPT
           MOVE "LINUS"  TO EMP-NAME  MOVE 999.99 TO EMP-SAL
           WRITE EMP-RECORD
           .
       WRITE-1001.
           MOVE 1001 TO EMP-ID    MOVE "ENG"  TO EMP-DEPT
           MOVE "ADA"    TO EMP-NAME  MOVE 4200.50 TO EMP-SAL
           WRITE EMP-RECORD
           .
       WRITE-1002.
           MOVE 1002 TO EMP-ID    MOVE "OPS"  TO EMP-DEPT
           MOVE "GRACE"  TO EMP-NAME  MOVE 5300.00 TO EMP-SAL
           WRITE EMP-RECORD
           .

       RANDOM-OPS.
           DISPLAY "=== 2. random access (OPEN I-O) ==="
      *  OPEN I-O = read + write + rewrite + delete on existing file.
           OPEN I-O EMP-FILE
           IF NOT IO-OK
               DISPLAY "open I-O failed, status=" WS-STATUS
               STOP RUN
           END-IF

      *  RANDOM READ: set the key field, then READ. Status 23 means
      *  no record with that key.
           MOVE 1002 TO EMP-ID
           READ EMP-FILE
               KEY IS EMP-ID
               INVALID KEY DISPLAY "1002 not found"
           END-READ
           IF IO-OK
               MOVE EMP-SAL TO WS-SAL-PRETTY
               DISPLAY "  read 1002: " EMP-NAME " " WS-SAL-PRETTY
           END-IF

      *  REWRITE updates the record whose key matches (here, 1002's
      *  raise). REWRITE on a missing key gives status 23.
           ADD 700.00 TO EMP-SAL
           REWRITE EMP-RECORD
           DISPLAY "  rewrote 1002 salary, status=" WS-STATUS

      *  WRITE a brand-new key inserts it (kept in sorted position).
           MOVE 1000 TO EMP-ID    MOVE "OPS"  TO EMP-DEPT
           MOVE "HOPPER" TO EMP-NAME  MOVE 6100.00 TO EMP-SAL
           WRITE EMP-RECORD
           DISPLAY "  inserted 1000, status=" WS-STATUS

      *  WRITE an existing key is rejected: status 22, file unchanged.
           MOVE 1001 TO EMP-ID
           MOVE "DUP"    TO EMP-NAME
           WRITE EMP-RECORD
           DISPLAY "  duplicate WRITE 1001, status=" WS-STATUS
           IF DUP-KEY
               DISPLAY "    (22 = rejected; 1001 untouched)"
           END-IF

      *  DELETE removes the keyed record.
           MOVE 1003 TO EMP-ID
           DELETE EMP-FILE
           DISPLAY "  deleted 1003, status=" WS-STATUS

           CLOSE EMP-FILE
           DISPLAY " "
           .

       DUMP-IN-KEY-ORDER.
           DISPLAY "=== 3. sequential dump (READ NEXT) ==="
      *  Even though we inserted 1003,1001,1002 then 1000, READ NEXT
      *  walks the PRIMARY key in ascending order. START would let us
      *  begin partway (e.g. START ... KEY >= 1002) for a range scan.
           OPEN INPUT EMP-FILE
           PERFORM UNTIL END-OF-FILE
               READ EMP-FILE NEXT
                   AT END CONTINUE
               END-READ
               IF IO-OK
                   MOVE EMP-SAL TO WS-SAL-PRETTY
                   DISPLAY "  " EMP-ID " " EMP-DEPT " "
                       EMP-NAME " " WS-SAL-PRETTY
               END-IF
           END-PERFORM
           CLOSE EMP-FILE
           .
