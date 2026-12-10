# Export a Lesion Mask as a BIDS Derivative

Writes a lesion label map in the layout of the Brain Imaging Data
Structure (BIDS) for derivatives, so that segmentations from different
tools and readers can be shared and found again:

## Usage

``` r
export_bids_derivatives(
  mask,
  pat_id,
  session,
  out_dir,
  labels = tbi_labels("tbimagR"),
  desc = "lesion",
  space = "orig",
  source = NULL,
  generated_by = list(Name = "tbimagR"),
  definitions = list(),
  pixdim = NULL,
  overwrite = FALSE
)
```

## Arguments

- mask:

  A label map: a `tbi_image`, a NIfTI path, or an array (then `pixdim`
  is needed).

- pat_id, session:

  Character. Patient and session identifiers.

- out_dir:

  Character. Root folder of the derivative dataset.

- labels:

  Tibble with `label` and `name`. Default `tbi_labels("tbimagR")`.

- desc:

  Character. The `desc` entity. Default `"lesion"`.

- space:

  Character. The `space` entity. Default `"orig"` (the space of the
  source image).

- source:

  Character or `NULL`. The source image, recorded in `Sources`.

- generated_by:

  List with `Name`, `Version` and optionally `Description`, e.g.
  `list(Name = "BLAST-CT", Version = "2.1.0")`.

- definitions:

  Named list of further information for the sidecar.

- pixdim:

  Numeric vector of length 3 (mm). Only for a plain array.

- overwrite:

  Logical. Replace an existing derivative only when its sidecar's entity
  fingerprint matches these inputs. Default `FALSE`. Older exports
  without fingerprints cannot be extended or replaced in the same
  subject directory automatically; use a separate output dataset.

## Value

Character vector of the files written, invisibly.

## Details

- `sub-<id>/ses-<ses>/anat/sub-<id>_ses-<ses>_space-<space>_desc-<desc>_dseg.nii.gz`

- the same name with `.tsv`: the label lookup table (`index`, `name`)

- the same name with `.json`: a sidecar with `Sources`, `GeneratedBy`
  and any definitions used (e.g. the contusion-progression definition)

- `dataset_description.json` in `out_dir` (written once)

Patient and session IDs are reduced to letters and digits, as BIDS
labels require (`"TBI-001"` becomes `"TBI001"`, `"ses-01"` becomes
`"01"`). Sanitisation collisions are rejected. An entity fingerprint in
each sidecar records the exact input identifiers without copying them
into the public JSON. It is an integrity check, not an anonymisation
method.

All artifacts are validated and staged before publication. Files are
replaced individually by rename; a caught publication error rolls back
the earlier files. A process or machine crash is not a dataset-wide
transaction. A lock directory prevents concurrent exports to the same
dataset; after an interrupted run, inspect outputs before removing it.

## References

Gorgolewski KJ, Auer T, Calhoun VD, et al. (2016). The brain imaging
data structure, a format for organizing and describing outputs of
neuroimaging experiments. *Scientific Data* 3:160044.
[doi:10.1038/sdata.2016.44](https://doi.org/10.1038/sdata.2016.44)

## Examples

``` r
out <- file.path(tempdir(), "derivatives-example")
files <- export_bids_derivatives(
  tbi_example("ct_marshall6", "mask"), pat_id = "TBI-001",
  session = "ses-01", out_dir = out,
  generated_by = list(Name = "manual", Version = "1")
)
basename(files)
#> [1] "sub-TBI001_ses-01_space-orig_desc-lesion_dseg.nii.gz"
#> [2] "sub-TBI001_ses-01_space-orig_desc-lesion_dseg.tsv"   
#> [3] "sub-TBI001_ses-01_space-orig_desc-lesion_dseg.json"  
#> [4] "dataset_description.json"                            
unlink(out, recursive = TRUE)
```
