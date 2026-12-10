# Classify the TBI Phase from the Time Since Trauma

Assigns each scan to a phase of traumatic brain injury (TBI) from the
hours between injury and imaging:

- less than 6 hours: hyperacute

- 6 hours to 7 days: acute

- 7 to 90 days: subacute

- more than 90 days: chronic

## Usage

``` r
classify_phase(hours, breaks_hours = c(6, 168, 2160))
```

## Arguments

- hours:

  Numeric vector. Hours since trauma. Negative values (an imaging time
  before the trauma) give `NA` with a warning.

- breaks_hours:

  Numeric vector of length 3, increasing. The lower limits, in hours, of
  the acute, subacute and chronic phases. Default `c(6, 168, 2160)` (6
  hours, 7 days, 90 days).

## Value

Ordered factor with 4 levels: hyperacute \< acute \< subacute \<
chronic.

## Details

These are the defaults of `tbimagR`, chosen to separate the admission CT
(often within hours), the early follow-up CT, the subacute MRI and the
chronic follow-up MRI. They are not a consensus definition; change them
with `breaks_hours`. Each phase starts at its lower limit, so a scan at
exactly 6 hours is "acute".

## See also

[`phase_from_days()`](https://cttir.github.io/tbimagR/dev/reference/phase_from_days.md)
when only the dates are known.

## Examples

``` r
classify_phase(c(2, 30, 24 * 20, 24 * 200))
#> [1] hyperacute acute      subacute   chronic   
#> Levels: hyperacute < acute < subacute < chronic

# Another definition of the subacute phase
classify_phase(24 * 20, breaks_hours = c(6, 72, 2160))
#> [1] subacute
#> Levels: hyperacute < acute < subacute < chronic
```
