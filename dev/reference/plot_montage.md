# Montage of Several Slices

Shows evenly spaced slices of an image in one figure, optionally with a
mask on top, in radiological convention (the patient's right on the left
of the picture).

## Usage

``` r
plot_montage(
  img,
  mask = NULL,
  slices = NULL,
  n = 6L,
  ncol = 3L,
  plane = c("axial", "coronal", "sagittal"),
  window = c("brain", "subdural", "bone", "none"),
  labels = tbi_labels(),
  alpha = 0.6,
  pixdim = NULL
)
```

## Arguments

- img:

  The image: a `tbi_image`, a NIfTI path, or an array (then `pixdim` is
  needed).

- mask:

  Optional label map in the same physical grid. A bare array inherits
  the image coordinates; image objects and paths must match them.

- slices:

  Integer vector of slices, or `NULL` (default) for `n` evenly spaced
  slices (through the mask if given).

- n:

  Integer. Number of slices when `slices` is `NULL`. Default 6.

- ncol:

  Integer. Number of columns. Default 3.

- plane:

  Character. `"axial"` (default), `"coronal"` or `"sagittal"`. Images in
  any storage orientation are first put in RAS order with
  [`reorient_ras()`](https://cttir.github.io/tbimagR/dev/reference/reorient_ras.md),
  so the patient's right is always on the left of the picture; letters
  at the edges show the orientation.

- window:

  Character. CT window: `"brain"`, `"subdural"`, `"bone"`, or `"none"`
  for the full intensity range (e.g. MRI).

- labels:

  Tibble with `label` and `name` for the mask legend. Default
  `tbi_labels("tbimagR")`.

- alpha:

  Numeric. Opacity of the mask. Default 0.5.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

## Value

A ggplot object.

## Examples

``` r
plot_montage(tbi_example("ct_marshall6"), tbi_example("ct_marshall6", "mask"),
             n = 6, ncol = 3)
```
