# Strip the Skull with SynthStrip

Runs FreeSurfer's `mri_synthstrip` (Hoopes et al. 2022), which removes
non-brain tissue from MRI of any contrast and from CT.

## Usage

``` r
synthstrip_brain(
  input,
  output = NULL,
  mask = NULL,
  output_dir = NULL,
  overwrite = FALSE,
  verbose = TRUE
)
```

## Arguments

- input:

  Character. Path to the image (`.nii` or `.nii.gz`).

- output:

  Character. Path of the skull-stripped image. Default:
  `<input>_brain.nii.gz` in `output_dir`.

- mask:

  Character. Path of the brain mask, or `NULL` (the default) for
  `<input>_brainmask.nii.gz` next to `output`. `NA` writes no mask.

- output_dir:

  Character. Folder for the default output. Default: the folder of
  `input`.

- overwrite:

  Logical. Run again if the output exists? Default `FALSE`, so finished
  images are skipped.

- verbose:

  Logical. Print progress. Default `TRUE`.

## Value

Character. Path of the skull-stripped image (with attribute `mask`, the
mask path), or `NA` with a warning on failure.

## References

Hoopes A, Mora JS, Dalca AV, Fischl B, Hoffmann M (2022). SynthStrip:
skull-stripping for any brain image. *NeuroImage* 260:119474.
[doi:10.1016/j.neuroimage.2022.119474](https://doi.org/10.1016/j.neuroimage.2022.119474)

## Examples

``` r
dir <- file.path(tempdir(), "synthstrip-example")
dir.create(dir, showWarnings = FALSE)
t1 <- file.path(dir, "sub-01_T1w.nii.gz")
file.create(t1, file.path(dir, "sub-01_T1w_brain.nii.gz"))
#> [1] TRUE TRUE
synthstrip_brain(t1)
#> ℹ Output exists, skipping: /tmp/RtmplRDkTz/synthstrip-example/sub-01_T1w_brain.nii.gz
#> [1] "/tmp/RtmplRDkTz/synthstrip-example/sub-01_T1w_brain.nii.gz"
#> attr(,"mask")
#> [1] "/tmp/RtmplRDkTz/synthstrip-example/sub-01_T1w_brainmask.nii.gz"
unlink(dir, recursive = TRUE)
```
