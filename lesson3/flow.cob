      ******************************************************************
      * LESSON 3: Control flow.
      *
      * The PROCEDURE DIVISION is organized into PARAGRAPHS: a name
      * starting in Area A, then statements. A paragraph is both a
      * label and a callable unit:
      *
      *   PERFORM <paragraph>  = run it, then come back (a gosub -
      *                          no arguments, no locals, no stack
      *                          frames; all data is global!)
      *
      * PERFORM is also the loop construct:
      *   PERFORM <para> <n> TIMES
      *   PERFORM <para> UNTIL <cond>
      *   PERFORM <para> VARYING <var> FROM a BY s UNTIL <cond>
      * ...and each form also works "inline" with the body between
      * PERFORM and END-PERFORM, no paragraph needed.
      ******************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLOW.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 SCORE        PIC 9(3).
      *> Level 88 = a "condition name": a named predicate attached to
      *> the field above it. It occupies NO storage - it is a boolean
      *> VIEW of SCORE. THRU gives ranges; multiple values allowed.
          88 PERFECT-SCORE   VALUE 100.
          88 PASSING         VALUE 50 THRU 100.
          88 FAILING         VALUE 0 THRU 49.
       01 I            PIC 9(2).

       PROCEDURE DIVISION.
           PERFORM MAIN-PARA.
           COMPUTE SCORE = 30
           IF PASSING
                 DISPLAY "pass"
                 DISPLAY "congratulations"
           ELSE
                 DISPLAY "failed"
                 DISPLAY "try again"
           END-IF.
      *> CRUCIAL: without STOP RUN here, execution would simply FALL
      *> THROUGH into SHOW-RULES below - paragraphs are labels, and
      *> sequential flow does not stop at a paragraph boundary.
           STOP RUN.

       MAIN-PARA.
           PERFORM SHOW-RULES.

      *> A for-loop driving a paragraph: SCORE = 0, 25, 50, 75, 100
           PERFORM CLASSIFY-ONE
               VARYING SCORE FROM 0 BY 25 UNTIL SCORE > 100.

      *> The same machinery, inline:
           PERFORM VARYING I FROM 3 BY -1 UNTIL I = 0
               DISPLAY "countdown " I
           END-PERFORM.

       SHOW-RULES.
           DISPLAY "scores: 0-49 fail, 50-100 pass".
           DISPLAY "May the best person win!".

       CLASSIFY-ONE.
      *> EVALUATE TRUE = switch with guards: the first WHEN whose
      *> condition holds wins. Order matters: 100 satisfies both
      *> PERFECT-SCORE and PASSING.
           EVALUATE TRUE
               WHEN PERFECT-SCORE
                   DISPLAY SCORE " - perfect!"
               WHEN PASSING
                   DISPLAY SCORE " - pass"
               WHEN FAILING
                   DISPLAY SCORE " - fail"
               WHEN OTHER
                   DISPLAY SCORE " - invalid score!"
           END-EVALUATE.
