# help.f → help.f90 conversion notes

**Not compiled.** No Fortran compiler was available where this was produced. Please build it and compare
output against the original program before relying on it (see "Compiling" below).

## What was changed

| Legacy feature | Now |
|---|---|
| Fixed form, `C` comments, column-6 continuation | Free form, `!` comments, `&` continuation |
| Hollerith (`5HMAX =`) in FORMAT/DATA/CALL (70 of them) | Quoted strings |
| FORMAT items run together (`'TEXT'E12.6`) | Commas inserted |
| Arithmetic IF (55), computed GOTO (1), `PAUSE` (1) | Logical IFs / `SELECT CASE`; PAUSE removed |
| Labeled and shared-terminator DO (211) | `DO … END DO`; jumps to loop end become `CYCLE` |
| 222 `GO TO`s | 62 left (see below); the rest became block IF / IF-ELSE / `EXIT` / `DO … END DO` |
| 111 `COMMON` statements | 9 modules (`M_WAVEPR`, `M_ECSBLK`, …) |
| Implicit typing | `IMPLICIT NONE` with explicit declarations in every routine |
| `CHARACTER*8`, `X(1)` dummy arrays | `CHARACTER(LEN=8)`, `X(*)` |
| Local variables silently static | Bare `SAVE` in each subprogram (keeps F77 static-storage behaviour) |
| FORMAT statements scattered through code | Moved to the end of each routine |

### Specific judgement calls
* **`ECSBLK` storage overlays.** The original relied on COMMON/EQUIVALENCE overlaying `AO`, `UUS` and `A`.
  `USS≡UUS` (in `CHEC`, `PROPMD`) was replaced by plain `UUS`. The two other overlays are explicit module
  EQUIVALENCEs: `AFLAT` (real view of complex `A`, used by `DENSPD`) and `A1` (overlay of `AO`, used by `ROTATE`).
* **`PLOTI`** stored 2-character strings in INTEGER arrays; these are now `CHARACTER(LEN=2)`. `ICHAR` was
  renamed `ICHR` so it no longer shadows the intrinsic. `PLOT2` titles are `CHARACTER(LEN=*)`.
* **`SINH`** statement function in `PROPMD` became an internal function (same formula, not the intrinsic).
* **`WAT`, `FELINE`, `PNM`** had `DATA` on COMMON variables (non-standard); those are now local `SAVE` variables.
  `RH` (shared by `WAT`/`FELINE`) is initialised in `M_DRIP`.
* **Main program** reads the namelist with `IOSTAT=` instead of `END=`.
* **`ALAG3D`'s `PAUSE`** (error path) was dropped; the routine now prints its message and returns 0.0.
* Default single precision is kept everywhere on purpose, so numerics are unchanged.

## Verification performed
* A differential tester ran the original and restructured control flow of **every routine except the main
  program** under 300 random branch/loop-count sequences each and required identical statement traces.
  It caught one real bug in my restructuring (fixed), and it detects deliberately injected faults.
  The main program was converted by hand and checked by reading.
* Independent scripts checked: balanced parentheses/quotes, all labels defined once and referenced labels
  exist, DO/IF/SELECT nesting, line length ≤ 132, no undeclared identifiers, and numpy's `crackfortran`
  parses the whole file.
* This verifies control flow and declarations. It does **not** verify that the file compiles or that
  numerical output matches.

## Still legacy (valid F90, but not pretty)
62 `GO TO`s remain: `FOURT` 28 (Singleton FFT, ideal candidate for replacement by a library FFT),
`PROPMD` 18 (a state machine that loops back to earlier labels), and 1–2 each in `PROFILE`, `mySHIFT`,
`INTERP`, `TURB`, `ALAG3D`, `CWTHM`, `ECONT`, `FCN3`, `PULSTHM`, `SPLINE`, `SPLIN`, `SIMPSN`.
Also not done: `INTENT` attributes and moving procedures into modules (explicit interfaces). The code
passes arrays with mismatched type/rank (e.g. complex `A` into `FOURT`'s real `DATA`), so interfaces would
need real work.

## Compiling
```
gfortran -std=gnu -fallow-argument-mismatch -o device help.f90
```
`-fallow-argument-mismatch` is needed on gfortran ≥ 10 because of the type-mismatched calls above.
First debug build: add `-Wall -fcheck=all -g`. Fatal "Rank/Type mismatch" errors point at calls to fix.

## Things to watch at run time
* **Printer carriage control.** FORMATs beginning `'1'` or `'+'` (page eject / overprint) now print those
  characters literally (6 FORMATs). Change to `1X` or delete if you don't want them.
* **Namelist input.** If your input decks use `$INPUT … $END`, most compilers accept that; the standard
  form is `&INPUT … /`.
* A variable named `IF` exists in `FOURT` (legal, but worth renaming when that routine is touched).
