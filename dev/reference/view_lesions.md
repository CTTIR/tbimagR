# Explore Linked Slices and Lesion Surfaces Offline

A self-contained HTML widget with linked native image planes, a
rotatable exact voxel surface, class toggles, window/level and labelled
keyboard controls. It uses Canvas 2D, needs no WebGL, and uploads no
images. A static mesh preview and volume table are included outside the
canvas.

## Usage

``` r
view_lesions(
  img,
  mask,
  labels = tbi_labels(),
  select = NULL,
  pixdim = NULL,
  window = c("brain", "subdural", "bone", "none"),
  max_voxels = 2000000L,
  max_triangles = 200000L,
  width = NULL,
  height = "auto"
)
```

## Arguments

- img:

  Image as a `tbi_image`, NIfTI path, or array.

- mask:

  Label map on exactly the same physical grid.

- labels:

  Label/name data frame, as in
  [`lesion_mesh()`](https://cttir.github.io/tbimagR/dev/reference/lesion_mesh.md).

- select:

  Selected positive labels; default all foreground labels.

- pixdim:

  Voxel size in mm for plain arrays.

- window:

  CT window (`"brain"`, `"subdural"`, `"bone"`) or `"none"` for the full
  finite intensity range.

- max_voxels:

  Payload guard, default two million voxels. Larger volumes fail
  explicitly; crop/resample separately if appropriate.

- max_triangles:

  Explicit surface budget, passed to
  [`lesion_mesh()`](https://cttir.github.io/tbimagR/dev/reference/lesion_mesh.md).

- width, height:

  Widget size; the four panels stack on narrow screens.

## Value

An `htmlwidget`. Save it offline with
[`htmlwidgets::saveWidget()`](https://rdrr.io/pkg/htmlwidgets/man/saveWidget.html).

## Details

Images are permuted/flipped to nearest RAS storage, not resampled. For
oblique or sheared acquisitions these remain native acquisition planes,
not true orthogonal anatomical reslices. The displayed world crosshair
uses the full affine; the in-plane parallelogram preserves shear. Slice
display uses radiological convention. Mesh vertices use world RAS mm.
Only the displayed intensities are linearly quantized to 16 bits; the
quantization interval is recorded in the widget. Original image data and
source-mask volumes are unchanged.

## Examples

``` r
if (requireNamespace("htmlwidgets", quietly = TRUE) &&
    requireNamespace("htmltools", quietly = TRUE) &&
    requireNamespace("jsonlite", quietly = TRUE)) {
  view_lesions(tbi_example("ct_marshall2"),
               tbi_example("ct_marshall2", "mask"))
}
Static surface preview and source-mask volumes
Source-mask measurements; camera and window controls do not change these values.
    
Class
```
