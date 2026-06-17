      ******************************************************************
      *  LESSON 7 -- INDEXED FILES, PART 2: START & ALTERNATE KEYS     *
      *                                                                *
      *  Lesson 6 read records by their PRIMARY key. Two more tools:   *
      *    - START positions the cursor for a RANGE scan (then you     *
      *      READ NEXT from there).                                    *
      *    - ALTERNATE keys give a second sorted access path; WITH     *
      *      DUPLICATES lets many records share one alternate value.   *
      *                                                                *
      *  Key idea: the KEY OF REFERENCE. A START or a keyed READ sets  *
      *  which index subsequent READ NEXTs follow. START on EMP-ID ->  *
      *  READ NEXT walks ids; READ KEY IS EMP-DEPT -> READ NEXT walks  *
      *  the dept index instead.                                       *
      *                                                                *
      *      cobc -x altkey.cob && ./altkey                            *
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ALTKEY.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EMP-FILE
               ASSIGN TO "staff.idx"
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS EMP-ID
      *  A second, non-unique index. Several employees share a dept,
      *  so it MUST say WITH DUPLICATES (else WRITE of the 2nd ENG
      *  record fails with status 22).
               ALTERNATE RECORD KEY IS EMP-DEPT WITH DUPLICATES
               FILE STATUS IS WS-STATUS.

       DATA DIVISION.
       FILE SECTION.
       FD  EMP-FILE.
       01  EMP-RECORD.
           05 EMP-ID     PIC 9(4).
           05 EMP-DEPT   PIC X(3).
           05 EMP-NAME   PIC X(8).

       WORKING-STORAGE SECTION.
       01 WS-STATUS      PIC XX.
           88 IO-OK          VALUE "00".
      *  The standard says 02 = read/write succeeded AND another
      *  record with the same alternate key follows (a one-record
      *  lookahead, still a success). GOTCHA: this GnuCOBOL 3.2 / BDB
      *  build NEVER returns 02 for duplicate alternate keys -- not on
      *  READ NEXT, not on WRITE. It returns 00 throughout. So this
      *  88 is defined-but-never-true here; DEPT-SCAN proves it. Never
      *  use 02 for loop control on this toolchain -- compare the key.
           88 IO-OK-DUP       VALUE "02".
           88 END-OF-FILE    VALUE "10".
       01 WS-WANT-DEPT   PIC X(3).

       PROCEDURE DIVISION.
       MAIN-PARA.
           PERFORM LOAD-FILE
           PERFORM RANGE-SCAN
           PERFORM DEPT-SCAN
           STOP RUN.

       LOAD-FILE.
           OPEN OUTPUT EMP-FILE
           PERFORM W-1001 PERFORM W-1002 PERFORM W-1003
           PERFORM W-1004 PERFORM W-1005
           CLOSE EMP-FILE.
       W-1001.
           MOVE 1001 TO EMP-ID  MOVE "ENG" TO EMP-DEPT
           MOVE "ADA" TO EMP-NAME  WRITE EMP-RECORD.
       W-1002.
           MOVE 1002 TO EMP-ID  MOVE "OPS" TO EMP-DEPT
           MOVE "GRACE" TO EMP-NAME  WRITE EMP-RECORD.
       W-1003.
           MOVE 1003 TO EMP-ID  MOVE "ENG" TO EMP-DEPT
           MOVE "LINUS" TO EMP-NAME  WRITE EMP-RECORD.
       W-1004.
           MOVE 1004 TO EMP-ID  MOVE "OPS" TO EMP-DEPT
           MOVE "HOPPER" TO EMP-NAME  WRITE EMP-RECORD.
       W-1005.
           MOVE 1005 TO EMP-ID  MOVE "ENG" TO EMP-DEPT
           MOVE "TURING" TO EMP-NAME  WRITE EMP-RECORD.

       RANGE-SCAN.
           DISPLAY "=== 1. START: ids 1002 through 1004 ==="
           OPEN INPUT EMP-FILE
      *  Position the cursor at the first record whose id is >= 1002.
      *  "KEY NOT < x" is the COBOL spelling of ">=". INVALID KEY
      *  fires if no record qualifies (e.g. all ids below 1002).
           MOVE 1002 TO EMP-ID
           START EMP-FILE KEY NOT < EMP-ID
               INVALID KEY DISPLAY "  no record >= 1002"
           END-START
      *  READ NEXT now walks the PRIMARY index from the start point.
      *  We stop ourselves once the id passes 1004 -- START sets the
      *  lower bound; the upper bound is your loop's job.
      *  Just IO-OK suffices here: the key of reference is the PRIMARY
      *  key, which is unique, so the "another record shares this key"
      *  status (02) can never occur. See DEPT-SCAN for where it does.
           PERFORM UNTIL END-OF-FILE OR EMP-ID > 1004
               READ EMP-FILE NEXT
                   AT END EXIT PERFORM
               END-READ
               IF IO-OK AND EMP-ID NOT > 1004
                   DISPLAY "  " EMP-ID " " EMP-DEPT " " EMP-NAME
               END-IF
           END-PERFORM
           CLOSE EMP-FILE
           DISPLAY " ".

       DEPT-SCAN.
           DISPLAY "=== 2. ALTERNATE key: everyone in ENG ==="
      *  Now the key of reference is the ALTERNATE EMP-DEPT (WITH
      *  DUPLICATES). The standard says each read of a non-last
      *  duplicate should return 02 and only the LAST ENG record 00.
      *  We DISPLAY the raw status next to each record to test that
      *  claim against reality -- and on this BDB build it is 00 for
      *  every one, including 1001/1003 which clearly have more ENG
      *  records after them. That is the gotcha: do not trust 02.
           OPEN INPUT EMP-FILE
           MOVE "ENG" TO WS-WANT-DEPT
           MOVE WS-WANT-DEPT TO EMP-DEPT
      *  A keyed READ on the alternate index lands on the FIRST
      *  matching record (lowest primary key among the matches) and
      *  makes EMP-DEPT the key of reference.
           READ EMP-FILE KEY IS EMP-DEPT
               INVALID KEY DISPLAY "  no ENG staff"
           END-READ
      *  WS-STATUS still describes the record we are about to display;
      *  the READ NEXT at the bottom overwrites it for the next pass.
      *  The loop stops on the DEPT VALUE changing -- the portable,
      *  toolchain-independent test -- NOT on a 02-vs-00 status.
           PERFORM UNTIL END-OF-FILE OR EMP-DEPT NOT = WS-WANT-DEPT
               DISPLAY "  " EMP-ID " " EMP-DEPT " " EMP-NAME
                   "  st=" WS-STATUS
               READ EMP-FILE NEXT
                   AT END EXIT PERFORM
               END-READ
           END-PERFORM
           CLOSE EMP-FILE.
