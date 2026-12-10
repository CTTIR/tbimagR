# Ventricular Indices

Linear indices of ventricular size, used to screen for post-traumatic
ventriculomegaly and hydrocephalus.

## Usage

``` r
compute_evans_index(frontal_horn_mm, inner_skull_mm)

compute_bicaudate_index(intercaudate_mm, width_mm)
```

## Arguments

- frontal_horn_mm:

  Numeric. Maximal width of the frontal horns (mm).

- inner_skull_mm:

  Numeric. Maximal internal skull diameter (mm).

- intercaudate_mm:

  Numeric. Minimal intercaudate distance (mm).

- width_mm:

  Numeric. Distance between the outer tables of the skull at that level
  (mm).

## Value

Numeric vector of ratios (`NA` where the denominator is not positive).

## Details

- **Evans index**: maximal width of the frontal horns divided by the
  maximal internal diameter of the skull on the same axial slice (Evans
  1942). Values above 0.3 are usually taken as ventriculomegaly.

- **Bicaudate index**: minimal distance between the caudate nuclei
  divided by the distance between the outer tables of the skull at the
  same level (Barr et al. 1978). Interpret it with age-specific
  reference values.

## References

Barr AN, Heinze WJ, Dobben GD, Valvassori GE, Sugar O (1978). Bicaudate
index in computerized tomography of Huntington disease and cerebral
atrophy. *Neurology* 28(11):1196.
[doi:10.1212/WNL.28.11.1196](https://doi.org/10.1212/WNL.28.11.1196)

Evans WA (1942). An encephalographic ratio for estimating ventricular
enlargement and cerebral atrophy. *Archives of Neurology and Psychiatry*
47(6):931–937.
[doi:10.1001/archneurpsyc.1942.02290060069004](https://doi.org/10.1001/archneurpsyc.1942.02290060069004)

## Examples

``` r
compute_evans_index(frontal_horn_mm = 38, inner_skull_mm = 125)
#> [1] 0.304
compute_bicaudate_index(intercaudate_mm = 15, width_mm = 120)
#> [1] 0.125
```
