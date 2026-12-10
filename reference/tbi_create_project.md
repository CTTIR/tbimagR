# Create a New TBI CT/MRI Analysis Project

Sets up a complete workflowr project with full directory structure,
pre-configured YAML files, template Rmd files, CSV templates, and a
`.gitignore` tuned for neuroimaging projects.

## Usage

``` r
tbi_create_project(
  path,
  title = "TBI Imaging Analysis",
  author = "Author Name",
  seed = 20260411L,
  open = TRUE
)
```

## Arguments

- path:

  Character. Directory for the new project.

- title:

  Character. Project title.

- author:

  Character. Author name.

- seed:

  Integer. Reproducibility seed. Default `20260411`.

- open:

  Logical. Open project in RStudio. Default `TRUE`.

## Value

Character. Path to created project (invisible).

## Examples

``` r
proj <- file.path(tempdir(), "my-tbi-study")
tbi_create_project(proj,
  title = "Moderate-to-Severe TBI: CT and Follow-up MRI",
  author = "Jane Doe", open = FALSE)
#> 
#> ── Creating TBI project: Moderate-to-Severe TBI: CT and Follow-up MRI ──────────
#> ✔ Directory structure created.
#> ✔ Templates created.
#> ✔ Project created at /tmp/RtmpC6KAof/my-tbi-study
#> ℹ Next steps:
#>   1. Place DICOM files in data/raw/dicom/
#>   2. Fill in data/metadata/imaging_registry.csv
#>   3. Fill in data/metadata/clinical_data.csv
#>   and the reader scores in data/metadata/reader_scores.csv
#>   4. Plan the processing steps with `tbi_run_pipeline()`
list.files(proj)
#> [1] "analysis"   "code"       "data"       "manuscript" "results"   
#> [6] "scripts"   
unlink(proj, recursive = TRUE)
```
