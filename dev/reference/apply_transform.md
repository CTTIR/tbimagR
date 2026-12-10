# Apply a Registration to Another Image

Resamples an image that lies in the space of the moving image of a
registration (for example the lesion mask drawn on the follow-up scan)
into the grid of the fixed image.

## Usage

``` r
apply_transform(
  x,
  registration,
  interpolation = c("auto", "nearest", "linear"),
  pixdim = NULL
)
```

## Arguments

- x:

  Image in the moving space: `tbi_image`, NIfTI path or array.

- registration:

  A `tbi_registration` from
  [`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md).

- interpolation:

  Character. `"auto"` (default), `"nearest"` or `"linear"`.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A `tbi_image` in the grid of the fixed image.

## Details

Use `interpolation = "nearest"` for label maps and masks so that labels
stay labels. With `"auto"`, an image counts as a label map when it holds
only whole numbers and most neighbouring voxels share their value (true
for masks and parcellations with any number of labels, e.g. 'SynthSeg'
output; not for CT in HU or MRI).

## Examples

``` r
# \donttest{
reg <- register_images(tbi_example("ct_marshall2_followup"),
                       tbi_example("ct_marshall2"))
m <- apply_transform(tbi_example("ct_marshall2_followup", "mask"), reg)
table(m$data)
#> 
#>      0      3      6 
#> 524322    412    578 
# }
```
