# Fisher and Modified Fisher Grades

Grades subarachnoid haemorrhage (SAH) on CT. Both scales were developed
for aneurysmal SAH and are also used to describe traumatic SAH.

## Usage

``` r
score_fisher(sah, ivh, ich = NULL, modified = FALSE, data = NULL)
```

## Arguments

- sah:

  Character. `"none"`, `"thin"` or `"thick"`, with the meaning of the
  scale chosen by `modified`.

- ivh:

  Logical (or 0/1). Intraventricular blood present?

- ich:

  Logical (or 0/1). Intracerebral clot present? Needed for the original
  scale only; may be omitted when `modified = TRUE`.

- modified:

  Logical. Use the modified Fisher scale? Default `FALSE`.

- data:

  Optional data frame. Arguments not given in the call are taken from
  the columns of the same name.

## Value

Integer vector: 1–4 (original) or 0–4 (modified); `NA` if a needed input
is `NA`.

## Details

**Original Fisher scale** (Fisher et al. 1980): 1 no blood; 2 diffuse
thin SAH (vertical layers \< 1 mm); 3 localised clot and/or vertical
layers \>= 1 mm ("thick"); 4 intracerebral or intraventricular clot with
diffuse or no SAH. Thick SAH gives grade 3 even with intracerebral or
intraventricular blood; otherwise any intracerebral or intraventricular
blood gives grade 4.

**Modified Fisher scale** (Frontera et al. 2006): 0 no SAH or IVH; 1
thin SAH, no IVH; 2 thin SAH with IVH; 3 thick SAH, no IVH; 4 thick SAH
with IVH. Thick means SAH completely filling at least one cistern or
fissure. IVH without SAH is graded 2 here. `ich` is not used by the
modified scale.

## References

Fisher CM, Kistler JP, Davis JM (1980). Relation of cerebral vasospasm
to subarachnoid hemorrhage visualized by computerized tomographic
scanning. *Neurosurgery* 6(1):1–9.
[doi:10.1097/00006123-198001000-00001](https://doi.org/10.1097/00006123-198001000-00001)

Frontera JA, Claassen J, Schmidt JM, et al. (2006). Prediction of
symptomatic vasospasm after subarachnoid hemorrhage: the modified Fisher
scale. *Neurosurgery* 59(1):21–27.
[doi:10.1227/01.NEU.0000218821.34014.1B](https://doi.org/10.1227/01.NEU.0000218821.34014.1B)

## See also

Other CT scores:
[`score_graeb()`](https://cttir.github.io/tbimagR/dev/reference/score_graeb.md),
[`score_helsinki()`](https://cttir.github.io/tbimagR/dev/reference/score_helsinki.md),
[`score_marshall()`](https://cttir.github.io/tbimagR/dev/reference/score_marshall.md),
[`score_rotterdam()`](https://cttir.github.io/tbimagR/dev/reference/score_rotterdam.md),
[`score_stockholm()`](https://cttir.github.io/tbimagR/dev/reference/score_stockholm.md)

## Examples

``` r
score_fisher(sah = c("none", "thin", "thick"), ivh = FALSE, ich = FALSE)
#> [1] 1 2 3
score_fisher(sah = c("thin", "thick"), ivh = TRUE, modified = TRUE)
#> [1] 2 4
```
