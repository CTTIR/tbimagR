# Difference of Two Images

Shows `b - a` for one slice in a diverging colour scale. Before
registration the head outline lights up as a double contour; after a
good registration only true change remains, such as a growing contusion.

## Usage

``` r
plot_difference(
  a,
  b,
  slice = NULL,
  plane = c("axial", "coronal", "sagittal"),
  limit = 80,
  mask = NULL,
  pixdim = NULL
)
```

## Arguments

- a, b:

  Two images in the same grid (`tbi_image`, NIfTI paths or arrays with
  `pixdim`), e.g. the fixed image and the registered moving image of
  [`register_images()`](https://cttir.github.io/tbimagR/reference/register_images.md).

- slice:

  Integer. Slice index along the plane's axis. Default: the slice with
  the largest lesion area if `mask` is given, else the middle slice.

- plane:

  Character. `"axial"` (default), `"coronal"` or `"sagittal"`; the image
  axes are assumed to be in RAS order, as in most NIfTI files from
  'dcm2niix'.

- limit:

  Numeric. Differences beyond +/- `limit` (HU) are clipped. Default 80.

- mask:

  Optional mask in the same grid (e.g. from
  [`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md)):
  only voxels inside it are shown. This hides the bright rim that the
  interpolation leaves at the skull.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A ggplot object.

## Examples

``` r
plot_difference(tbi_example("ct_marshall2"), tbi_example("ct_marshall6"))
```
