# Maximal Thickness of an Extra-axial Haematoma

Approximates the maximal thickness of a lesion, as measured by a reader
perpendicular to the skull for subdural and epidural haematomas, by the
diameter of the largest circle that fits inside the lesion on any slice.
It is computed in mm in each slice from the largest distance between a
lesion pixel and the nearest pixel outside the lesion, and is accurate
to about one pixel.

## Usage

``` r
lesion_thickness(mask, label = 1L, pixdim = NULL)
```

## Arguments

- mask:

  A label map: a `tbi_image`, a NIfTI path, or an array (then `pixdim`
  is needed). The third array dimension must be the slice direction
  (axial for a standard head CT).

- label:

  Integer. The label value of the haematoma. Default 1.

- pixdim:

  Numeric vector of length 3 (mm). Only for a plain array.

## Value

Numeric. Maximal thickness in mm (0 if the label is absent).

## Details

The Brain Trauma Foundation surgical guidelines use thickness thresholds
of 10 mm for acute subdural and 15 mm for epidural haematoma (Bullock et
al. 2006); a reader's caliper measurement remains the reference.

## Examples

``` r
# A slab 7 voxels thick at 1 mm in-plane resolution
mask <- array(0L, c(30, 30, 3))
mask[5:11, 3:28, 1:3] <- 2L
lesion_thickness(mask, label = 2, pixdim = c(1, 1, 5))
#> [1] 7
```
