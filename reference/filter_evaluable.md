# Filter to Evaluable Imaging Sessions

Filters a dataset to sessions that meet artefact grade and modality
criteria for analysis.

## Usage

``` r
filter_evaluable(
  df,
  max_artifact = 2,
  modalities = c("MRT", "CT+MRT"),
  verbose = TRUE
)
```

## Arguments

- df:

  Data frame with `artifact_grade` and `modality` columns.

- max_artifact:

  Integer. Maximum artefact grade to include. Default `2`.

- modalities:

  Character vector. Modalities to include. Default `c("MRT", "CT+MRT")`.

- verbose:

  Logical. Print exclusion summary. Default `TRUE`.

## Value

Filtered data frame.

## Examples

``` r
reg <- validate_registry(
  system.file("extdata", "example_registry.csv", package = "tbimagR")
)
#> ✔ Registry validation passed.
evaluable <- filter_evaluable(reg, max_artifact = 1)
#> Filtered: 8 -> 3 (5 excluded)
evaluable
#> # A tibble: 3 × 18
#>   pat_id session study_date study_time modality series_description
#>   <chr>  <chr>   <date>     <time>     <chr>    <chr>             
#> 1 TBI001 ses-03  2024-04-20 10:00      MRT      T1w MPRAGE        
#> 2 TBI002 ses-03  2024-03-20 11:00      MRT      SWI               
#> 3 TBI003 ses-02  2024-06-03 09:00      MRT      T1w MPRAGE        
#> # ℹ 12 more variables: slice_thickness <dbl>, kernel <chr>, gantry_tilt <dbl>,
#> #   field_strength <dbl>, trauma_date <date>, days_post_trauma <dbl>,
#> #   hours_post_trauma <dbl>, phase <chr>, scan_number <dbl>,
#> #   artifact_grade <dbl>, artifact_type <chr>, notes <lgl>
```
