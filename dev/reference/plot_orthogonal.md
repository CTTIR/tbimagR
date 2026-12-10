# Three Linked Orthogonal Slice Views

Shows the axial, coronal and sagittal storage planes through one point,
after RAS reorientation. Crosshairs identify the same location in all
panels. Oblique acquisitions retain their native planes; this is not
anatomical reslicing. A scale bar is shown in each panel. Nonorthogonal
grids require explicit reslicing or
[`view_lesions()`](https://cttir.github.io/tbimagR/dev/reference/view_lesions.md)
instead.

## Usage

``` r
plot_orthogonal(
  img,
  mask = NULL,
  point = NULL,
  window = "brain",
  labels = tbi_labels(),
  alpha = 0.5,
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

- point:

  One world-coordinate point in mm, or `NULL` for the centre of the
  foreground mask (the image centre when no foreground exists).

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

A patchwork composition of three ggplots.

## Examples

``` r
plot_orthogonal(tbi_example("ct_marshall4"),
                tbi_example("ct_marshall4", "mask"), window = "subdural")
```
