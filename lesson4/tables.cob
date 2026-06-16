      ******************************************************************
      *  LESSON 4 -- TABLES (OCCURS), GROUP ITEMS AS MEMORY LAYOUT,    *
      *              REDEFINES, 1-BASED SUBSCRIPTING                   *
      *                                                                *
      *  Annotated demo. Compile and run:                              *
      *      cobc -x tables.cob && ./tables                            *
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TABLES.

       DATA DIVISION.
       WORKING-STORAGE SECTION.

      *  ----------------------------------------------------------
      *  1. A GROUP ITEM IS A MEMORY MAP, NOT A STRUCT
      *  ----------------------------------------------------------
      *  Level numbers express containment, nothing else. The
      *  compiler lays elementary items out byte by byte, in source
      *  order, with NO padding and NO alignment (for USAGE
      *  DISPLAY). Think C struct with #pragma pack(1) where every
      *  member is a char array. This is why COBOL records map
      *  directly onto punch-card columns and flat-file bytes: the
      *  DATA DIVISION *is* the file format. (Binary COMP fields
      *  can get alignment via SYNCHRONIZED -- ignore until the
      *  file-I/O lesson.)
       01 CUSTOMER-REC.
           05 CUST-ID      PIC 9(4)    VALUE 7.
           05 CUST-NAME    PIC X(10)   VALUE "GRACE".
           05 CUST-BAL     PIC 9(3)V99 VALUE 12.5.
      *  CUSTOMER-REC is exactly 4+10+5 = 19 bytes. The V in
      *  9(3)V99 occupies no byte: 12.50 is stored as "01250".

      *  ----------------------------------------------------------
      *  2. GROUP MOVE = MEMCPY (a lesson-2 callback with teeth)
      *  ----------------------------------------------------------
      *  MOVE between ELEMENTARY numeric items aligns decimal
      *  points and converts. MOVE between GROUP items is a raw
      *  left-justified, space-padded byte copy -- the compiler
      *  treats both sides as PIC X(n). Same field names, very
      *  different bytes.
       01 SRC-REC.
           05 SRC-AMT      PIC 9(3)V99 VALUE 1.5.
       01 DST-REC.
           05 DST-AMT      PIC 9(5)V99.

      *  ----------------------------------------------------------
      *  3. OCCURS: THE TABLE
      *  ----------------------------------------------------------
      *  OCCURS goes on the repeated ELEMENT, not on the table --
      *  you name the row, and the enclosing group is "the array".
      *  Subscripts are 1-BASED and written with parentheses:
      *  SCORE(3). They may be literals, data names, or +/-
      *  arithmetic expressions.
      *
      *  No bounds checking by default: a subscript is compiled to
      *  plain offset arithmetic, like C. cobc -debug (or
      *  -fec=bound) turns runtime checks on; IBM's equivalent
      *  compile option is SSRANGE.
      *
      *  Dialect note: VALUE on an OCCURS item (each occurrence
      *  initialized alike) is COBOL-2002+/GnuCOBOL/modern IBM.
      *  COBOL-85 forbade it -- old code initializes tables
      *  procedurally or via REDEFINES (see section 4).
       01 SCORE-TABLE.
           05 SCORE        PIC 9(3) OCCURS 5 TIMES.
       01 I               PIC 99.

      *  ----------------------------------------------------------
      *  4. REDEFINES: TYPE PUNNING, SANCTIONED
      *  ----------------------------------------------------------
      *  REDEFINES overlays a second layout on the SAME bytes -- a
      *  C union, or reinterpret_cast, as a declaration. It must
      *  immediately follow the item it redefines (same level
      *  number), and the redefining item takes no VALUE of its
      *  own.
      *
      *  The classic idiom below is how COBOL spells a constant
      *  array: write the data as one literal blob, then redefine
      *  it as a table. Pre-2002 COBOL had no table literals at
      *  all, so this WAS the only way -- and it is still the
      *  most portable one.
       01 MONTH-NAME-DATA.
           05 FILLER PIC X(18) VALUE "JANFEBMARAPRMAYJUN".
           05 FILLER PIC X(18) VALUE "JULAUGSEPOCTNOVDEC".
       01 MONTH-TABLE REDEFINES MONTH-NAME-DATA.
           05 MONTH-NAME   PIC X(3) OCCURS 12 TIMES.

       PROCEDURE DIVISION.
       MAIN-PARA.
           PERFORM GROUP-LAYOUT-DEMO
           PERFORM GROUP-MOVE-DEMO
           PERFORM OCCURS-DEMO
           PERFORM REDEFINES-DEMO
           STOP RUN.

       GROUP-LAYOUT-DEMO.
           DISPLAY "=== 1. a group item is a memory map ==="
           DISPLAY "CUST-ID    = [" CUST-ID "]"
           DISPLAY "CUST-NAME  = [" CUST-NAME "]"
           DISPLAY "CUST-BAL   = [" CUST-BAL "]"
      *  Displaying the GROUP shows the raw 19 bytes, concatenated.
      *  Spot how 12.50 appears -- no decimal point in storage.
           DISPLAY "whole rec  = [" CUSTOMER-REC "]"
           DISPLAY " "
           .

       GROUP-MOVE-DEMO.
           DISPLAY "=== 2. group MOVE is a byte copy ==="
           MOVE SRC-REC TO DST-REC
      *  "00150" was copied into a 7-byte target, left-justified,
      *  space-padded. DST-AMT's decimal point never moved.
           DISPLAY "group MOVE:      DST-AMT = [" DST-AMT "]"
           MOVE SRC-AMT TO DST-AMT
      *  Elementary MOVE knows both PICTUREs: decimal-aligned.
           DISPLAY "elementary MOVE: DST-AMT = [" DST-AMT "]"
           DISPLAY " "
           .

       OCCURS-DEMO.
           DISPLAY "=== 3. OCCURS + subscripts (1-based!) ==="
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 5
               COMPUTE SCORE(I) = I * I
           END-PERFORM
           DISPLAY "SCORE(2)     = " SCORE(2)
      *  After the loop I = 6, so this is SCORE(5):
           DISPLAY "SCORE(I - 1) = " SCORE(I - 1)
      *  The table group, displayed raw, is just the elements
      *  back to back -- section 1 again:
           DISPLAY "raw table    = [" SCORE-TABLE "]"
           DISPLAY " "
           .

       REDEFINES-DEMO.
           DISPLAY "=== 4. REDEFINES constant table ==="
           DISPLAY "month 5 is " MONTH-NAME(5)
           PERFORM VARYING I FROM 1 BY 1 UNTIL I > 12
               DISPLAY MONTH-NAME(I) " " WITH NO ADVANCING
           END-PERFORM
           DISPLAY " "
           .
