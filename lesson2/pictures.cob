      ******************************************************************
      * LESSON 2: The PICTURE system.
      *
      * PIC describes the memory layout AND display format of a field,
      * character by character:
      *   X = any character        9 = a decimal digit (stored as text!)
      *   V = implied decimal point (takes NO storage)
      *   S = field is signed
      *
      * Yes: PIC 9(5) stores the number as 5 ASCII digit characters.
      * COBOL arithmetic on decimal digits is EXACT - no float rounding.
      * This is why banks still run on it.
      *
      * Then there are EDITED pictures - output formatting templates:
      *   Z = digit, but leading zeros become spaces
      *   , . $ + -  = inserted literally / smartly
      * You cannot do arithmetic on an edited field; you MOVE a number
      * into it, and the MOVE performs the formatting.
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. PICTURES.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *> PIC 9(4)V99 = 6 digits of storage, decimal point implied.
      *> The VALUE clause sets a compile-time initial value.
       01 PRICE        PIC 9(4)V99  VALUE 1234.50.
       01 QUANTITY     PIC 9(3)     VALUE 7.
       01 TOTAL        PIC 9(7)V99.
      *> Edited fields - templates for human-readable output:
       01 PRICE-OUT    PIC $Z,ZZ9.99.
       01 TOTAL-OUT    PIC $ZZ,ZZZ,ZZ9.99.

       PROCEDURE DIVISION.
      *> V is not stored - PRICE occupies 6 bytes: "123450". It only
      *> tells arithmetic where the point belongs. (GnuCOBOL's DISPLAY
      *> kindly re-inserts the point; IBM mainframes print 123450.)
           DISPLAY "PRICE raw:      " PRICE.

      *> MOVE into an edited field applies the template:
           MOVE PRICE TO PRICE-OUT.
           DISPLAY "PRICE edited:   " PRICE-OUT.

           MULTIPLY PRICE BY QUANTITY GIVING TOTAL.
           MOVE TOTAL TO TOTAL-OUT.
           DISPLAY "TOTAL edited:   " TOTAL-OUT.
           STOP RUN.
