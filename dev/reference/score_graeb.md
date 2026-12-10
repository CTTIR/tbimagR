# Graeb and Modified Graeb Scores for Intraventricular Haemorrhage

Semi-quantitative scores of intraventricular haemorrhage (IVH) on CT.

## Usage

``` r
score_graeb(..., version = c("original", "modified"), data = NULL)
```

## Arguments

- ...:

  Compartment scores (named numeric vectors, see Details).

- version:

  Character. `"original"` (default) or `"modified"`.

- data:

  Optional data frame with the compartment scores as columns.

## Value

Integer vector; `NA` if any compartment score is `NA`.

## Details

**Original Graeb score** (Graeb et al. 1982), range 0–12: each lateral
ventricle 0–4 (1 trace, 2 less than half filled, 3 more than half
filled, 4 filled and expanded); third and fourth ventricle 0–2 each (1
blood present, 2 filled and expanded). Give `lateral_left`,
`lateral_right`, `third` and `fourth`.

**Modified Graeb score** (Morgan et al. 2013), range 0–32: lateral
ventricles 0–4 each, occipital horns 0–2 each, temporal horns 0–2 each,
third and fourth ventricle 0–4 each, plus 1 for each of these eight
compartments that is expanded by clot. Give `lateral_left`,
`lateral_right`, `occipital_left`, `occipital_right`, `temporal_left`,
`temporal_right`, `third`, `fourth` and `expanded` (the number of
expanded compartments, 0–8).

## References

Graeb DA, Robertson WD, Lapointe JS, Nugent RA, Harrison PB (1982).
Computed tomographic diagnosis of intraventricular hemorrhage: etiology
and prognosis. *Radiology* 143(1):91–96.
[doi:10.1148/radiology.143.1.6977795](https://doi.org/10.1148/radiology.143.1.6977795)

Morgan TC, Dawson J, Spengler D, et al. (2013). The modified Graeb
score: an enhanced tool for intraventricular hemorrhage measurement and
prediction of functional outcome. *Stroke* 44(3):635–641.
[doi:10.1161/STROKEAHA.112.670653](https://doi.org/10.1161/STROKEAHA.112.670653)

## See also

Other CT scores:
[`score_fisher()`](https://cttir.github.io/tbimagR/dev/reference/score_fisher.md),
[`score_helsinki()`](https://cttir.github.io/tbimagR/dev/reference/score_helsinki.md),
[`score_marshall()`](https://cttir.github.io/tbimagR/dev/reference/score_marshall.md),
[`score_rotterdam()`](https://cttir.github.io/tbimagR/dev/reference/score_rotterdam.md),
[`score_stockholm()`](https://cttir.github.io/tbimagR/dev/reference/score_stockholm.md)

## Examples

``` r
score_graeb(lateral_left = 2, lateral_right = 1, third = 1, fourth = 0)
#> [1] 4
score_graeb(
  lateral_left = 4, lateral_right = 3, occipital_left = 2,
  occipital_right = 1, temporal_left = 0, temporal_right = 0,
  third = 2, fourth = 1, expanded = 1, version = "modified"
)
#> [1] 14
```
