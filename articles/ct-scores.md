# CT Scores in TBI

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and
will resolve after publication.

``` r

library(tbimagR)
```

The CT classifications most frequently used in TBI research are
implemented in tbimagR. Each function takes vectors (or a data frame
with `data =`) and returns one score per row.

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
#>   <chr>     <fct>        <int>    <int>          <int>     <dbl>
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

## Read the findings beside the resulting scores

Marshall classes are nominal categories, not an ordered severity scale.
The following table-shaped figure keeps each score’s own definition and
range; colours identify columns rather than implying comparability
across scores.

``` r

scored <- score_all(reader)
shown <- scored[, c("pat_id", "midline_shift_mm", "mass_ml", "marshall", "rotterdam", "helsinki")]
shown$pat_id <- sub("marshall", "Case ", shown$pat_id)
long <- do.call(rbind, lapply(names(shown)[-1], function(item) {
  data.frame(case = shown$pat_id, item = item, value = as.character(shown[[item]]))
}))
long$item <- factor(long$item, levels=names(shown)[-1],
                    labels=c("Shift (mm)","Mass (mL)","Marshall","Rotterdam","Helsinki"))
ggplot2::ggplot(long, ggplot2::aes(item, case)) +
  ggplot2::geom_tile(fill="#EDF4F8", colour="white", linewidth=2) +
  ggplot2::geom_text(ggplot2::aes(label=value), colour="#17374D", size=4.5) +
  ggplot2::labs(x=NULL,y=NULL,title="Recorded inputs and computed classifications") +
  theme_tbi() + ggplot2::theme(panel.grid=ggplot2::element_blank())
```

![Recorded phantom findings and computed scores shown side by side for
three cases; Marshall classes remain nominal and are not mapped to a
severity gradient.](ct-scores_files/figure-html/score-matrix-1.png)

## Single scores

``` r

score_marshall(midline_shift_mm = c(0, 3, 8), cisterns = "present",
               mass_ml = c(0, 10, 40), evacuated = c(FALSE, FALSE, TRUE),
               any_pathology = c(FALSE, TRUE, TRUE))
#> [1] I  II V 
#> Levels: I II III IV V VI
score_rotterdam(cisterns = c("present", "compressed", "absent"),
                midline_shift_mm = c(0, 6, 12),
                edh = c(FALSE, TRUE, FALSE),
                ivh_or_tsah = c(FALSE, TRUE, TRUE))
#> [1] 2 4 6
```

## Reader agreement

When two or more readers score the same scans,
[`reader_agreement()`](https://cttir.github.io/tbimagR/reference/reader_agreement.md)
gives weighted kappa (quadratic weights) for explicitly ordered items,
unweighted kappa for nominal classifications, and ICC(2,1) for numeric
measurements. Missing items are excluded per estimate and reported in
`n_excluded`; duplicate patient/session/reader rows are rejected:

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
#> # A tibble: 1 × 9
#>   item     method    estimate n_subjects n_readers n_total n_excluded n_unpaired
#>   <chr>    <chr>        <dbl>      <int>     <int>   <int>      <int>      <int>
#> 1 cisterns kappa_we…    0.643          5         2       5          0          0
#> # ℹ 1 more variable: n_missing <int>
reader_agreement(reads, "midline_shift_mm", "icc")
#> # A tibble: 1 × 9
#>   item        method estimate n_subjects n_readers n_total n_excluded n_unpaired
#>   <chr>       <chr>     <dbl>      <int>     <int>   <int>      <int>      <int>
#> 1 midline_sh… icc       0.963          5         2       5          0          0
#> # ℹ 1 more variable: n_missing <int>
```

Record who read the scans (`reader_id`, `read_type`): central and local
readings can differ.
