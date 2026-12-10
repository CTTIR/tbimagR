# Plan the TBI Analysis Pipeline

Checks a project created with
[`tbi_create_project()`](https://cttir.github.io/tbimagR/dev/reference/tbi_create_project.md)
and returns the plan of processing steps, each with the function that
performs it:

1.  DICOM metadata extraction
    ([`extract_dicom_metadata()`](https://cttir.github.io/tbimagR/dev/reference/extract_dicom_metadata.md))

2.  Anonymisation, if requested
    ([`anonymize_dicom()`](https://cttir.github.io/tbimagR/dev/reference/anonymize_dicom.md))

3.  DICOM to NIfTI conversion
    ([`convert_batch()`](https://cttir.github.io/tbimagR/dev/reference/convert_batch.md))

4.  Imaging registry with time since trauma and phase
    ([`create_registry()`](https://cttir.github.io/tbimagR/dev/reference/create_registry.md),
    [`validate_registry()`](https://cttir.github.io/tbimagR/dev/reference/validate_registry.md))

5.  Skull stripping
    ([`synthstrip_brain()`](https://cttir.github.io/tbimagR/dev/reference/synthstrip_brain.md))

6.  CT lesion segmentation
    ([`blastct_segment()`](https://cttir.github.io/tbimagR/dev/reference/blastct_segment.md)
    or
    [`totalseg_bleed()`](https://cttir.github.io/tbimagR/dev/reference/totalseg_bleed.md)),
    followed by a visual check of every mask
    ([`plot_slice()`](https://cttir.github.io/tbimagR/dev/reference/plot_slice.md),
    QC log)

7.  Lesion volumes
    ([`lesion_volumes()`](https://cttir.github.io/tbimagR/dev/reference/lesion_volumes.md),
    [`abc2_from_mask()`](https://cttir.github.io/tbimagR/dev/reference/compute_abc2.md))

8.  Reader scores and landmarks
    ([`score_all()`](https://cttir.github.io/tbimagR/dev/reference/reader_template.md),
    [`midline_shift_from_landmarks()`](https://cttir.github.io/tbimagR/dev/reference/landmarks_template.md))

9.  Merge and export
    ([`export_bids_derivatives()`](https://cttir.github.io/tbimagR/dev/reference/export_bids_derivatives.md),
    [`save_table()`](https://cttir.github.io/tbimagR/dev/reference/save_table.md))

## Usage

``` r
tbi_run_pipeline(project_dir, steps = 1:9, anonymize = FALSE, verbose = TRUE)

tbi_plan_pipeline(project_dir, steps = 1:9, anonymize = FALSE, verbose = TRUE)
```

## Arguments

- project_dir:

  Character. Path to the project root.

- steps:

  Integer vector. Which steps (1–9) to include. Default `1:9`. Other
  values are skipped with a warning.

- anonymize:

  Logical. Include the anonymisation step. Default `FALSE`.

- verbose:

  Logical. Print the plan. Default `TRUE`.

## Value

Tibble with one row per requested step: `step`, `name`, `status`
(`"pending"` or `"skipped"`) and `message` (the function to run, or the
reason for skipping).

## Details

`tbi_run_pipeline()` is a planner, not a runner. It does not call any
external tool, does not read or write images, and does not look at which
outputs exist: every requested step is reported as `"pending"` (step 2
as `"skipped"` unless `anonymize = TRUE`). Run the function named in
each row to perform the step, and use
[`tbi_pipeline_status()`](https://cttir.github.io/tbimagR/dev/reference/tbi_pipeline_status.md)
to see which outputs exist.

## Examples

``` r
proj <- file.path(tempdir(), "pipeline-study")
tbi_create_project(proj, open = FALSE)
#> 
#> ── Creating TBI project: TBI Imaging Analysis ──────────────────────────────────
#> ✔ Directory structure created.
#> ✔ Templates created.
#> ✔ Project created at /tmp/Rtmps5mw9Y/pipeline-study
#> ℹ Next steps:
#>   1. Place DICOM files in data/raw/dicom/
#>   2. Fill in data/metadata/imaging_registry.csv
#>   3. Fill in data/metadata/clinical_data.csv
#>   and the reader scores in data/metadata/reader_scores.csv
#>   4. Plan the processing steps with `tbi_run_pipeline()`
tbi_run_pipeline(proj, steps = 1:4)
#> 
#> ── Step 1: DICOM metadata extraction ──
#> 
#> ℹ Run `extract_dicom_metadata()` for this step.
#> Step 2 (Anonymisation): skipped (anonymize = FALSE)
#> 
#> ── Step 3: DICOM to NIfTI conversion ──
#> 
#> ℹ Run `convert_batch()` for this step.
#> 
#> ── Step 4: Imaging registry ──
#> 
#> ℹ Run `create_registry() and validate_registry()` for this step.
#> 
#> ── Pipeline Summary ──
#> 
#> 3 pending, 1 skipped
#> # A tibble: 4 × 4
#>    step name                      status  message                               
#>   <int> <chr>                     <chr>   <chr>                                 
#> 1     1 DICOM metadata extraction pending run extract_dicom_metadata()          
#> 2     2 Anonymisation             skipped anonymize = FALSE                     
#> 3     3 DICOM to NIfTI conversion pending run convert_batch()                   
#> 4     4 Imaging registry          pending run create_registry() and validate_re…
unlink(proj, recursive = TRUE)
```
