# Lesion Volumes from a Label Map

Counts the voxels of each lesion class and converts them to millilitres
with the voxel volume of the image (the determinant of its
voxel-to-world matrix, so anisotropic and oblique voxels are handled).
For each class it also reports the number of separate lesions (connected
components) and the volume of the largest one, e.g. for the "mass lesion
\> 25 mL" item of the Marshall and Helsinki scores.

## Usage

``` r
lesion_volumes(
  mask,
  labels = tbi_labels("tbimagR"),
  pixdim = NULL,
  min_voxels = 1L,
  connectivity = 26L
)
```

## Arguments

- mask:

  A label map: a `tbi_image`, a NIfTI path, or an integer array (then
  `pixdim` is needed). 0 is background.

- labels:

  Tibble with columns `label` and `name`, e.g. from
  [`tbi_labels()`](https://cttir.github.io/tbimagR/dev/reference/tbi_labels.md).
  Default `tbi_labels("tbimagR")`.

- pixdim:

  Numeric vector of length 3 (mm). Only for a plain array.

- min_voxels:

  Integer. Components smaller than this are not counted as lesions
  (their voxels still count towards the volume). Default 1.

- connectivity:

  Integer. 26 (default), 18 or 6; see
  [`label_components()`](https://cttir.github.io/tbimagR/dev/reference/label_components.md).

## Value

Tibble with one row per class: `label`, `name`, `n_voxels`, `volume_ml`,
`n_components` and `largest_ml`.

## Details

Every class of `labels` appears in the result, with volume 0 if it is
absent. Values in the mask that are not in `labels` are reported with a
message and `name = NA`.

## See also

[`abc2_from_mask()`](https://cttir.github.io/tbimagR/dev/reference/compute_abc2.md)
for the ABC/2 estimate of the same lesion.

## Examples

``` r
mask <- array(0L, c(40, 40, 10))
mask[5:14, 5:14, 2:6] <- 1L   # one EDH block
mask[25:30, 25:30, 2:3] <- 3L # two contusions
mask[25:30, 25:30, 8:9] <- 3L
lesion_volumes(mask, pixdim = c(0.5, 0.5, 5))
#> # A tibble: 6 × 6
#>   label name   n_voxels volume_ml n_components largest_ml
#>   <int> <chr>     <int>     <dbl>        <int>      <dbl>
#> 1     1 EDH         500     0.625            1      0.625
#> 2     2 SDH           0     0                0      0    
#> 3     3 IPH         144     0.18             2      0.09 
#> 4     4 IVH           0     0                0      0    
#> 5     5 SAH           0     0                0      0    
#> 6     6 oedema        0     0                0      0    
```
