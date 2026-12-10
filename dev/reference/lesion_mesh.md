# Reconstruct the Exact Boundary of Labelled Voxels

Triangulates the exposed faces of each selected voxel class. This is an
exact, unsmoothed voxel-boundary surface, not a subvoxel anatomical
estimate. Adjacent voxels of the same class share no interior face.
Image edges are closed; vertices lie half a voxel from voxel centres.
The full affine maps vertices into RAS world millimetres, including
shear and reflections. Triangle winding is outward even for a reflected
affine. Numeric volumes always come from the original labelled voxels.

## Usage

``` r
lesion_mesh(
  mask,
  labels = tbi_labels(),
  select = NULL,
  pixdim = NULL,
  max_triangles = 200000L
)
```

## Arguments

- mask:

  Label map as a `tbi_image`, NIfTI path, or array.

- labels:

  Data frame with unique integer `label` and `name` columns.

- select:

  Integer vector of positive labels to include; `NULL` includes all
  nonzero labels present. Unlisted labels receive a numeric name.

- pixdim:

  Voxel size in mm for a plain array.

- max_triangles:

  Maximum number of triangles; larger surfaces fail with an actionable
  message, without silently simplifying the data.

## Value

A `tbi_mesh` list containing `vertices` (world mm), `triangles`
(one-based indices), per-triangle `label` and `component`, a `summary`
table of source-mask volumes, and geometry/provenance metadata.
Component identifiers are numbered within each class using 6-neighbour
connectivity.

## Examples

``` r
mesh <- lesion_mesh(tbi_example("ct_marshall2", "mask"))
mesh$summary
#>   label   name  colour n_voxels volume_ml
#> 1     3    IPH #D55E00      260     4.160
#> 2     6 oedema #009E73      376     6.016
plot_lesion_3d(mesh)
```
