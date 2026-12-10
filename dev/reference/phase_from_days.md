# Classify the TBI Phase When Only the Dates Are Known

With dates but no times, a scan on the day of injury (day 0) can be
hyperacute or acute. Such scans get `NA` with a message instead of a
guess. Days 1 and later are classified as `classify_phase(days * 24)`.

## Usage

``` r
phase_from_days(days, breaks_hours = c(6, 168, 2160))
```

## Arguments

- days:

  Numeric vector. Whole days between the trauma date and the study date.

- breaks_hours:

  Numeric vector of length 3, increasing. The lower limits, in hours, of
  the acute, subacute and chronic phases. Default `c(6, 168, 2160)` (6
  hours, 7 days, 90 days).

## Value

Ordered factor, as for
[`classify_phase()`](https://cttir.github.io/tbimagR/dev/reference/classify_phase.md).

## Examples

``` r
phase_from_days(c(0, 1, 30, 200))
#> ℹ 1 scan on the day of injury: the phase is NA because the time of day is
#>   needed to tell hyperacute from acute.
#> [1] <NA>     acute    subacute chronic 
#> Levels: hyperacute < acute < subacute < chronic
```
