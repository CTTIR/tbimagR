# Rotterdam CT Score

Computes the Rotterdam CT score (Maas et al. 2005), which predicts
6-month mortality after TBI:

## Usage

``` r
score_rotterdam(cisterns, midline_shift_mm, edh, ivh_or_tsah, data = NULL)
```

## Arguments

- cisterns:

  Character. Basal cisterns: `"present"` (normal), `"compressed"` or
  `"absent"`.

- midline_shift_mm:

  Numeric. Midline shift in mm (absolute value is used).

- edh:

  Logical (or 0/1). Is an epidural mass lesion present?

- ivh_or_tsah:

  Logical (or 0/1). Is intraventricular blood or traumatic subarachnoid
  haemorrhage present?

- data:

  Optional data frame. Arguments not given in the call are taken from
  the columns of the same name.

## Value

Integer vector, 1 to 6; `NA` if any input is `NA`.

## Details

|                                         |                                  |
|-----------------------------------------|----------------------------------|
| Item                                    | Points                           |
| Basal cisterns                          | normal 0, compressed 1, absent 2 |
| Midline shift                           | 0–5 mm 0, \> 5 mm 1              |
| Epidural mass lesion                    | **present 0, absent 1**          |
| Intraventricular blood or traumatic SAH | absent 0, present 1              |
| Total                                   | sum + 1 (range 1–6)              |

Note the epidural item: an epidural haematoma *lowers* the score,
because it carries a better prognosis than other mass lesions.

## References

Maas AIR, Hukkelhoven CWPM, Marshall LF, Steyerberg EW (2005).
Prediction of outcome in traumatic brain injury with computed
tomographic characteristics: a comparison between the computed
tomographic classification and combinations of computed tomographic
predictors. *Neurosurgery* 57(6):1173–1182.
[doi:10.1227/01.neu.0000186013.63046.6b](https://doi.org/10.1227/01.neu.0000186013.63046.6b)

## See also

Other CT scores:
[`score_fisher()`](https://cttir.github.io/tbimagR/dev/reference/score_fisher.md),
[`score_graeb()`](https://cttir.github.io/tbimagR/dev/reference/score_graeb.md),
[`score_helsinki()`](https://cttir.github.io/tbimagR/dev/reference/score_helsinki.md),
[`score_marshall()`](https://cttir.github.io/tbimagR/dev/reference/score_marshall.md),
[`score_stockholm()`](https://cttir.github.io/tbimagR/dev/reference/score_stockholm.md)

## Examples

``` r
# Best case: normal cisterns, no shift, epidural haematoma, no IVH/tSAH
score_rotterdam(cisterns = "present", midline_shift_mm = 0, edh = TRUE,
                ivh_or_tsah = FALSE)
#> [1] 1
# Worst case
score_rotterdam(cisterns = "absent", midline_shift_mm = 8, edh = FALSE,
                ivh_or_tsah = TRUE)
#> [1] 6
```
