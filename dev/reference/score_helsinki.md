# Helsinki CT Score

Computes the Helsinki CT score (Raj et al. 2014), as tabulated by Thelin
et al. (2017):

## Usage

``` r
score_helsinki(sdh, ich, edh, mass_gt25, ivh, cisterns, data = NULL)
```

## Arguments

- sdh, ich, edh:

  Logical (or 0/1). Is a subdural haematoma, an intracerebral haematoma
  or contusion, or an epidural haematoma present as a mass lesion?

- mass_gt25:

  Logical (or 0/1). Is a haematoma larger than 25 mL?

- ivh:

  Logical (or 0/1). Is intraventricular haemorrhage present?

- cisterns:

  Character. Basal cisterns: `"present"` (normal), `"compressed"` or
  `"absent"`.

- data:

  Optional data frame. Arguments not given in the call are taken from
  the columns of the same name.

## Value

Integer vector, -3 to 14; `NA` if any input is `NA`.

## Details

|                              |                                  |
|------------------------------|----------------------------------|
| Item                         | Points                           |
| Mass lesion type, if present | SDH 2, ICH/contusion 2, EDH -3   |
| Mass lesion size             | haematoma volume \> 25 mL: 2     |
| Intraventricular haemorrhage | present: 3                       |
| Suprasellar cistern          | normal 0, compressed 1, absent 5 |
| Total                        | sum (range -3 to 14)             |

Raj et al. grade the suprasellar cistern. `cisterns` takes that reading;
[`score_all()`](https://cttir.github.io/tbimagR/dev/reference/reader_template.md)
uses the column `suprasellar` of the reader table when it exists and
otherwise the basal-cistern reading (`cisterns`) as a proxy.

The points of the lesion types add up when several are present; this is
what the published range of -3 to 14 implies (the maximum of 14 needs
both a subdural and an intracerebral haematoma).

## References

Raj R, Siironen J, Skrifvars MB, Hernesniemi J, Kivisaari R (2014).
Predicting outcome in traumatic brain injury: development of a novel
computerized tomography classification system (Helsinki computerized
tomography score). *Neurosurgery* 75(6):632–647.
[doi:10.1227/NEU.0000000000000533](https://doi.org/10.1227/NEU.0000000000000533)

Thelin EP, Nelson DW, Vehviläinen J, et al. (2017). Evaluation of novel
computerized tomography scoring systems in human traumatic brain injury:
an observational, multicenter study. *PLOS Medicine* 14(8):e1002368.
[doi:10.1371/journal.pmed.1002368](https://doi.org/10.1371/journal.pmed.1002368)

## See also

Other CT scores:
[`score_fisher()`](https://cttir.github.io/tbimagR/dev/reference/score_fisher.md),
[`score_graeb()`](https://cttir.github.io/tbimagR/dev/reference/score_graeb.md),
[`score_marshall()`](https://cttir.github.io/tbimagR/dev/reference/score_marshall.md),
[`score_rotterdam()`](https://cttir.github.io/tbimagR/dev/reference/score_rotterdam.md),
[`score_stockholm()`](https://cttir.github.io/tbimagR/dev/reference/score_stockholm.md)

## Examples

``` r
score_helsinki(sdh = TRUE, ich = FALSE, edh = FALSE, mass_gt25 = TRUE,
               ivh = FALSE, cisterns = "compressed")
#> [1] 5
```
