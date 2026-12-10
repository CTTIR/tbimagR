# Haematoma Volume by the ABC/2 Rule

The ABC/2 rule (Kothari et al. 1996) estimates the volume of an
intracranial haematoma as half the product of three diameters, as if the
haematoma were an ellipsoid: \$\$V = A \times B \times C / 2\$\$ with A
the largest diameter on the axial slice with the largest haematoma area,
B the largest diameter perpendicular to A on the same slice, and C the
number of slices with haematoma times the slice thickness. Kothari et
al. weight each slice by its haematoma area relative to the largest
slice: 1 if at least 75 %, 0.5 if 25 to 75 %, 0 if less than 25 %. With
A, B and C in cm the result is in mL.

## Usage

``` r
compute_abc2(a_cm, b_cm, c_cm)

abc2_from_mask(mask, label = 1L, pixdim = NULL, weights = TRUE)
```

## Arguments

- a_cm, b_cm, c_cm:

  Numeric. Diameters A, B and C in cm.

- mask:

  A label map: a `tbi_image`, a NIfTI path, or an array (then `pixdim`
  is needed). The third array dimension must be the slice direction
  (axial for a standard head CT).

- label:

  Integer. The label value of the haematoma. Default 1.

- pixdim:

  Numeric vector of length 3 (mm). Only for a plain array.

- weights:

  Logical. Apply Kothari's slice weights to C (default `TRUE`), or count
  every slice with haematoma fully (`FALSE`).

## Value

`compute_abc2()`: numeric vector of volumes in mL.

`abc2_from_mask()`: tibble with one row: `label`, `a_cm`, `b_cm`,
`c_cm`, `n_slices`, `abc2_ml` and `voxel_ml` (the volume by voxel
count). All volumes are 0 if the label is absent.

## Details

- `compute_abc2()` takes the three diameters, e.g. measured by a reader
  with calipers.

- `abc2_from_mask()` measures A, B and C on a segmentation and returns
  the ABC/2 volume next to the voxel-count volume. This shows how far
  the bedside estimate is from the segmented volume, which is useful in
  teaching and when comparing studies that used either method.

The slice weights were introduced for irregular haemorrhages. On a
smooth ellipsoid they shorten C to about 0.68 of its height, so the
weighted ABC/2 is about 32 % below the true volume; with
`weights = FALSE` ABC/2 is close to the ellipsoid volume (about 5 %
below it, as 1/2 stands in for pi/6). The example below shows both.

`abc2_from_mask()` takes B as the width of the haematoma perpendicular
to A (its extent in that direction). For ellipses and other convex,
symmetric shapes this is the largest diameter perpendicular to A, as
Kothari et al. define it; for crescent or irregular shapes it can be
larger.

The ellipsoid assumption fits epidural haematomas and round contusions
better than crescent-shaped subdural haematomas, for which ABC/2 tends
to overestimate the volume (Gebel et al. 1998).

## References

Kothari RU, Brott T, Broderick JP, et al. (1996). The ABCs of measuring
intracerebral hemorrhage volumes. *Stroke* 27(8):1304–1305.
[doi:10.1161/01.str.27.8.1304](https://doi.org/10.1161/01.str.27.8.1304)

Gebel JM, Sila CA, Sloan MA, et al. (1998). Comparison of the ABC/2
estimation technique to computer-assisted volumetric analysis of
intraparenchymal and subdural hematomas complicating the GUSTO-1 trial.
*Stroke* 29(9):1799–1801.
[doi:10.1161/01.str.29.9.1799](https://doi.org/10.1161/01.str.29.9.1799)

## Examples

``` r
compute_abc2(a_cm = 4, b_cm = 3, c_cm = 2)
#> [1] 12
# An ellipsoid with semi-axes 20, 15 and 10 mm: true volume 12.6 mL
g <- expand.grid(x = 1:60, y = 1:60, z = 1:40)
inside <- ((g$x - 30.5) / 20)^2 + ((g$y - 30.5) / 15)^2 +
  ((g$z - 20.5) / 10)^2 <= 1
mask <- array(as.integer(inside), c(60, 60, 40))
abc2_from_mask(mask, pixdim = c(1, 1, 1))
#> # A tibble: 1 × 7
#>   label  a_cm  b_cm  c_cm n_slices abc2_ml voxel_ml
#>   <int> <dbl> <dbl> <dbl>    <int>   <dbl>    <dbl>
#> 1     1  4.04  3.12   1.4       20    8.82     12.6
abc2_from_mask(mask, pixdim = c(1, 1, 1), weights = FALSE)
#> # A tibble: 1 × 7
#>   label  a_cm  b_cm  c_cm n_slices abc2_ml voxel_ml
#>   <int> <dbl> <dbl> <dbl>    <int>   <dbl>    <dbl>
#> 1     1  4.04  3.12     2       20    12.6     12.6
```
