# Map of New, Stable and Resolved Lesion Voxels

Compares two lesion masks in the same grid, typically the baseline mask
and the registered follow-up mask from
[`register_longitudinal()`](https://cttir.github.io/tbimagR/dev/reference/register_longitudinal.md).
Each voxel is classed as stable (lesion in both), new (only at
follow-up) or resolved (only at baseline). This shows where a contusion
grew, and complements the volume-based
[`contusion_progression()`](https://cttir.github.io/tbimagR/dev/reference/contusion_progression.md).

## Usage

``` r
lesion_change_map(baseline, followup, label = NULL, pixdim = NULL)
```

## Arguments

- baseline, followup:

  Lesion masks in the same grid: `tbi_image`, NIfTI paths or arrays
  (then `pixdim` is needed).

- label:

  Integer or `NULL`. Compare only this label (e.g. 3 for
  intraparenchymal haemorrhage in
  [`tbi_labels()`](https://cttir.github.io/tbimagR/dev/reference/tbi_labels.md));
  `NULL` (default) compares any lesion against none.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A list with `map` (a `tbi_image`: 0 none, 1 resolved, 2 stable, 3 new),
`labels` (tibble of these codes, usable as `labels` in
[`plot_slice()`](https://cttir.github.io/tbimagR/dev/reference/plot_slice.md))
and `summary` (tibble with `baseline_ml`, `followup_ml`, `stable_ml`,
`new_ml`, `resolved_ml`, `change_ml` and `dice`, the overlap of the two
masks).

## Examples

``` r
a <- array(0L, c(20, 20, 10)); a[5:10, 5:10, 3:6] <- 3L
b <- array(0L, c(20, 20, 10)); b[6:13, 5:11, 3:7] <- 3L
res <- lesion_change_map(a, b, label = 3, pixdim = c(1, 1, 2))
res$summary
#> # A tibble: 1 × 8
#>   label baseline_ml followup_ml stable_ml new_ml resolved_ml change_ml  dice
#>   <int>       <dbl>       <dbl>     <dbl>  <dbl>       <dbl>     <dbl> <dbl>
#> 1     3       0.288        0.56      0.24   0.32       0.048     0.272 0.566
```
