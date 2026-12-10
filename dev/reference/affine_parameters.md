# Size, Rotation and Translation of an Affine Transform

Splits a 4 x 4 world-space affine matrix (e.g. `registration$affine`
from
[`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md))
into rotation angles, translation, scales and skews. For a rigid
registration of two scans of one patient this shows how far the head
moved between the scans.

## Usage

``` r
affine_parameters(affine)
```

## Arguments

- affine:

  A 4 x 4 matrix, or a `tbi_registration` from a rigid or affine
  [`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md)
  with `method = "niftyreg"`.

## Value

A list with `angles_deg` (rotation about x, y and z in degrees),
`translation_mm`, `scales` and `skews`.

## Examples

``` r
a <- diag(4)
a[1:3, 4] <- c(5, -2, 3)
affine_parameters(a)
#> $angles_deg
#> x.r2    y z.r1 
#>    0    0    0 
#> 
#> $translation_mm
#>  x  y  z 
#>  5 -2  3 
#> 
#> $scales
#> x y z 
#> 1 1 1 
#> 
#> $skews
#> xy xz yz 
#>  0  0  0 
#> 
```
