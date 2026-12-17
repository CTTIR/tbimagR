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

  Logical. Run again if the output exists? Default `FALSE`, so only
  outputs with matching complete run receipts are reused. Existing
  outputs without a receipt, changed inputs/parameters, or missing
  sidecars require a new output path or explicit `overwrite = TRUE`.
  Each successful run writes `<output>.tbimagr-run.rds` with command,
  tool identity, package version and input/output checksums. Replacement
  runs preserve the previous files until every requested artifact is
  produced; failed runs restore the prior files and receipt. Output
  locks prevent concurrent writers to the same artifacts.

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
if (FALSE) { # \dontrun{
synthstrip_brain("head_ct.nii.gz", output_dir = "derivatives")
} # }
```
