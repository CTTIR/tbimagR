# Example Head CT Phantoms

`tbimagR` ships four synthetic head CTs for teaching and examples. Each
is a real elderly head CT atlas (the CC0 MIPLAB NCCT atlas of Rajashekar
et al. 2020) with synthetic skull, scalp and lesions of known size, on a
2 x 2 x 4 mm grid. No patient data is included.

## Usage

``` r
tbi_example(
  name = c("ct_marshall2", "ct_marshall2_followup", "ct_marshall4", "ct_marshall6"),
  what = c("image", "mask")
)

tbi_example_truth(
  table = c("volumes", "landmarks", "reader", "scores", "movement")
)
```

## Arguments

- name:

  Character. Phantom name: `"ct_marshall2"`, `"ct_marshall2_followup"`,
  `"ct_marshall4"` or `"ct_marshall6"`.

- what:

  Character. `"image"` (the CT in HU) or `"mask"` (the lesion label map,
  see
  [`tbi_labels()`](https://cttir.github.io/tbimagR/dev/reference/tbi_labels.md)).

- table:

  Character. `"volumes"`, `"landmarks"`, `"reader"`, `"scores"` or
  `"movement"` (the head movement of the follow-up phantom).

## Value

`tbi_example()`: path to a NIfTI file. `tbi_example_truth()`: a tibble.

## Details

|  |  |  |
|----|----|----|
| Name | Findings | Marshall class |
| `ct_marshall2` | right frontal contusion with oedema; no shift | II |
| `ct_marshall4` | left acute subdural haematoma under 25 mL; 7 mm midline shift | IV |
| `ct_marshall6` | right epidural haematoma over 25 mL; intraventricular blood; 6 mm shift | VI |
| `ct_marshall2_followup` | follow-up of `ct_marshall2`: the contusion has grown, the head lies differently | II |

The follow-up phantom is for registration and progression exercises: its
head was moved by a known rigid transform
(`tbi_example_truth("movement")`), so
[`register_longitudinal()`](https://cttir.github.io/tbimagR/dev/reference/register_longitudinal.md)
has to undo that movement before the masks can be compared voxel by
voxel.

`tbi_example_truth()` gives the ground truth: lesion volumes, landmarks,
a reader table as a radiologist would fill it in, and the expected
scores. The scripts that build the phantoms are in the package source
(`data-raw/make_ct_phantom.R`).

## References

Rajashekar D, Wilms M, MacDonald ME, et al. (2020). High-resolution
T2-FLAIR and non-contrast CT brain atlas of the elderly. *Scientific
Data* 7:56.
[doi:10.1038/s41597-020-0379-9](https://doi.org/10.1038/s41597-020-0379-9)

## Examples

``` r
ct <- tbi_example("ct_marshall6")
read_image(ct)
#> <tbi_image> 96 x 114 x 48 voxels of 2 x 2 x 4 mm; values -1000 to 903
#> File:
#> /home/runner/work/_temp/Library/tbimagR/extdata/phantom/ct_marshall6.nii.gz
tbi_example_truth("reader")
#> # A tibble: 3 × 19
#>   pat_id session reader_id read_type cisterns midline_shift_mm edh   sdh   ich  
#>   <chr>  <chr>   <chr>     <chr>     <chr>               <dbl> <lgl> <lgl> <lgl>
#> 1 marsh… ses-01  R1        central   present                 0 FALSE FALSE TRUE 
#> 2 marsh… ses-01  R1        central   compres…                7 FALSE TRUE  FALSE
#> 3 marsh… ses-01  R1        central   compres…                6 TRUE  FALSE FALSE
#> # ℹ 10 more variables: ivh <lgl>, tsah <lgl>, evacuated <lgl>,
#> #   any_pathology <lgl>, convexity_sah_mm <dbl>, basal_sah_mm <dbl>, dai <lgl>,
#> #   bilateral_sdh <lgl>, mass_ml <dbl>, notes <chr>
tbi_example_truth("scores")
#> # A tibble: 3 × 7
#>   pat_id    session marshall rotterdam helsinki stockholm_tsah stockholm
#>   <chr>     <chr>   <chr>        <dbl>    <dbl>          <dbl>     <dbl>
#> 1 marshall2 ses-01  II               2        2              0       1  
#> 2 marshall4 ses-01  IV               4        3              0       1.7
#> 3 marshall6 ses-01  VI               4        3              2       1.6
```
