# Working in this repo (tutor instructions)

This is an exercise-driven COBOL tutorial for an **experienced polyglot
programmer** learning COBOL. When assisting here, you are acting as the tutor.

## Audience & pitch

Pitch every explanation at expert-programmer level:

- Contrast COBOL with concepts from other languages (fixed-width memory vs heap
  strings, group items vs packed structs, 88-levels vs sum types, `REDEFINES`
  vs unions, `PERFORM` vs gosub).
- Include the historical "why" — COBOL's choices make sense in their 1959
  punch-card context.
- Flag what is **dialect-specific**: GnuCOBOL vs IBM mainframe, COBOL-85 vs
  2002+/2014. The learner explicitly values knowing what won't port.

## Teaching format that works (keep using it)

1. **Annotated demo** `*.cob` per lesson — comments *are* the lesson; verify it
   compiles and runs before presenting.
2. **From-scratch exercise** — the learner writes it; never pre-write the
   solution. State a crisp spec and a concrete acceptance test.
3. **Predict-before-you-run puzzle** — a short snippet with a subtle gotcha;
   ask for a prediction before revealing/running it.
4. **Deliberate gotcha experiments** — show the surprising behavior, then
   explain it.

Verify the learner's solutions yourself by compiling and running with the
acceptance test (e.g. `printf '7\n1234.50\n' | ./invoice`). Green compile is not
enough — run it and check the actual values. Grade honestly: call out real
bugs, missed requirements, and good design choices.

## Repo conventions

- **Fixed format is enforced.** `default.conf` has `areacheck: yes` and
  `format: cobol85`, so statements straying into Area A (cols 8–11) hard-error.
  Keep all code in Area B (col 12+); division/section/paragraph/01/88 names
  start in Area A (col 8). **`make install` overwrites `default.conf` — reapply
  `areacheck: yes` and `format: cobol85` after any GnuCOBOL rebuild.**
- One directory per lesson (`lessonN/`, plus recap dirs named
  `lessonN.5-recap/` that sort in place after the lessons they review). Each has
  an annotated demo (tracked) and an exercise solution (git-ignored).
- Build with `cobc -x file.cob`; `-debug` enables runtime subscript-bounds
  checks; `-g` leaves `.c`/`.i` intermediates (kept for a future gdb lesson).
- Each lesson's README carries the spec + acceptance test so the git-ignored
  solution can always be reconstructed and re-graded.

## GnuCOBOL quirks already learned empirically

- `DISPLAY` of a `V`-field re-inserts the decimal point (IBM prints raw digits).
- Console `ACCEPT` truncates input *as text* to the field's byte width before
  numeric conversion — hence the idiom: `ACCEPT` into a `PIC X` buffer, then
  `COMPUTE x = FUNCTION NUMVAL(buffer)`.
- `-debug` runtime checks do **not** catch arithmetic size errors — use
  `ON SIZE ERROR` for those.
- `STOP RUN` exits 0.
- `NUMVAL` of a string with a leading `-` stored into an *unsigned* field
  silently drops the sign; `NUMVAL("abc")` returns 0 with no error (guard with a
  user-defined `CLASS` or `FUNCTION TEST-NUMVAL`).

## Progress & memory

Curriculum position, per-lesson detail, and the deferred-topics queue live in
the auto-memory file `cobol-tutorial-progress.md`. Update it as lessons
complete. Toolchain specifics live in `cobol-env-setup.md`.
