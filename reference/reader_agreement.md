# Agreement Between Readers

Agreement of two or more readers on one item of the reader table:

## Usage

``` r
reader_agreement(
  df,
  item,
  method = c("auto", "kappa", "kappa_weighted", "icc"),
  levels = NULL
)
```

## Arguments

- df:

  Reader table with `pat_id`, `session`, `reader_id` and `item`.

- item:

  Character. Column to compare.

- method:

  Character. `"auto"` (default), `"kappa"`, `"kappa_weighted"` or
  `"icc"`.

- levels:

  Character. For `"kappa_weighted"`: the ordered categories. Default:
  the factor levels of the item; for numeric scores the values in
  numeric order (so that -1 \< 2 \< 10); else the sorted unique values.

## Value

Tibble with `item`, `method`, `estimate`, `n_subjects` and `n_readers`,
`n_total`, `n_excluded`, `n_unpaired` and `n_missing`. `n_missing`
counts paired subjects excluded because an item is missing.

## Details

- `"kappa_weighted"`: Cohen's kappa with quadratic weights for two
  readers and an ordinal item (e.g. `cisterns`).

- `"kappa"`: unweighted Cohen's kappa for two readers and a nominal
  item, including the Marshall classification.

- `"icc"`: ICC(2,1), two-way random effects, absolute agreement, single
  rater (Shrout and Fleiss 1979), for a numeric item (e.g.
  `midline_shift_mm`, `mass_ml`) and two or more readers.

Only patient/session pairs with a nonmissing item from every reader are
used. Duplicate readings and missing identifiers are errors. The result
reports the full denominator, incomplete reading sets and missing items.
`method = "auto"` selects weighted kappa for numeric/ordered items or
when an explicit category order is supplied, otherwise nominal kappa.

## References

Shrout PE, Fleiss JL (1979). Intraclass correlations: uses in assessing
rater reliability. *Psychological Bulletin* 86(2):420–428.
[doi:10.1037/0033-2909.86.2.420](https://doi.org/10.1037/0033-2909.86.2.420)

## Examples

``` r
reads <- data.frame(
  pat_id = rep(c("A", "B", "C", "D"), times = 2), session = "s1",
  reader_id = rep(c("R1", "R2"), each = 4),
  cisterns = c("present", "compressed", "absent", "present",
               "present", "compressed", "compressed", "present"),
  midline_shift_mm = c(0, 6, 11, 2, 0, 5, 12, 3)
)
reader_agreement(reads, "cisterns", "kappa_weighted",
                 levels = c("present", "compressed", "absent"))
#> # A tibble: 1 × 9
#>   item     method    estimate n_subjects n_readers n_total n_excluded n_unpaired
#>   <chr>    <chr>        <dbl>      <int>     <int>   <int>      <int>      <int>
#> 1 cisterns kappa_we…     0.75          4         2       4          0          0
#> # ℹ 1 more variable: n_missing <int>
reader_agreement(reads, "midline_shift_mm", "icc")
#> # A tibble: 1 × 9
#>   item        method estimate n_subjects n_readers n_total n_excluded n_unpaired
#>   <chr>       <chr>     <dbl>      <int>     <int>   <int>      <int>      <int>
#> 1 midline_sh… icc       0.985          4         2       4          0          0
#> # ℹ 1 more variable: n_missing <int>
```
