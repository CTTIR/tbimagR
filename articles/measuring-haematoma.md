# Measuring Haematoma Volume

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and
will resolve after publication.

``` r

library(tbimagR)
mask <- read_image(tbi_example("ct_marshall6", "mask"))
```

## Voxel counting

Following segmentation, lesion volume is calculated by multiplying the
number of voxels assigned to the lesion by the volume of a single voxel.
[`lesion_volumes()`](https://cttir.github.io/tbimagR/reference/lesion_volumes.md)
does this for each label, and also counts the connected parts of each
lesion:

``` r

lesion_volumes(mask)
#> # A tibble: 6 × 6
#>   label name   n_voxels volume_ml n_components largest_ml
#>   <int> <chr>     <int>     <dbl>        <int>      <dbl>
#> 1     1 EDH        2440     39.0             1      39.0 
#> 2     2 SDH           0      0               0       0   
#> 3     3 IPH           0      0               0       0   
#> 4     4 IVH         158      2.53            2       2.14
#> 5     5 SAH           0      0               0       0   
#> 6     6 oedema        0      0               0       0
```

The labels follow
[`tbi_labels()`](https://cttir.github.io/tbimagR/reference/tbi_labels.md);
BLAST-CT output uses its own scheme, `tbi_labels("blastct")`.

## ABC/2

At the bedside, haematoma volume is estimated with the ABC/2 rule
(Kothari et al. 1996): A is the largest diameter on the slice with the
largest haemorrhage area, B the largest diameter perpendicular to A, and
C the number of slices with haemorrhage times the slice thickness, each
in cm. In the original method each slice counts 1 if its haemorrhage
area is at least 75 % of the largest one, 0.5 if it is 25-75 % and 0
below 25 %.

``` r

abc2_from_mask(mask, label = 1)
#> # A tibble: 1 × 7
#>   label  a_cm  b_cm  c_cm n_slices abc2_ml voxel_ml
#>   <int> <dbl> <dbl> <dbl>    <int>   <dbl>    <dbl>
#> 1     1  6.71  2.18   4.4       16    32.2     39.0
abc2_from_mask(mask, label = 1, weights = FALSE)
#> # A tibble: 1 × 7
#>   label  a_cm  b_cm  c_cm n_slices abc2_ml voxel_ml
#>   <int> <dbl> <dbl> <dbl>    <int>   <dbl>    <dbl>
#> 1     1  6.71  2.18   6.4       16    46.8     39.0
```

For an ellipsoid, ABC/2 without the slice weights comes close to the
true volume (about 5 % below it, since 1/2 stands in for pi/6). With the
weights, a smooth ellipsoid gives about two thirds of it, since its end
slices are small. This is a property of the rule, not an error in the
code. In teaching, comparing `voxel_ml` and `abc2_ml` makes this point,
and shows how irregular shapes (e.g. subdural haematomas) break the
ellipsoid assumption.

``` r

plot_abc2(tbi_example("ct_marshall6"), mask, label = 1)
```

![Epidural mask with the maximum A diameter in yellow and perpendicular
B extent in blue; the caption compares weighted ABC/2 with source voxel
volume.](measuring-haematoma_files/figure-html/abc-calipers-1.png)

``` r

area <- apply(mask$data == 1, 3, sum)
slices <- data.frame(slice = seq_along(area), relative_area = area / max(area),
                     weight = ifelse(area / max(area) >= .75, 1,
                                     ifelse(area / max(area) >= .25, .5, 0)))
ggplot2::ggplot(slices, ggplot2::aes(slice, relative_area, fill = factor(weight))) +
  ggplot2::geom_col() + ggplot2::geom_hline(yintercept = c(.25, .75), linetype = "dashed") +
  ggplot2::scale_fill_manual(values = c("0"="#CBD5E1", "0.5"="#56B4E9", "1"="#0072B2"), name="Slice weight") +
  ggplot2::labs(x="Axial slice", y="Area / maximum area", title="How each slice contributes to C") + theme_tbi()
```

![Each axial slice contributes zero, half or one slice to C according to
its area relative to the largest lesion
slice.](measuring-haematoma_files/figure-html/slice-weights-1.png)

## Thickness of an extra-axial haematoma

For epidural and subdural haematomas, the maximal thickness
perpendicular to the skull is the usual measure:

``` r

lesion_thickness(mask, label = 1)
#> [1] 18
```

## Progression

Contusions often grow in the first days. There is no single definition
of progression, so
[`contusion_progression()`](https://cttir.github.io/tbimagR/reference/contusion_progression.md)
needs one:

``` r

v1 <- c(4, 10, 0, 22)
v2 <- c(6, 11, 3, 22)
contusion_progression(v1, v2, definition = "pct30")
#> [1]  TRUE FALSE  TRUE FALSE
#> attr(,"definition")
#> [1] "increase of at least 30% of the first volume"
contusion_progression(v1, v2, definition = list(relative = 0.3,
                                                 absolute = 5,
                                                 rule = "either"))
#> [1]  TRUE FALSE FALSE FALSE
#> attr(,"definition")
#> [1] "relative increase >= 30% or absolute increase >= 5 mL"
```

Report the definition with the results; it is stored as the attribute
`definition`. Presets cover the definitions used most often, among them
the haematoma expansion definitions compared by Dowlatshahi et
al. (2011); `strict = TRUE` in a list turns “at least” into “more than”:

``` r

contusion_progression(v1, v2, definition = "pct33_or_6ml")
#> [1]  TRUE FALSE FALSE FALSE
#> attr(,"definition")
#> [1] "increase of at least 33% or at least 6 mL"
contusion_progression(v1, v2, definition = list(relative = 0.3, strict = TRUE))
#> [1]  TRUE FALSE  TRUE FALSE
#> attr(,"definition")
#> [1] "relative increase > 30%"
```

## Comparing two segmentations

When a tool’s segmentation is compared with a reader’s, or two readers
with each other, Dice alone is not enough: it hides boundary errors on
large lesions and is unstable on small ones.
[`segmentation_agreement()`](https://cttir.github.io/tbimagR/reference/segmentation_agreement.md)
pairs it with boundary distances (HD95, average surface distance), the
normalised surface Dice at a tolerance in mm, and the volume difference,
as motivated by Metrics Reloaded (Maier-Hein et al. 2024). The boundary
implementation uses unweighted surface-voxel centres, not area-weighted
surfels. Use `max_points = Inf` for all boundary points and inspect
`surface_approximate` when subsampling is enabled.

Here a second “reader” outlines the epidural haematoma of the phantom 2
voxels further to the patient’s right (into the inner table) and misses
its smallest slice:

``` r

reader_a <- mask
reader_b <- mask
edh <- reader_a$data == 1
shifted <- array(FALSE, dim(edh))
shifted[3:dim(edh)[1], , ] <- edh[1:(dim(edh)[1] - 2), , ]
last <- max(which(apply(edh, 3, any)))
shifted[, , last] <- FALSE
reader_b$data[edh] <- 0L
reader_b$data[shifted] <- 1L
segmentation_agreement(reader_a, reader_b, label = 1)
#> # A tibble: 1 × 17
#>    dice jaccard volume_a_ml volume_b_ml volume_diff_ml volume_diff_pct hd95_mm
#>   <dbl>   <dbl>       <dbl>       <dbl>          <dbl>           <dbl>   <dbl>
#> 1 0.666   0.499        39.0        39.0         -0.064          -0.164       4
#> # ℹ 10 more variables: hd_mm <dbl>, assd_mm <dbl>, nsd <dbl>,
#> #   tolerance_mm <dbl>, surface_method <chr>, surface_approximate <lgl>,
#> #   surface_points_a <int>, surface_points_b <int>, surface_total_a <int>,
#> #   surface_total_b <int>
```

The normalised surface Dice depends on the tolerance; plotting it over a
range of tolerances shows at what scale the two outlines agree:

``` r

tol <- c(0, 0.5, 1, 1.5, 2, 3, 4, 6)
curve <- do.call(rbind, lapply(tol, function(t) {
  segmentation_agreement(reader_a, reader_b, label = 1, tolerance_mm = t)
}))
ggplot2::ggplot(curve, ggplot2::aes(tolerance_mm, nsd)) +
  ggplot2::geom_line(colour = "#7A1F3D", linewidth = 1) +
  ggplot2::geom_point(colour = "#7A1F3D", size = 2.5) +
  ggplot2::geom_hline(yintercept = curve$dice[1], linetype = "dashed",
                      colour = "grey50") +
  ggplot2::annotate("text", x = 5.8, y = curve$dice[1] + 0.04,
                    label = "Dice", colour = "grey40", hjust = 1) +
  ggplot2::scale_y_continuous(limits = c(0, 1)) +
  ggplot2::labs(x = "Tolerance (mm)", y = "Normalised surface Dice",
                title = "Surface agreement of two readers") +
  ggplot2::theme_minimal(base_size = 12)
```

![Surface-voxel agreement increases with distance tolerance; the dashed
line shows Dice overlap for the same two synthetic
outlines.](measuring-haematoma_files/figure-html/agreement-curve-1.png)

The spatial differences between the outlines are displayed with
[`lesion_change_map()`](https://cttir.github.io/tbimagR/reference/lesion_change_map.md).
In this comparison, “resolved” denotes reader A only and “new” reader B
only:

``` r

diff_map <- lesion_change_map(reader_a, reader_b, label = 1)
plot_slice(tbi_example("ct_marshall6"), diff_map$map,
           labels = diff_map$labels, window = "subdural", alpha = 0.7)
```

![Stable, reader-A-only and reader-B-only regions show where two
outlines differ on the same CT
grid.](measuring-haematoma_files/figure-html/agreement-map-1.png)
