# Landmarks Table

`landmarks_template()` returns an empty landmark table with the columns
`tbimagR` expects. `midline_shift_from_landmarks()` computes the midline
shift for every patient and session in such a table.

## Usage

``` r
landmarks_template()

midline_shift_from_landmarks(landmarks, images = NULL)
```

## Arguments

- landmarks:

  Data frame with columns `pat_id`, `session`, `landmark`, `x`, `y`, `z`
  and `space`.

- images:

  Named list of images for voxel coordinates, or `NULL`.

## Value

`landmarks_template()`: an empty tibble.
`midline_shift_from_landmarks()`: tibble with `pat_id`, `session` and
`midline_shift_mm` (signed, see
[`compute_midline_shift()`](https://cttir.github.io/tbimagR/dev/reference/compute_midline_shift.md)).

## Details

Landmark names for the midline shift: `"midline_anterior"`,
`"midline_posterior"` and `"septum_pellucidum"`. Coordinates are in
`space` `"world"` (mm) or `"voxel"`; voxel coordinates need the images,
given as a named list of `tbi_image`s or paths, named
`"<pat_id>/<session>"`.

## Examples

``` r
lm <- tibble::tribble(
  ~pat_id, ~session, ~landmark, ~x, ~y, ~z, ~space,
  "TBI001", "ses-01", "midline_anterior", 0, 90, 10, "world",
  "TBI001", "ses-01", "midline_posterior", 0, -100, 10, "world",
  "TBI001", "ses-01", "septum_pellucidum", -7, 5, 12, "world"
)
midline_shift_from_landmarks(lm)
#> # A tibble: 1 × 3
#>   pat_id session midline_shift_mm
#>   <chr>  <chr>              <dbl>
#> 1 TBI001 ses-01                -7
```
