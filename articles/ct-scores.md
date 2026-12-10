# CT Scores in TBI

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

``` r

library(tbimagR)
```

tbimagR computes the CT classifications most used in TBI research. Each
function takes vectors (or a data frame with `data =`) and returns one
score per row.

| Score | Function | Range | Main items |
|----|----|----|----|
| Marshall | [`score_marshall()`](https://cttir.github.io/tbimagR/reference/score_marshall.md) | I-VI | cisterns, midline shift, mass lesion \> 25 mL, evacuation |
| Rotterdam | [`score_rotterdam()`](https://cttir.github.io/tbimagR/reference/score_rotterdam.md) | 1-6 | cisterns, shift \> 5 mm, EDH (protective), IVH or tSAH |
| Helsinki | [`score_helsinki()`](https://cttir.github.io/tbimagR/reference/score_helsinki.md) | -3 to 14 | lesion type, size \> 25 mL, IVH, cisterns |
| Stockholm | [`score_stockholm()`](https://cttir.github.io/tbimagR/reference/score_stockholm.md) | continuous | shift, tSAH score, EDH, DAI, bilateral SDH |
| Fisher | [`score_fisher()`](https://cttir.github.io/tbimagR/reference/score_fisher.md) | 1-4 | SAH thickness, IVH, ICH |
| Graeb | [`score_graeb()`](https://cttir.github.io/tbimagR/reference/score_graeb.md) | 0-12 (modified 0-32) | blood in each ventricle |

## From a reader table

``` r

reader <- tbi_example_truth("reader")
score_all(reader)[, c("pat_id", "marshall", "rotterdam", "helsinki",
                      "stockholm_tsah", "stockholm")]
#> # A tibble: 3 × 6
#>   pat_id    marshall rotterdam helsinki stockholm_tsah stockholm
#>   <chr>     <ord>        <int>    <int>          <int>     <dbl>
#> 1 marshall2 II               2        2              0       1  
#> 2 marshall4 IV               4        3              0       1.7
#> 3 marshall6 VI               4        3              2       1.6
```

The expected values, worked out by hand from the published definitions:

``` r

tbi_example_truth("scores")
#> # A tibble: 3 × 7
#>   pat_id    session marshall rotterdam helsinki stockholm_tsah stockholm
#>   <chr>     <chr>   <chr>        <dbl>    <dbl>          <dbl>     <dbl>
#> 1 marshall2 ses-01  II               2        2              0       1  
#> 2 marshall4 ses-01  IV               4        3              0       1.7
#> 3 marshall6 ses-01  VI               4        3              2       1.6
```

## Single scores

``` r

score_marshall(midline_shift_mm = c(0, 3, 8), cisterns = "present",
               mass_ml = c(0, 10, 40), evacuated = c(FALSE, FALSE, TRUE),
               any_pathology = c(FALSE, TRUE, TRUE))
#> [1] I  II V 
#> Levels: I < II < III < IV < V < VI
score_rotterdam(cisterns = c("present", "compressed", "absent"),
                midline_shift_mm = c(0, 6, 12),
                edh = c(FALSE, TRUE, FALSE),
                ivh_or_tsah = c(FALSE, TRUE, TRUE))
#> [1] 2 4 6
```

## Reader agreement

When two or more readers score the same scans,
[`reader_agreement()`](https://cttir.github.io/tbimagR/reference/reader_agreement.md)
gives the weighted kappa (quadratic weights) for ordinal items and
ICC(2,1) for numbers:

``` r

reads <- data.frame(
  pat_id = rep(c("A", "B", "C", "D", "E"), times = 2), session = "s1",
  reader_id = rep(c("R1", "R2"), each = 5),
  cisterns = c("present", "compressed", "absent", "present", "compressed",
               "present", "compressed", "compressed", "present", "absent"),
  midline_shift_mm = c(0, 6, 11, 2, 4, 0, 5, 12, 3, 6)
)
reader_agreement(reads, "cisterns", "kappa_weighted",
                 levels = c("present", "compressed", "absent"))
#> # A tibble: 1 × 5
#>   item     method         estimate n_subjects n_readers
#>   <chr>    <chr>             <dbl>      <int>     <int>
#> 1 cisterns kappa_weighted    0.643          5         2
reader_agreement(reads, "midline_shift_mm", "icc")
#> # A tibble: 1 × 5
#>   item             method estimate n_subjects n_readers
#>   <chr>            <chr>     <dbl>      <int>     <int>
#> 1 midline_shift_mm icc       0.963          5         2
```

Record who read the scans (`reader_id`, `read_type`): central and local
readings can differ.
