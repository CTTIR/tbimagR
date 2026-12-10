# Checkerboard of Two Images

Interleaves two images in the same grid as a checkerboard: where they
are aligned, edges run straight across the tile borders; where they are
not, the skull and ventricles jump. This is the usual visual check of a
registration.

## Usage

``` r
plot_checkerboard(
  a,
  b,
  slice = NULL,
  plane = c("axial", "coronal", "sagittal"),
  window = c("brain", "subdural", "bone", "none"),
  tiles = 8L,
  pixdim = NULL
)
```

## Arguments

- a, b:

  Two images in the same grid (`tbi_image`, NIfTI paths or arrays with
  `pixdim`), e.g. the fixed image and the registered moving image of
  [`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md).

- slice:

  Integer. Slice index along the plane's axis of the image in RAS order
  (see
  [`reorient_ras()`](https://cttir.github.io/tbimagR/dev/reference/reorient_ras.md);
  for RAS files the same as the file's index). Default: the slice with
  the largest lesion area if `mask` is given, else the middle slice.

- plane:

  Character. `"axial"` (default), `"coronal"` or `"sagittal"`. Images in
  any storage orientation are first put in RAS order with
  [`reorient_ras()`](https://cttir.github.io/tbimagR/dev/reference/reorient_ras.md),
  so the patient's right is always on the left of the picture; letters
  at the edges show the orientation.

- window:

  Character. CT window: `"brain"`, `"subdural"`, `"bone"`, or `"none"`
  for the full intensity range (e.g. MRI).

- tiles:

  Integer. Number of tiles along the longer side. Default 8.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A ggplot object.

## Examples

``` r
# \donttest{
base <- tbi_example("ct_marshall2")
fu <- tbi_example("ct_marshall2_followup")
plot_checkerboard(base, fu)  # before registration

reg <- register_images(fu, base)
plot_checkerboard(base, reg$image)  # after

# }
```
