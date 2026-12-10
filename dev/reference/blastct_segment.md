# Segment TBI Lesions on Head CT with BLAST-CT

Runs BLAST-CT (Monteiro et al. 2020), a deep-learning model trained on
CENTER-TBI head CT, on one non-contrast head CT. The output is a label
map in the space of the input with four classes: 1 intraparenchymal
haemorrhage (IPH), 2 extra-axial haemorrhage, 3 perilesional oedema, 4
intraventricular haemorrhage (IVH). Use
[`lesion_volumes()`](https://cttir.github.io/tbimagR/dev/reference/lesion_volumes.md)
with `labels = tbi_labels("blastct")` for the volume of each class.

## Usage

``` r
blastct_segment(
  input,
  output = NULL,
  output_dir = NULL,
  device = "cpu",
  ensemble = FALSE,
  overwrite = FALSE,
  verbose = TRUE
)
```

## Arguments

- input:

  Character. Path to the head CT (`.nii` or `.nii.gz`).

- output:

  Character. Path of the label map; must end in `.nii.gz`. Default:
  `<input>_blastct.nii.gz` in `output_dir`.

- output_dir:

  Character. Folder for the default output. Default: the folder of
  `input`.

- device:

  Character or integer. `"cpu"` or the index of a CUDA GPU.

- ensemble:

  Logical. Use the ensemble of models (more accurate, slower). Default
  `FALSE`.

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

Character. Path of the label map, or `NA` with a warning when BLAST-CT
fails or writes no file.

## Details

BLAST-CT is a research tool and not intended for clinical use. Its
single-image command works in the fixed folder `/tmp/blast_ct`, so do
not run two BLAST-CT jobs at the same time on one machine. On a CPU one
image can take up to an hour.

## References

Monteiro M, Newcombe VFJ, Mathieu F, et al. (2020). Multiclass semantic
segmentation and quantification of traumatic brain injury lesions on
head CT using deep learning: an algorithm development and multicentre
validation study. *The Lancet Digital Health* 2(6):e314–e322.
[doi:10.1016/S2589-7500(20)30085-6](https://doi.org/10.1016/S2589-7500%2820%2930085-6)

## See also

[`check_blastct()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md),
[`lesion_volumes()`](https://cttir.github.io/tbimagR/dev/reference/lesion_volumes.md)

## Examples

``` r
if (FALSE) { # \dontrun{
blastct_segment("head_ct.nii.gz", output_dir = "derivatives")
} # }
```
