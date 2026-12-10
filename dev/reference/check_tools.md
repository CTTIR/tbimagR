# Check Whether the External Tools Are Installed

Each `check_*()` function looks for one tool and reports whether it is
available, its version and its path. `tbi_tools()` checks all of them at
once. None of the tools is needed for the metrics, scores, registry, QC
and plotting functions.

## Usage

``` r
check_blastct(verbose = TRUE)

check_synthseg(verbose = TRUE)

check_totalseg(verbose = TRUE)

check_dcm2niix(verbose = TRUE)

check_pydicom(python = Sys.getenv("PYTHON_BIN", "python3"), verbose = TRUE)

tbi_tools(verbose = TRUE)
```

## Arguments

- verbose:

  Logical. Print a status message. Default `TRUE`.

- python:

  Character. Python executable. Default: the `PYTHON_BIN` environment
  variable or `"python3"`.

## Value

Named list with `available` (logical), `version` (character or `NA`) and
`path` (character or `NA`). `check_synthseg()` also has `synthstrip`
(logical); `check_totalseg()` also has `licence_set` (logical; whether a
TotalSegmentator licence number is configured, needed for
[`totalseg_brain()`](https://cttir.github.io/tbimagR/dev/reference/totalseg_bleed.md)).
`tbi_tools()` returns a tibble with one row per tool.

## Details

|  |  |  |
|----|----|----|
| Function | Tool | Used by |
| `check_blastct()` | `blast-ct` (Monteiro et al. 2020) | [`blastct_segment()`](https://cttir.github.io/tbimagR/dev/reference/blastct_segment.md) |
| `check_synthseg()` | FreeSurfer `mri_synthseg`, `mri_synthstrip` | [`synthseg_parcellate()`](https://cttir.github.io/tbimagR/dev/reference/synthseg_parcellate.md), [`synthstrip_brain()`](https://cttir.github.io/tbimagR/dev/reference/synthstrip_brain.md) |
| `check_totalseg()` | `TotalSegmentator` | [`totalseg_bleed()`](https://cttir.github.io/tbimagR/dev/reference/totalseg_bleed.md), [`totalseg_brain()`](https://cttir.github.io/tbimagR/dev/reference/totalseg_bleed.md) |
| `check_dcm2niix()` | `dcm2niix` | [`convert_dcm2niix()`](https://cttir.github.io/tbimagR/dev/reference/convert_dcm2niix.md) |
| `check_pydicom()` | Python 3 with 'pydicom' | [`extract_dicom_metadata()`](https://cttir.github.io/tbimagR/dev/reference/extract_dicom_metadata.md), [`anonymize_dicom()`](https://cttir.github.io/tbimagR/dev/reference/anonymize_dicom.md) |

FreeSurfer tools are also found in `$FREESURFER_HOME/bin`.

## Examples

``` r
# Reports availability; returns `available = FALSE` when not installed.
check_blastct(verbose = FALSE)$available
#> [1] FALSE
tbi_tools(verbose = FALSE)
#> # A tibble: 8 × 5
#>   tool             available version path  used_for                             
#>   <chr>            <lgl>     <chr>   <chr> <chr>                                
#> 1 BLAST-CT         FALSE     NA      NA    CT lesion segmentation (blastct_segm…
#> 2 SynthSeg         FALSE     NA      NA    Skull stripping and brain parcellati…
#> 3 TotalSegmentator FALSE     NA      NA    Haemorrhage and brain structures (to…
#> 4 dcm2niix         FALSE     NA      NA    DICOM to NIfTI (convert_dcm2niix)    
#> 5 pydicom          FALSE     NA      NA    DICOM metadata and anonymisation (op…
#> 6 SynthMorph       FALSE     NA      NA    Registration of CT and MRI (synthmor…
#> 7 ANTs             FALSE     NA      NA    Registration with SyN (ants_register)
#> 8 RNiftyReg        TRUE      2.8.6   NA    Registration in R, default engine (r…
```
