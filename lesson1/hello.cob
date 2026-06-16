      ******************************************************************
      * LESSON 1: Anatomy of a COBOL program.
      *
      * COBOL (1959!) predates almost everything you know. Two quirks
      * to absorb before anything else:
      *
      * 1. FIXED FORMAT: lines have column rules (a punch-card legacy).
      *      cols 1-6  : sequence numbers (ignored, leave blank)
      *      col  7    : indicator. '*' = comment line, '-' = continuation
      *      cols 8-11 : "Area A" - division/section/paragraph names start here
      *      cols 12-72: "Area B" - statements go here
      *      cols 73+  : ignored entirely!
      *    So: code starts at column 8 or 12. That's why everything
      *    below looks indented by 7 spaces.
      *
      * 2. A program is made of exactly four DIVISIONS, in this order:
      *      IDENTIFICATION - metadata (name of the program)
      *      ENVIRONMENT    - links to the outside world (files, etc.)
      *      DATA           - ALL variable declarations live here
      *      PROCEDURE      - the executable code
      *    Empty divisions can be omitted (this program has no
      *    ENVIRONMENT or DATA division).
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. HELLO.

       PROCEDURE DIVISION.
           DISPLAY "Hello, COBOL!".
           STOP RUN.
