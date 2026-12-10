# Print Data Integrity Summary

Reports dimensions, missing values per column, and duplicate count for a
data frame. Returns the data frame invisibly for piping.

## Usage

``` r
integrity_summary(df, id_cols = NULL)
```

## Arguments

- df:

  Data frame to summarise.

- id_cols:

  Character vector. Columns to check for duplicates. Default `NULL`
  (skip duplicate check).

## Value

Invisibly returns `df`.

## Examples

``` r
reg <- validate_registry(
  system.file("extdata", "example_registry.csv", package = "tbimagR")
)
#> ✔ Registry validation passed.
integrity_summary(reg, id_cols = c("pat_id", "session"))
#> 
#> ── Data Integrity Summary ──
#> 
#> Dimensions: 8 rows x 18 columns
#> 
#> ── Missing Values 
#> kernel: 3 (37.5%)
#> gantry_tilt: 3 (37.5%)
#> field_strength: 5 (62.5%)
#> artifact_type: 5 (62.5%)
#> notes: 8 (100%)
#> ✔ No duplicates on pat_id x session.
```
