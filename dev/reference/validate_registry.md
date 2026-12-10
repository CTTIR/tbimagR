# Validate an Imaging Registry

Checks: required columns present, no duplicate `pat_id` x `session`,
dates are valid, `days_post_trauma` and `hours_post_trauma` \>= 0,
`artifact_grade` in 0–4, `modality` in allowed values (`"CT"`, `"MRT"`,
`"CT+MRT"`).

## Usage

``` r
validate_registry(registry, strict = TRUE)
```

## Arguments

- registry:

  Data frame or character path to CSV.

- strict:

  Logical. Stop on errors (`TRUE`) or warn (`FALSE`). Default `TRUE`.

## Value

Invisibly returns the validated registry tibble.

## Examples

``` r
reg_file <- system.file("extdata", "example_registry.csv",
                        package = "tbimagR")
reg <- validate_registry(reg_file)
#> ✔ Registry validation passed.
reg
#> # A tibble: 8 × 18
#>   pat_id session study_date study_time modality series_description  
#>   <chr>  <chr>   <date>     <time>     <chr>    <chr>               
#> 1 TBI001 ses-01  2024-01-15 16:05      CT       CT head non-contrast
#> 2 TBI001 ses-02  2024-01-16 09:30      CT       CT head non-contrast
#> 3 TBI001 ses-03  2024-04-20 10:00      MRT      T1w MPRAGE          
#> 4 TBI002 ses-01  2024-02-24 22:40      CT       CT head non-contrast
#> 5 TBI002 ses-02  2024-02-25 08:15      CT       CT head non-contrast
#> 6 TBI002 ses-03  2024-03-20 11:00      MRT      SWI                 
#> 7 TBI003 ses-01  2024-03-01 03:10      CT       CT head non-contrast
#> 8 TBI003 ses-02  2024-06-03 09:00      MRT      T1w MPRAGE          
#> # ℹ 12 more variables: slice_thickness <dbl>, kernel <chr>, gantry_tilt <dbl>,
#> #   field_strength <dbl>, trauma_date <date>, days_post_trauma <dbl>,
#> #   hours_post_trauma <dbl>, phase <chr>, scan_number <dbl>,
#> #   artifact_grade <dbl>, artifact_type <chr>, notes <lgl>
```
