# Reader Scores: Template, Validation and All CT Scores at Once

Most CT scores in TBI are read by a radiologist. `tbimagR` keeps these
readings in a table with one row per patient, session and reader:

## Usage

``` r
reader_template()

validate_reader_scores(df, strict = TRUE)

score_all(df)
```

## Arguments

- df:

  Data frame of reader scores.

- strict:

  Logical. Stop on problems (`TRUE`, the default) or warn.

## Value

`reader_template()`: empty tibble. `validate_reader_scores()`: `df` as a
tibble, invisibly. `score_all()`: `df` with the columns `marshall`,
`rotterdam`, `helsinki`, `stockholm_tsah` and `stockholm` added.

## Details

|  |  |
|----|----|
| Column | Content |
| `pat_id`, `session` | identifiers |
| `reader_id`, `read_type` | who read it; `"central"`, `"local"` or `"automated"` |
| `cisterns` | basal cisterns `"present"`, `"compressed"` or `"absent"` |
| `suprasellar` | optional: suprasellar cistern for the Helsinki score (same levels); if absent, `cisterns` is used |
| `midline_shift_mm` | midline shift in mm (magnitude) |
| `edh`, `sdh`, `ich`, `ivh`, `tsah` | lesion types present (`TRUE`/`FALSE`) |
| `mass_ml` | volume of the largest high- or mixed-density lesion (mL) |
| `evacuated` | a mass lesion was surgically evacuated |
| `any_pathology` | any acute intracranial finding |
| `convexity_sah_mm`, `basal_sah_mm` | thickness of tSAH over the convexity and in the basal cisterns (mm; 0 if none) |
| `dai` | signs of diffuse axonal injury in basal ganglia, splenium or brainstem (Stockholm score) |
| `bilateral_sdh` | subdural haematomas on both sides |
| `notes` | free text |

Storing `reader_id` and `read_type` matters: agreement between local and
central readers in CENTER-TBI differed between findings (Vande Vyvere et
al. 2019), so results should say who read the scans.

- `reader_template()` returns an empty table with these columns (also in
  `inst/templates/reader_scores.csv`).

- `validate_reader_scores()` checks columns, levels and ranges.

- `score_all()` adds the Marshall, Rotterdam, Helsinki and Stockholm
  scores computed from each row.

## References

Vande Vyvere T, Wilms G, Claes L, et al. (2019). Central versus local
radiological reading of acute computed tomography characteristics in
multi-center traumatic brain injury research. *Journal of Neurotrauma*
36(7):1080–1092.
[doi:10.1089/neu.2018.6061](https://doi.org/10.1089/neu.2018.6061)

## Examples

``` r
reader <- tbi_example_truth("reader")
validate_reader_scores(reader)
score_all(reader)[, c("pat_id", "marshall", "rotterdam", "helsinki",
                      "stockholm")]
#> # A tibble: 3 × 5
#>   pat_id    marshall rotterdam helsinki stockholm
#>   <chr>     <ord>        <int>    <int>     <dbl>
#> 1 marshall2 II               2        2       1  
#> 2 marshall4 IV               4        3       1.7
#> 3 marshall6 VI               4        3       1.6
```
