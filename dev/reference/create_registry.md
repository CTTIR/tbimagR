# Create an Imaging Registry from DICOM Metadata

Takes DICOM metadata (from
[`extract_dicom_metadata()`](https://cttir.github.io/tbimagR/dev/reference/extract_dicom_metadata.md))
and turns it into an imaging registry: one row per patient and session
with the time since trauma, the TBI phase and the scan number.

## Usage

``` r
create_registry(
  dicom_meta,
  trauma_dates,
  op_dates = NULL,
  output_csv = NULL,
  breaks_hours = c(6, 168, 2160)
)
```

## Arguments

- dicom_meta:

  Data frame or character path to DICOM metadata CSV.

- trauma_dates:

  Named vector: names = pat_id, values = trauma date or date and time
  (`Date`, `POSIXct`, or text such as `"2024-01-15"` or
  `"2024-01-15 14:30"`).

- op_dates:

  Named vector: names = pat_id, values = date of surgery (e.g.
  craniotomy or decompressive craniectomy). Optional.

- output_csv:

  Character. Path to save registry. Optional.

- breaks_hours:

  Numeric vector of length 3, increasing. The lower limits, in hours, of
  the acute, subacute and chronic phases. Default `c(6, 168, 2160)` (6
  hours, 7 days, 90 days).

## Value

Tibble with the metadata columns plus `trauma_date`, `days_post_trauma`,
`hours_post_trauma`, `phase` and `scan_number` (1 for the first scan of
a patient), and `op_date` and `days_post_op` when `op_dates` is given.

## Details

**Time since trauma.** In TBI the admission CT is often taken within
hours, so the phase depends on the time of day. When a trauma value
carries a time (e.g. `"2024-01-15 14:30"`) and the metadata has a
`study_time` column, `hours_post_trauma` is computed and the phase comes
from
[`classify_phase()`](https://cttir.github.io/tbimagR/dev/reference/classify_phase.md).
Otherwise `hours_post_trauma` is `NA` and the phase comes from the dates
alone with
[`phase_from_days()`](https://cttir.github.io/tbimagR/dev/reference/phase_from_days.md),
which leaves scans on the day of injury unclassified. Both times are
read as clock times without a time zone, so a change to or from summer
time between injury and scan shifts the result by one hour.

The DICOM modality code `"MR"` is recoded to the registry code `"MRT"`
used by
[`validate_registry()`](https://cttir.github.io/tbimagR/dev/reference/validate_registry.md)
and the plotting palettes; `"CT"` and `"CT+MRT"` are kept.

Trauma and surgery dates are matched to the patients by name, comparing
`pat_id` as text, so numeric patient IDs (e.g. folders named `1`, `2`,
...) get their own dates. A CSV is read with `pat_id` and `session` as
text.

## Examples

``` r
# Metadata as returned by extract_dicom_metadata() (synthetic values).
meta <- data.frame(
  pat_id = c("TBI001", "TBI001", "TBI001", "TBI002"),
  session = c("ses-01", "ses-02", "ses-03", "ses-01"),
  study_date = c("2024-01-15", "2024-01-16", "2024-04-20", "2024-02-25"),
  study_time = c("16:05:00", "09:30:00", "10:00:00", "08:00:00"),
  modality = c("CT", "CT", "MR", "CT"),
  series_description = c("CT head", "CT head", "T1w MPRAGE", "CT head")
)
trauma <- c(TBI001 = "2024-01-15 14:30", TBI002 = "2024-02-24")
create_registry(meta, trauma)
#> ℹ 1 scan on the day of injury: the phase is NA because the time of day is
#>   needed to tell hyperacute from acute.
#> # A tibble: 4 × 11
#>   pat_id session study_date study_time modality series_description trauma_date
#>   <chr>  <chr>   <date>     <chr>      <chr>    <chr>              <date>     
#> 1 TBI001 ses-01  2024-01-15 16:05:00   CT       CT head            2024-01-15 
#> 2 TBI001 ses-02  2024-01-16 09:30:00   CT       CT head            2024-01-15 
#> 3 TBI001 ses-03  2024-04-20 10:00:00   MRT      T1w MPRAGE         2024-01-15 
#> 4 TBI002 ses-01  2024-02-25 08:00:00   CT       CT head            2024-02-24 
#> # ℹ 4 more variables: days_post_trauma <int>, hours_post_trauma <dbl>,
#> #   phase <ord>, scan_number <int>
```
