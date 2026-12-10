## Submission

This is a new submission of `tbimagR` (version 0.1.0). Draft: not yet
submitted.

## Test environments

* Local: Linux (x86_64-pc-linux-gnu 4.6.1), 10 December 2026: `R CMD check --as-cran`
  (without the PDF manual).
* GitHub Actions (r-lib/actions v2, `--as-cran`): macos-latest (release),
  windows-latest (release), ubuntu-latest (devel, release, oldrel-1).

## R CMD check results

0 errors | 0 warnings | 0 notes (locally; CRAN will add the "New
submission" NOTE).

## Notes for CRAN

* The segmentation wrappers call external software that is declared in
  SystemRequirements and is optional: 'BLAST-CT', 'TotalSegmentator',
  FreeSurfer ('SynthStrip', 'SynthSeg'), 'dcm2niix' and Python 3 with
  'pydicom'. None of these is called during examples, tests or vignettes
  on CRAN: tests replace the external calls with mocks, tests that need
  'pydicom' or 'dcm2niix' are skipped when they are missing, and the
  vignette code that needs them is not evaluated.
* All other functions have runnable examples on three small synthetic head
  CT phantoms (`inst/extdata/phantom/`, 0.42 MB in total, built by
  `data-raw/make_ct_phantom.R` from a CC0 atlas, see `inst/COPYRIGHTS`)
  or inline data, and write only to `tempdir()`.
* `download_dataset()` downloads only when called by the user; its
  download example is in `\dontrun{}`, and tests mock the download.
