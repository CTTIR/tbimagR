# Show the Calipers Used by the ABC/2 Estimate

Draws A (the maximum corner-to-corner diameter) and B (the perpendicular
extent) on the largest lesion slice. The image is first put in RAS
order; calculations use those native planes. Oblique/sheared
acquisitions must be resliced explicitly. For an irregular or multifocal
mask, the calipers span its full extent and may overestimate a
single-haematoma volume.

## Usage

``` r
plot_abc2(
  img,
  mask,
  label = 1L,
  weights = TRUE,
  window = "subdural",
  pixdim = NULL,
  labels = tbi_labels()
)
```

## Arguments

- img:

  The image: a `tbi_image`, a NIfTI path, or an array (then `pixdim` is
  needed).

- mask:

  Optional label map in the same physical grid. A bare array inherits
  the image coordinates; image objects and paths must match them.

- label:

  Integer. The label value of the haematoma. Default 1.

- weights:

  Logical. Apply Kothari's slice weights to C (default `TRUE`), or count
  every slice with haematoma fully (`FALSE`).

- window:

  Character. CT window: `"brain"`, `"subdural"`, `"bone"`, or `"none"`
  for the full intensity range (e.g. MRI).

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

- labels:

  Tibble with `label` and `name` for the mask legend. Default
  `tbi_labels("tbimagR")`.

## Value

A ggplot with the calculation stored as `abc2`.

## Examples

``` r
plot_abc2(tbi_example("ct_marshall6"), tbi_example("ct_marshall6", "mask"), label = 1)
```
