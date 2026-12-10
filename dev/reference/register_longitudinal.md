# Align All Scans of a Patient to One Reference Scan

Registers every scan of one patient to a reference scan (by default the
first, usually the admission CT), so that lesions can be followed voxel
by voxel over time. Lesion masks drawn on each scan are carried along
with nearest-neighbour interpolation.

## Usage

``` r
register_longitudinal(
  images,
  masks = NULL,
  reference = 1,
  type = c("rigid", "affine", "nonlinear"),
  method = c("niftyreg", "synthmorph", "ants", "antspy"),
  brain_mask = FALSE,
  output_dir = NULL,
  ...
)
```

## Arguments

- images:

  Scans of one patient: a named character vector of NIfTI paths or a
  named list of `tbi_image` objects. The names are the sessions, e.g.
  `c("ses-01" = "...", "ses-02" = "...")`.

- masks:

  Optional lesion masks, in the same form and with the same names as
  `images` (sessions without a mask may be left out).

- reference:

  Name or position of the reference scan. Default 1.

- type, method:

  Passed to
  [`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md).
  Defaults `"rigid"` and `"niftyreg"`.

- brain_mask:

  Logical. Restrict the registration cost to the brain with
  [`ct_brain_mask()`](https://cttir.github.io/tbimagR/dev/reference/ct_brain_mask.md)
  of the reference scan (CT only). Default `FALSE`.

- output_dir:

  Character or `NULL`. If given, the registered images and masks are
  written there as `<session>_space-<reference>[_mask].nii.gz`.

- ...:

  Further arguments to
  [`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md).

## Value

A tibble with one row per session: `session`, `is_reference`, `image`
and `mask` (list columns of `tbi_image` in the reference grid; `mask` is
`NULL` where none was given), `registration` (list column of
`tbi_registration`, `NULL` for the reference), and `rotation_deg` and
`translation_mm` (size of the head movement for rigid and affine
registrations: the largest absolute angle and the length of the
translation vector).

## Details

Within one patient a rigid registration is the default: the head is in a
different position, but the skull has the same shape. Volumes measured
on the original masks and on the registered masks should agree; a large
difference points to a failed registration (check with
[`plot_slice()`](https://cttir.github.io/tbimagR/dev/reference/plot_slice.md)).

## See also

[`lesion_change_map()`](https://cttir.github.io/tbimagR/dev/reference/lesion_change_map.md),
[`contusion_progression()`](https://cttir.github.io/tbimagR/dev/reference/contusion_progression.md)

## Examples

``` r
# \donttest{
series <- c(
  "ses-01" = tbi_example("ct_marshall2"),
  "ses-02" = tbi_example("ct_marshall2_followup")
)
masks <- c(
  "ses-01" = tbi_example("ct_marshall2", "mask"),
  "ses-02" = tbi_example("ct_marshall2_followup", "mask")
)
long <- register_longitudinal(series, masks)
#> Registering ses-02 to ses-01 (rigid, niftyreg)
long[, c("session", "is_reference", "rotation_deg", "translation_mm")]
#> # A tibble: 2 × 4
#>   session is_reference rotation_deg translation_mm
#>   <chr>   <lgl>               <dbl>          <dbl>
#> 1 ses-01  TRUE                 0              0   
#> 2 ses-02  FALSE                7.79           2.44
change <- lesion_change_map(long$mask[[1]], long$mask[[2]], label = 3)
change$summary
#> # A tibble: 1 × 8
#>   label baseline_ml followup_ml stable_ml new_ml resolved_ml change_ml  dice
#>   <int>       <dbl>       <dbl>     <dbl>  <dbl>       <dbl>     <dbl> <dbl>
#> 1     3        4.16        6.59      3.90   2.69       0.256      2.43 0.726
plot_slice(long$image[[2]], change$map, window = "brain",
           labels = change$labels)

# }
```
