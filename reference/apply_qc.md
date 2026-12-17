# Apply Explicit Segmentation QC Decisions to a Registry

Matches one decision per patient/session for a selected segmentation and
optional rater. Missing decisions are pending and excluded. Multiple
decisions are ambiguous: resolve them or select a rater rather than
taking the first row. File or directory existence is never interpreted
as acceptance.

## Usage

``` r
apply_qc(
  registry,
  qc_log,
  seg_type,
  accepted = c("good", "acceptable"),
  rater = NULL
)
```

## Arguments

- registry:

  Data frame with `pat_id` and `session`.

- qc_log:

  QC table with `pat_id`, `session`, `seg_type` and `quality`.

- seg_type:

  One segmentation type to select.

- accepted:

  Quality values to retain, default `c("good", "acceptable")`.

- rater:

  Optional single rater to select.

## Value

List with `included`, `excluded`, `decisions` and `summary`. Decisions
retain every registry row and add `qc_quality`, `qc_included` and
`qc_reason`; summary gives attempted, included and excluded counts.

## Examples

``` r
reg <- data.frame(pat_id = c("A", "B"), session = "s1")
qc <- data.frame(pat_id = "A", session = "s1", seg_type = "lesion",
                 quality = "good")
apply_qc(reg, qc, "lesion")$summary
#> # A tibble: 1 × 4
#>   attempted included excluded pending
#>       <int>    <int>    <int>   <int>
#> 1         2        1        1       1
```
