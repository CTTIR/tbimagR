# Get Pipeline Status

Scans `data/nifti/<pat_id>/<session>/` of the project and reports which
outputs exist for each patient and session:

- `converted`: any `.nii` or `.nii.gz` file;

- `brain`: a skull-stripped image, `*_brain.nii(.gz)`;

- `lesion_seg`: a lesion mask from BLAST-CT (`*_blastct.nii.gz`),
  TotalSegmentator (a `*_totalseg_*` folder) or a manual mask
  (`*_lesion.nii(.gz)` or `*_dseg.nii(.gz)`);

- `qc_done`: a `qc/` folder in the session folder;

- `volumes`: a `.csv` file.

## Usage

``` r
tbi_pipeline_status(project_dir)
```

## Arguments

- project_dir:

  Character. Path to the project root.

## Value

Tibble with one row per session: `pat_id`, `session`, `converted`,
`brain`, `lesion_seg`, `qc_done` and `volumes` (zero rows if no session
folder exists).

## Examples

``` r
proj <- file.path(tempdir(), "status-study")
tbi_create_project(proj, open = FALSE)
#> 
#> ── Creating TBI project: TBI Imaging Analysis ──────────────────────────────────
#> ✔ Directory structure created.
#> ✔ Templates created.
#> ✔ Project created at /tmp/Rtmpv405r5/status-study
#> ℹ Next steps:
#>   1. Place DICOM files in data/raw/dicom/
#>   2. Fill in data/metadata/imaging_registry.csv
#>   3. Fill in data/metadata/clinical_data.csv
#>   and the reader scores in data/metadata/reader_scores.csv
#>   4. Plan the processing steps with `tbi_run_pipeline()`
tbi_pipeline_status(proj)
#> # A tibble: 0 × 7
#> # ℹ 7 variables: pat_id <chr>, session <chr>, converted <lgl>, brain <lgl>,
#> #   lesion_seg <lgl>, qc_done <lgl>, volumes <lgl>
unlink(proj, recursive = TRUE)
```
