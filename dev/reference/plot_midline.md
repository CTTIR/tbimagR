# Plot Midline Landmarks and Their Measured Displacement

The three landmarks are projected onto the RAS-ordered axial storage
slice containing the septum. The dashed line joins the two midline
landmarks; the solid segment is the perpendicular to this line. The
displayed measurement uses
[`compute_midline_shift()`](https://cttir.github.io/tbimagR/dev/reference/compute_midline_shift.md)
in world x-y mm. This composition requires axis-aligned axial images;
reslice oblique images before comparing a world-plane distance with this
slice view.

## Usage

``` r
plot_midline(
  img,
  anterior,
  posterior,
  septum,
  mask = NULL,
  window = "subdural",
  pixdim = NULL,
  labels = tbi_labels()
)
```

## Arguments

- img:

  The image: a `tbi_image`, a NIfTI path, or an array (then `pixdim` is
  needed).

- anterior, posterior, septum:

  Numeric vector of length 3 or a matrix with 3 columns (one row per
  measurement): the anterior and posterior midline points and the septum
  pellucidum.

- mask:

  Optional label map in the same physical grid. A bare array inherits
  the image coordinates; image objects and paths must match them.

- window:

  Character. CT window: `"brain"`, `"subdural"`, `"bone"`, or `"none"`
  for the full intensity range (e.g. MRI).

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

- labels:

  Tibble with `label` and `name` for the mask legend. Default
  `tbi_labels("tbimagR")`.

## Value

A ggplot with the signed shift stored as `midline_shift_mm`.

## Examples

``` r
lm <- subset(tbi_example_truth("landmarks"), pat_id == "marshall4")
xyz <- function(n) as.numeric(lm[lm$landmark == n, c("x", "y", "z")])
plot_midline(tbi_example("ct_marshall4"), xyz("midline_anterior"),
             xyz("midline_posterior"), xyz("septum_pellucidum"))
```
