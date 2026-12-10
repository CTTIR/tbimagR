# Draw a Shaded Static View of Lesion Surfaces

Orthographic projection of the same world-coordinate mesh used by
[`view_lesions()`](https://cttir.github.io/tbimagR/dev/reference/view_lesions.md).
All surfaces retain the voxel resolution. A `context` mesh may show an
explicitly supplied brain/head mask, but is not a cortical
reconstruction. Camera angles change only the display.

## Usage

``` r
plot_lesion_3d(
  mesh,
  context = NULL,
  azimuth = 35,
  elevation = 25,
  opacity = 0.95,
  context_alpha = 0.08,
  title = "Lesion surfaces"
)
```

## Arguments

- mesh:

  A `tbi_mesh` from
  [`lesion_mesh()`](https://cttir.github.io/tbimagR/dev/reference/lesion_mesh.md).

- context:

  Optional context `tbi_mesh`, drawn translucently.

- azimuth, elevation:

  Camera angles in degrees; elevation must lie between -89 and 89.

- opacity:

  Opacity of lesion faces, from zero to one.

- context_alpha:

  Opacity of context faces, from zero to one.

- title:

  Plot title.

## Value

A ggplot object, usable with
[`save_fig()`](https://cttir.github.io/tbimagR/dev/reference/save_fig.md)
or [`ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html).

## Examples

``` r
plot_lesion_3d(lesion_mesh(tbi_example("ct_marshall6", "mask")))
```
