# Measuring Haematoma Volume

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

``` r

library(tbimagR)
mask <- read_image(tbi_example("ct_marshall6", "mask"))
```

## Voxel counting

With a segmentation, the volume of a lesion is the number of its voxels
times the voxel volume.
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

For an ellipsoid, ABC/2 without the slice weights gives the true volume.
With the weights, a smooth ellipsoid gives about two thirds of it, since
its end slices are small. This is a property of the rule, not an error
in the code. In teaching, comparing `voxel_ml` and `abc2_ml` makes this
point, and shows how irregular shapes (e.g. subdural haematomas) break
the ellipsoid assumption.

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
#> [1]  TRUE FALSE  TRUE FALSE
#> attr(,"definition")
#> [1] "relative increase >= 30% or absolute increase >= 5 mL"
```

Report the definition with the results; it is stored as the attribute
`definition`.
