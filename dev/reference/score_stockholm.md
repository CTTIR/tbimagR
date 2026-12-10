# Stockholm CT Score

Computes the Stockholm CT score (Nelson et al. 2010), a continuous
score, as tabulated by Thelin et al. (2017):

## Usage

``` r
score_stockholm(
  midline_shift_mm,
  tsah_score,
  edh,
  dai,
  bilateral_sdh,
  data = NULL
)

stockholm_tsah_score(convexity_mm, basal_mm, ivh)
```

## Arguments

- midline_shift_mm:

  Numeric. Midline shift in mm (absolute value is used).

- tsah_score:

  Numeric, 0–6. The tSAH sub-score from `stockholm_tsah_score()`.

- edh:

  Logical (or 0/1). Is an epidural haematoma present?

- dai:

  Logical (or 0/1). Diffuse axonal injury in the basal ganglia, splenium
  or brainstem?

- bilateral_sdh:

  Logical (or 0/1). Subdural haematomas on both sides?

- data:

  Optional data frame. Arguments not given in the call are taken from
  the columns of the same name.

- convexity_mm, basal_mm:

  Numeric. Maximal thickness in mm of SAH over the convexities and in
  the basal cisterns; 0 if none.

- ivh:

  Logical (or 0/1). Is intraventricular haemorrhage present?

## Value

`score_stockholm()`: numeric vector. `stockholm_tsah_score()`: integer
vector, 0–6. `NA` if any input is `NA`.

## Details

\$\$MLS/10 + tSAH/2 - EDH + DAI + bilateral\\ SDH + 1\$\$

where MLS is the midline shift in mm, tSAH the traumatic subarachnoid
haemorrhage score (0–6, see `stockholm_tsah_score()`), EDH 1 if an
epidural haematoma is present, DAI 1 if diffuse axonal injury is seen in
the basal ganglia, splenium or brainstem, and bilateral SDH 1 if
subdural haematomas are present on both sides.

`stockholm_tsah_score()` sums SAH over the convexities (1 if 1–5 mm, 2
if \> 5 mm thick), SAH in the basal cisterns (same points) and
intraventricular haemorrhage (2 if present). A thickness of 0 means no
SAH; any SAH thinner than 1 mm is counted as 1 point here, because the
published table does not score it separately.

## References

Nelson DW, Nyström H, MacCallum RM, et al. (2010). Extended analysis of
early computed tomography scans of traumatic brain injured patients and
relations to outcome. *Journal of Neurotrauma* 27(1):51–64.
[doi:10.1089/neu.2009.0986](https://doi.org/10.1089/neu.2009.0986)

Thelin EP, Nelson DW, Vehviläinen J, et al. (2017). Evaluation of novel
computerized tomography scoring systems in human traumatic brain injury:
an observational, multicenter study. *PLOS Medicine* 14(8):e1002368.
[doi:10.1371/journal.pmed.1002368](https://doi.org/10.1371/journal.pmed.1002368)

## See also

Other CT scores:
[`score_fisher()`](https://cttir.github.io/tbimagR/dev/reference/score_fisher.md),
[`score_graeb()`](https://cttir.github.io/tbimagR/dev/reference/score_graeb.md),
[`score_helsinki()`](https://cttir.github.io/tbimagR/dev/reference/score_helsinki.md),
[`score_marshall()`](https://cttir.github.io/tbimagR/dev/reference/score_marshall.md),
[`score_rotterdam()`](https://cttir.github.io/tbimagR/dev/reference/score_rotterdam.md)

## Examples

``` r
tsah <- stockholm_tsah_score(convexity_mm = 3, basal_mm = 6, ivh = TRUE)
tsah
#> [1] 5
score_stockholm(midline_shift_mm = 10, tsah_score = tsah, edh = FALSE, dai = TRUE,
                bilateral_sdh = FALSE)
#> [1] 5.5
```
