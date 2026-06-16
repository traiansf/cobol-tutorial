      ******************************************************************
      *  LESSON 5 -- SEQUENTIAL FILE I/O                               *
      *                                                                *
      *  The DATA DIVISION layout you learned in lesson 4 IS the       *
      *  on-disk record. Here we write records to a file and read      *
      *  them back. Compile and run:                                   *
      *      cobc -x files.cob && ./files                              *
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FILES.

      *  ----------------------------------------------------------
      *  1. WHERE FILES ARE DECLARED: three places, not one
      *  ----------------------------------------------------------
      *  A file touches three divisions. This spread-out wiring is
      *  COBOL's most un-C-like feature:
      *    (a) FILE-CONTROL (here) names a logical file, binds it to
      *        a physical name, and picks an ORGANIZATION.
      *    (b) FD in the FILE SECTION describes the record layout.
      *    (c) PROCEDURE DIVISION does OPEN/READ/WRITE/CLOSE.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EMP-FILE
               ASSIGN TO "employees.dat"
      *  ORGANIZATION LINE SEQUENTIAL = ordinary text file, one
      *  record per newline-terminated line. This is GnuCOBOL/
      *  Micro Focus; it is NOT classic mainframe COBOL, where you
      *  get fixed-length records with no line terminators (plain
      *  ORGANIZATION SEQUENTIAL) living in a dataset. Knowing which
      *  you have matters: LINE SEQUENTIAL strips trailing spaces on
      *  write (see the puzzle), record SEQUENTIAL does not.
               ORGANIZATION IS LINE SEQUENTIAL
      *  FILE STATUS gives you the 2-char I/O result after EVERY
      *  file op. This is the professional alternative to letting a
      *  bad OPEN crash the run. "00"=ok, "10"=end of file,
      *  "35"=file not found on OPEN INPUT, "37"/"39" etc.
               FILE STATUS IS WS-STATUS.

       DATA DIVISION.
       FILE SECTION.
      *  The FD's 01 record is a BUFFER owned by the file. It is
      *  not valid before OPEN or after CLOSE, and every READ
      *  overwrites it. Think of it as a window onto the I/O system's
      *  memory, not your own variable.
       FD  EMP-FILE.
       01  EMP-RECORD.
           05 EMP-ID     PIC 9(4).
           05 EMP-NAME   PIC X(12).
           05 EMP-SAL    PIC 9(5)V99.

       WORKING-STORAGE SECTION.
       01 WS-STATUS      PIC XX.
           88 STATUS-OK      VALUE "00".
           88 END-OF-FILE    VALUE "10".

      *  A SAFE place to keep a record after CLOSE, and the target
      *  of READ INTO / source of WRITE FROM (a MOVE fused onto the
      *  I/O op). These live in WORKING-STORAGE, so they survive.
       01 WS-EMP.
           05 WS-ID      PIC 9(4).
           05 WS-NAME    PIC X(12).
           05 WS-SAL     PIC 9(5)V99.

       01 WS-SAL-PRETTY  PIC $$$,$$9.99.
       01 WS-COUNT       PIC 99 VALUE 0.

       PROCEDURE DIVISION.
       MAIN-PARA.
           PERFORM WRITE-FILE
           PERFORM READ-FILE
           PERFORM SHOW-MISSING-FILE
           STOP RUN.

       WRITE-FILE.
           DISPLAY "=== 1. writing employees.dat (OPEN OUTPUT) ==="
      *  OPEN OUTPUT creates/truncates. OPEN EXTEND appends.
      *  OPEN I-O opens for read+rewrite (random files).
           OPEN OUTPUT EMP-FILE
           IF NOT STATUS-OK
               DISPLAY "open failed, status=" WS-STATUS
               STOP RUN
           END-IF

      *  Build a record in the FD buffer, then WRITE it. WRITE
      *  emits exactly the bytes of EMP-RECORD (here 4+12+7 = 23).
           MOVE 1001 TO EMP-ID
           MOVE "ADA"  TO EMP-NAME
           MOVE 4200.50 TO EMP-SAL
           WRITE EMP-RECORD

      *  WRITE FROM ws-area is "MOVE ws-area TO EMP-RECORD" then
      *  WRITE, in one statement.
           MOVE 1002 TO WS-ID
           MOVE "GRACE" TO WS-NAME
           MOVE 5300.00 TO WS-SAL
           WRITE EMP-RECORD FROM WS-EMP

           MOVE 1003 TO WS-ID
           MOVE "LINUS" TO WS-NAME
           MOVE 999.99 TO WS-SAL
           WRITE EMP-RECORD FROM WS-EMP

           CLOSE EMP-FILE
           DISPLAY "wrote 3 records, status=" WS-STATUS
           DISPLAY " "
           .

       READ-FILE.
           DISPLAY "=== 2. reading it back (OPEN INPUT) ==="
           OPEN INPUT EMP-FILE
           IF NOT STATUS-OK
               DISPLAY "open failed, status=" WS-STATUS
               STOP RUN
           END-IF

      *  The canonical loop: READ ... AT END sets the flag; the
      *  PERFORM UNTIL tests it. READ INTO copies the buffer into a
      *  WORKING-STORAGE record in the same breath.
      *  NOTE the priming-read shape -- see the puzzle for why the
      *  naive shape double-counts the last record.
           READ EMP-FILE INTO WS-EMP
               AT END CONTINUE
           END-READ
           PERFORM UNTIL END-OF-FILE
               ADD 1 TO WS-COUNT
               MOVE WS-SAL TO WS-SAL-PRETTY
               DISPLAY "  id=" WS-ID " name=" WS-NAME
                   " sal=" WS-SAL-PRETTY
               READ EMP-FILE INTO WS-EMP
                   AT END CONTINUE
               END-READ
           END-PERFORM

           CLOSE EMP-FILE
           DISPLAY "read " WS-COUNT " records, status=" WS-STATUS
      *  Note EMP-SAL stored 4200.50 as digits "0420050" -- the
      *  V holds no byte on disk, exactly like lesson 4.
           DISPLAY " "
           .

       SHOW-MISSING-FILE.
           DISPLAY "=== 3. FILE STATUS earns its keep ==="
      *  Re-point the SELECT at a file that does not exist would
      *  need a separate SELECT; instead we just show the pattern:
      *  open a name we never created.
           OPEN INPUT EMP-FILE
           CLOSE EMP-FILE
           DISPLAY "opened existing file, status was=" WS-STATUS
           DISPLAY "(status 35 is what you'd see if it were gone)"
           .
