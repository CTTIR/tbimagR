# Midline Shift and Ventricular Indices

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and
will resolve after publication.

``` r

library(tbimagR)
```

## Midline shift from three landmarks

Midline shift is measured as the distance of the septum pellucidum from
the ideal midline, defined by the anterior and posterior attachments of
the falx. With three points in world coordinates (mm) it is computed in
the axial plane; the sign tells the direction (positive: towards the
patient’s right).

``` r

compute_midline_shift(anterior = c(0, 61, 12), posterior = c(0, -99, 12),
                      septum = c(-6, -13, 12))
#> [1] -6
```

## From a landmark table

Landmarks are collected in a table, one row per point. The phantoms come
with theirs:

``` r

lm <- tbi_example_truth("landmarks")
lm
#> # A tibble: 9 × 7
#>   pat_id    session landmark              x     y     z space
#>   <chr>     <chr>   <chr>             <dbl> <dbl> <dbl> <chr>
#> 1 marshall2 ses-01  midline_anterior      0  61    12.2 world
#> 2 marshall2 ses-01  midline_posterior     0 -99    12.2 world
#> 3 marshall2 ses-01  septum_pellucidum     0 -13.3  12.2 world
#> 4 marshall4 ses-01  midline_anterior      0  61    12.2 world
#> 5 marshall4 ses-01  midline_posterior     0 -99    12.2 world
#> 6 marshall4 ses-01  septum_pellucidum     7 -13.3  12.2 world
#> 7 marshall6 ses-01  midline_anterior      0  61    12.2 world
#> 8 marshall6 ses-01  midline_posterior     0 -99    12.2 world
#> 9 marshall6 ses-01  septum_pellucidum    -6 -13.3  12.2 world
midline_shift_from_landmarks(lm)
#> # A tibble: 3 × 3
#>   pat_id    session midline_shift_mm
#>   <chr>     <chr>              <dbl>
#> 1 marshall2 ses-01                 0
#> 2 marshall4 ses-01                 7
#> 3 marshall6 ses-01                -6
```

[`landmarks_template()`](https://cttir.github.io/tbimagR/reference/landmarks_template.md)
gives an empty table to fill in, for example from coordinates read in a
viewer such as ITK-SNAP or 3D Slicer.

``` r

case <- subset(lm, pat_id == "marshall4")
xyz <- function(name) as.numeric(case[case$landmark == name, c("x", "y", "z")])
plot_midline(tbi_example("ct_marshall4"), xyz("midline_anterior"),
              xyz("midline_posterior"), xyz("septum_pellucidum"),
              mask = tbi_example("ct_marshall4", "mask"))
```

![Known phantom landmarks overlaid on the CT: the ideal midline and
perpendicular septum displacement are shown with the signed
result.](midline-shift_files/figure-html/unnamed-chunk-5-1.png)

The blue dashed line is the recorded ideal midline. Yellow points
identify the three supplied landmarks; the solid yellow segment is the
perpendicular displacement. These are known teaching landmarks, not
automatically detected anatomy. The caption reports the signed
world-coordinate result. This overlay requires axis-aligned images;
oblique acquisitions need explicit reslicing.

## Ventricular indices

The Evans index (largest width of the frontal horns divided by the
largest inner skull width) and the bicaudate index are measured on one
axial slice:

``` r

compute_evans_index(frontal_horn_mm = 38, inner_skull_mm = 128)
#> [1] 0.296875
compute_bicaudate_index(intercaudate_mm = 18, width_mm = 120)
#> [1] 0.15
```
