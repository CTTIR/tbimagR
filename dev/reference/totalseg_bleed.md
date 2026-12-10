# Segment Intracerebral Haemorrhage and Brain Structures with TotalSegmentator

`totalseg_bleed()` runs the TotalSegmentator task `cerebral_bleed`, an
openly licensed (Apache-2.0) model for intracerebral haemorrhage on CT.
`totalseg_brain()` runs the task `brain_structures`, which segments CT
brain structures used for mass effect: ventricles, septum pellucidum,
subarachnoid space, brainstem, lobes and deep grey matter. That task
needs a TotalSegmentator licence, free for non-commercial (academic) use
and set once with `totalseg_set_license -l <number>`.

## Usage

``` r
totalseg_bleed(
  input,
  output_dir = NULL,
  device = "cpu",
  overwrite = FALSE,
  verbose = TRUE
)

totalseg_brain(
  input,
  output_dir = NULL,
  device = "cpu",
  fast = FALSE,
  overwrite = FALSE,
  verbose = TRUE
)

totalseg_brain_mask(
  input,
  output_dir = NULL,
  device = "cpu",
  overwrite = FALSE,
  verbose = TRUE
)
```

## Arguments

- input:

  Character. Path to the head CT (`.nii` or `.nii.gz`).

- output_dir:

  Character. Folder for the TotalSegmentator output. Default:
  `<input>_totalseg_<task>` next to the input.

- device:

  Character. `"cpu"`, `"gpu"` or `"gpu:X"`.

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

- fast:

  Logical. Use the faster low-resolution model where the task has one.
  Default `FALSE`.

## Value

`totalseg_bleed()`: path of `intracerebral_hemorrhage.nii.gz`.
`totalseg_brain()`: path of the output folder, with attribute `files`
(one mask per structure). `NA` with a warning on failure.

`totalseg_brain_mask()`: path of `brain.nii.gz` (a whole-brain mask from
the openly licensed `total` task, restricted to the brain with
`--roi_subset brain`), or `NA` with a warning on failure. It is a
learned alternative to
[`ct_brain_mask()`](https://cttir.github.io/tbimagR/dev/reference/ct_brain_mask.md);
unlike the latter it leaves out extra-axial collections and CSF spaces
outside the brain.

## References

Wasserthal J, Breit HC, Meyer MT, et al. (2023). TotalSegmentator:
robust segmentation of 104 anatomic structures in CT images. *Radiology:
Artificial Intelligence* 5(5):e230024.
[doi:10.1148/ryai.230024](https://doi.org/10.1148/ryai.230024)

## Examples

``` r
if (FALSE) { # \dontrun{
totalseg_bleed("head_ct.nii.gz", output_dir = "derivatives/bleed")
} # }
```
