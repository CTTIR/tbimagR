# Midline Shift from Landmarks

Computes the midline shift as the perpendicular distance of the septum
pellucidum from the ideal midline, on the axial slice at the level of
the foramen of Monro. The ideal midline is the line through the anterior
and posterior attachments of the falx cerebri (or the midpoints of the
inner table in front and behind). It is the same quantity as the A/2 - B
measurement of the Brain Trauma Foundation guidelines used in CENTER-TBI
(Meeuws et al. 2020); the NINDS TBI Common Data Elements (Duhaime et al.
2010) record it in mm with its direction. A shift of more than 5 mm
counts in the Marshall and Rotterdam scores.

## Usage

``` r
compute_midline_shift(
  anterior,
  posterior,
  septum,
  img = NULL,
  space = c("world", "voxel")
)
```

## Arguments

- anterior, posterior, septum:

  Numeric vector of length 3 or a matrix with 3 columns (one row per
  measurement): the anterior and posterior midline points and the septum
  pellucidum.

- img:

  A `tbi_image` (or a NIfTI path). Needed when `space = "voxel"`.

- space:

  Character. `"world"` (mm, the default) or `"voxel"` (1-based voxel
  indices of `img`).

## Value

Numeric vector, the signed shift in mm: positive when the septum lies to
the patient's right of the ideal midline, negative to the left. Use
[`abs()`](https://rdrr.io/r/base/MathFun.html) for the Marshall and
Rotterdam thresholds.

## Details

Points are taken in world coordinates (mm, RAS) or in voxel indices of
`img`. The distance is measured in the axial (x-y) plane, so points
marked on slightly different slices do not distort it.

## References

Duhaime AC, Gean AD, Haacke EM, et al. (2010). Common data elements in
radiologic imaging of traumatic brain injury. *Archives of Physical
Medicine and Rehabilitation* 91(11):1661–1666.
[doi:10.1016/j.apmr.2010.07.238](https://doi.org/10.1016/j.apmr.2010.07.238)

Meeuws S, Yue JK, Huijben JA, et al. (2020). Common data elements:
critical assessment of harmonization between current multi-center
traumatic brain injury studies. *Journal of Neurotrauma*
37(11):1283–1290.
[doi:10.1089/neu.2019.6867](https://doi.org/10.1089/neu.2019.6867)

## See also

[`midline_shift_from_landmarks()`](https://cttir.github.io/tbimagR/dev/reference/landmarks_template.md)
for a landmark table.

## Examples

``` r
compute_midline_shift(anterior = c(0, 90, 10), posterior = c(0, -100, 10),
                      septum = c(-7, 5, 12))
#> [1] -7
```
