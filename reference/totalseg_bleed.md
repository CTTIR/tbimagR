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

  Logical. Run again if the output exists? Default `FALSE`, so finished
  images are skipped.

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
[`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md);
unlike the latter it leaves out extra-axial collections and CSF spaces
outside the brain.

## References

Wasserthal J, Breit HC, Meyer MT, et al. (2023). TotalSegmentator:
robust segmentation of 104 anatomic structures in CT images. *Radiology:
Artificial Intelligence* 5(5):e230024.
[doi:10.1148/ryai.230024](https://doi.org/10.1148/ryai.230024)

## Examples

``` r
dir <- file.path(tempdir(), "totalseg-example")
out <- file.path(dir, "sub-01_ct_totalseg_cerebral_bleed")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
ct <- file.path(dir, "sub-01_ct.nii.gz")
file.create(ct, file.path(out, "intracerebral_hemorrhage.nii.gz"))
#> [1] TRUE TRUE
totalseg_bleed(ct)
#> ℹ Output exists, skipping: /tmp/RtmpC6KAof/totalseg-example/sub-01_ct_totalseg_cerebral_bleed/intracerebral_hemorrhage.nii.gz
#> [1] "/tmp/RtmpC6KAof/totalseg-example/sub-01_ct_totalseg_cerebral_bleed/intracerebral_hemorrhage.nii.gz"
unlink(dir, recursive = TRUE)
```
