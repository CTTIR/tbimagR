# Segment Brain Structures with SynthSeg

Runs FreeSurfer's `mri_synthseg` (Billot et al. 2023), which segments
the brain on MRI of any contrast and resolution, and on CT. Use it for
ventricle and tissue volumes, for example on follow-up MRI after TBI.

## Usage

``` r
synthseg_parcellate(
  input,
  output = NULL,
  output_dir = NULL,
  robust = TRUE,
  parc = FALSE,
  volumes = TRUE,
  threads = NULL,
  overwrite = FALSE,
  verbose = TRUE
)
```

## Arguments

- input:

  Character. Path to the image (`.nii` or `.nii.gz`).

- output:

  Character. Path of the label map. Default: `<input>_synthseg.nii.gz`
  in `output_dir`.

- output_dir:

  Character. Folder for the default output. Default: the folder of
  `input`.

- robust:

  Logical. Use the robust model, recommended for clinical scans and CT.
  Default `TRUE`.

- parc:

  Logical. Also parcellate the cortex. Default `FALSE`.

- volumes:

  Logical. Write the volume table `<output>_volumes.csv`. Default
  `TRUE`.

- threads:

  Integer or `NULL`. Number of CPU threads.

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

Character. Path of the label map (with attribute `volumes`, the CSV path
or `NA`), or `NA` with a warning on failure.

## References

Billot B, Greve DN, Puonti O, et al. (2023). SynthSeg: segmentation of
brain MRI scans of any contrast and resolution without retraining.
*Medical Image Analysis* 86:102789.
[doi:10.1016/j.media.2023.102789](https://doi.org/10.1016/j.media.2023.102789)

## Examples

``` r
if (FALSE) { # \dontrun{
synthseg_parcellate("T1w.nii.gz", output_dir = "derivatives")
} # }
```
