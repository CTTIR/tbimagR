# Marshall CT Classification

Classifies an admission head CT in traumatic brain injury (TBI) into the
six Marshall categories (Marshall et al. 1991):

## Usage

``` r
score_marshall(
  midline_shift_mm,
  cisterns,
  mass_ml,
  evacuated,
  any_pathology,
  data = NULL
)
```

## Arguments

- midline_shift_mm:

  Numeric. Midline shift in mm (absolute value is used).

- cisterns:

  Character. Basal cisterns: `"present"` (normal), `"compressed"` or
  `"absent"`.

- mass_ml:

  Numeric. Volume in mL of the largest high- or mixed-density lesion,
  evacuated or not (with `evacuated = TRUE` the class is V whatever the
  volume); 0 if none. The Helsinki score uses the same value.

- evacuated:

  Logical (or 0/1). Was any lesion surgically evacuated?

- any_pathology:

  Logical (or 0/1). Is any intracranial pathology visible?

- data:

  Optional data frame. Arguments not given in the call are taken from
  the columns of the same name.

## Value

Unordered factor with display levels `"I"`, `"II"`, ..., `"VI"`. These
categories are not a monotonic severity scale; use nominal agreement and
do not infer ordinal contrasts from their display order.

## Details

|  |  |
|----|----|
| Class | Definition |
| I | No visible intracranial pathology |
| II | Cisterns present, shift 0–5 mm, no dense lesion \> 25 mL |
| III (swelling) | Cisterns compressed/absent, shift 0–5 mm, none \> 25 mL |
| IV (shift) | Midline shift \> 5 mm, no lesion \> 25 mL |
| V | Any lesion surgically evacuated |
| VI | High- or mixed-density lesion \> 25 mL, not surgically evacuated |

The rules are applied in the order V, VI, IV, III, II, I. A result needs
only the inputs used up to the decision: an evacuated lesion gives "V"
whatever the other inputs; otherwise a missing (`NA`) input needed for
the decision gives `NA`. There are no partial scores.

All arguments are vectorised: each has length 1 or the common length.

## References

Marshall LF, Marshall SB, Klauber MR, et al. (1991). A new
classification of head injury based on computerized tomography. *Journal
of Neurosurgery* 75(Suppl):S14–S20.
[doi:10.3171/sup.1991.75.1s.0s14](https://doi.org/10.3171/sup.1991.75.1s.0s14)

Thelin EP, Nelson DW, Vehviläinen J, et al. (2017). Evaluation of novel
computerized tomography scoring systems in human traumatic brain injury.
*PLOS Medicine* 14(8):e1002368.
[doi:10.1371/journal.pmed.1002368](https://doi.org/10.1371/journal.pmed.1002368)

## See also

Other CT scores:
[`score_fisher()`](https://cttir.github.io/tbimagR/dev/reference/score_fisher.md),
[`score_graeb()`](https://cttir.github.io/tbimagR/dev/reference/score_graeb.md),
[`score_helsinki()`](https://cttir.github.io/tbimagR/dev/reference/score_helsinki.md),
[`score_rotterdam()`](https://cttir.github.io/tbimagR/dev/reference/score_rotterdam.md),
[`score_stockholm()`](https://cttir.github.io/tbimagR/dev/reference/score_stockholm.md)

## Examples

``` r
score_marshall(midline_shift_mm = 2, cisterns = "present", mass_ml = 0,
               evacuated = FALSE, any_pathology = TRUE)
#> [1] II
#> Levels: I II III IV V VI

# Vectorised, e.g. over a reader table
reads <- data.frame(
  midline_shift_mm = c(0, 7, 3),
  cisterns = c("present", "compressed", "absent"),
  mass_ml = c(0, 10, 40),
  evacuated = c(FALSE, FALSE, FALSE),
  any_pathology = c(FALSE, TRUE, TRUE)
)
score_marshall(data = reads)
#> [1] I  IV VI
#> Levels: I II III IV V VI
```
