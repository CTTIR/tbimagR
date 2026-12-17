# Haemorrhagic Progression of Contusion

Classifies whether a contusion (or another haemorrhagic lesion) has
progressed between two scans, from its volume on each.

## Usage

``` r
contusion_progression(v1, v2, definition)

lesion_change(v1, v2)
```

## Arguments

- v1, v2:

  Numeric. Lesion volume (mL) on the first and the second scan. Values
  must be finite and nonnegative; missing values propagate.

- definition:

  One of `"any"`, `"pct30"`, `"pct33"`, `"pct33_or_6ml"`,
  `"pct33_or_12.5ml"`, `"abs5"`, or a list (see Details).

## Value

Logical vector with attribute `definition` (a character string
describing the definition used). `lesion_change()` returns a tibble with
`change_ml` and `change_pct` (`NA` when `v1` is 0).

## Details

There is no agreed definition of haemorrhagic progression of contusion
(HPC). Studies have used any increase in volume, relative increases from
5 % to 50 %, absolute increases, and combinations; the reported
incidence depends strongly on the choice. `definition` therefore has no
default, and the definition used is stored with the result:

- `"any"`: any increase in volume.

- `"pct30"`: an increase of at least 30 % of the first volume, a common
  choice in the literature.

- `"pct33"`: an increase of at least 33 %.

- `"pct33_or_6ml"` and `"pct33_or_12.5ml"`: at least 33 % or at least 6
  mL (12.5 mL), the haematoma expansion definitions compared by
  Dowlatshahi et al. (2011) for spontaneous intracerebral haemorrhage.

- `"abs5"`: an absolute increase of at least 5 mL.

- a list with `relative` (fraction, e.g. 0.3), `absolute` (mL), `rule`
  (`"either"` or `"both"`) and `strict` (`TRUE` for "more than" instead
  of "at least", as some studies define it) for any other definition.

A lesion absent on the first scan (`v1 == 0`) and present on the second
(a new lesion) counts as progression when the definition has no absolute
threshold; with an absolute threshold, its volume must reach that
threshold (with `rule = "both"` as well as `"either"`, since the
relative increase is unbounded).

## References

Dowlatshahi D, Demchuk AM, Flaherty ML, Ali M, Lyden PL, Smith EE
(2011). Defining hematoma expansion in intracerebral hemorrhage:
relationship with patient outcomes. *Neurology* 76:1238–1244.
[doi:10.1212/WNL.0b013e3182143317](https://doi.org/10.1212/WNL.0b013e3182143317)

Adatia K, Newcombe VFJ, Menon DK (2021). Contusion progression following
traumatic brain injury: a review of clinical and radiological
predictors, and influence on outcome. *Neurocritical Care* 34:312–324.
[doi:10.1007/s12028-020-00994-4](https://doi.org/10.1007/s12028-020-00994-4)

## Examples

``` r
contusion_progression(v1 = c(10, 10, 0), v2 = c(13, 12.9, 2),
                      definition = "pct30")
#> [1]  TRUE FALSE  TRUE
#> attr(,"definition")
#> [1] "increase of at least 30% of the first volume"
contusion_progression(10, 14,
  definition = list(relative = 0.3, absolute = 5, rule = "both"))
#> [1] FALSE
#> attr(,"definition")
#> [1] "relative increase >= 30% and absolute increase >= 5 mL"
lesion_change(10, 13)
#> # A tibble: 1 × 2
#>   change_ml change_pct
#>       <dbl>      <dbl>
#> 1         3         30
```
