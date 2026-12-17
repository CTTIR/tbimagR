## Submission

This is a new submission of `tbimagR` (version 0.4.0). Draft: not yet
submitted.

## Test environments

* Local: Ubuntu 26.04.1 LTS (x86_64), R 4.6.2, 17 December 2026:
  full R CMD build and R CMD check --as-cran, including examples, tests,
  rebuilt vignettes and PDF/HTML manuals. The tests pass 1,318 assertions
  with 11 expected skips and no failures or warnings.
* The BIDS path regression passes after reproducing the earlier failure.
  Subprocess tests cover real Rscript argument quoting, stdout/stderr,
  exit status and tool-selection behavior. Full local coverage with covr 4.1.0 is
  89.4009%, above the unchanged 89% requirement. Regressions also verify
  rater-specific QC decisions, invalid identifiers, label-transform
  arguments and restoration of existing output after a failed transform.
* The complete 0.4.0 pkgdown site and its branding step build successfully;
  all three new articles exist at the canonical stable paths in that build.
* The repository's native CI matrix covers Windows and macOS R release,
  plus Ubuntu R release, devel and older releases. Its revision-specific
  results are tracked in the repository checks.

## R CMD check results

0 errors | 0 warnings | 1 note

The incoming note reports the new submission and three stable article URLs
that currently return 404: study-workflow.html, three-dimensional.html and
validation-agreement.html. The published copies are under /dev/articles/.
Version 0.4.0 uses the stable root with the existing automatic pkgdown
configuration. Submission must wait for that site deployment and a repeated
incoming URL check; the local site build alone does not clear this issue.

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
