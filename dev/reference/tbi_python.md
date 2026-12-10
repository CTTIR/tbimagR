# Optional Python Packages

tbimagR runs completely in R. Some steps can optionally use Python
software instead, which is never required and is only called as a
separate process (no embedded Python). This table lists the Python
packages tbimagR connects to, and further packages that are relevant for
TBI image analysis in Python, with what they are for.

## Usage

``` r
tbi_python(check = FALSE, python = Sys.getenv("PYTHON_BIN", "python3"))
```

## Arguments

- check:

  Logical. Test which packages can be imported (starts Python once per
  package). Default `FALSE`.

- python:

  Character. Python executable.

## Value

Tibble with `package` (pip name), `module` (import name), `purpose`,
`tbimagR` (the tbimagR functions that use it, or `"reference only"`),
`r_alternative` (what does the job in R), `url` and, with
`check = TRUE`, `installed`.

## Details

Python is found through the `PYTHON_BIN` environment variable (default
`python3`), e.g. a virtual environment:
`Sys.setenv(PYTHON_BIN = "~/venvs/tbi/bin/python")`. Command-line tools
installed with pip (`TotalSegmentator`, `blast-ct`) are found on the
`PATH`.

## See also

[`tbi_tools()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md),
[`check_registration_tools()`](https://cttir.github.io/tbimagR/dev/reference/check_registration_tools.md)

## Examples

``` r
tbi_python()[, c("package", "tbimagR", "r_alternative")]
#> # A tibble: 11 × 3
#>    package          tbimagR                                        r_alternative
#>    <chr>            <chr>                                          <chr>        
#>  1 pydicom          "extract_dicom_metadata(engine = \"pydicom\")… read_dicom_h…
#>  2 antspyx          "register_images(method = \"antspy\"), antspy… register_ima…
#>  3 TotalSegmentator "totalseg_bleed(), totalseg_brain(), totalseg… ct_brain_mas…
#>  4 blast-ct         "blastct_segment()"                            manual masks…
#>  5 nibabel          "reference only"                               read_image()…
#>  6 SimpleITK        "reference only"                               register_ima…
#>  7 dicom2nifti      "reference only"                               convert_dcm2…
#>  8 HD-BET           "reference only"                               synthstrip_b…
#>  9 nnunetv2         "reference only"                               none (train …
#> 10 monai            "reference only"                               none         
#> 11 torchio          "reference only"                               none         
```
