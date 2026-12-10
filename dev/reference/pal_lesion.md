# Lesion Colour Palette and Scales

A colour for each lesion class of
[`tbi_labels()`](https://cttir.github.io/tbimagR/dev/reference/tbi_labels.md),
chosen to be told apart on a grey CT and by readers with colour-vision
deficiency (based on the Okabe-Ito palette). Classes of both label
schemes are included, plus `brain` for brain masks and `resolved`,
`stable` and `new` for
[`lesion_change_map()`](https://cttir.github.io/tbimagR/dev/reference/lesion_change_map.md).

## Usage

``` r
pal_lesion()

scale_colour_lesion(...)

scale_fill_lesion(...)
```

## Arguments

- ...:

  Passed to
  [`ggplot2::scale_colour_manual()`](https://ggplot2.tidyverse.org/reference/scale_manual.html)
  or
  [`ggplot2::scale_fill_manual()`](https://ggplot2.tidyverse.org/reference/scale_manual.html).

## Value

`pal_lesion()`: named character vector of colours. The scales return
ggplot2 scales.

## Examples

``` r
pal_lesion()
#>         EDH         SDH         IPH         IVH         SAH      oedema 
#>   "#E69F00"   "#56B4E9"   "#D55E00"   "#CC79A7"   "#F0E442"   "#009E73" 
#> extra-axial       brain    resolved      stable         new 
#>   "#0072B2"   "#009E73"   "#0072B2"   "#F0E442"   "#D55E00" 
library(ggplot2)
vols <- data.frame(name = c("EDH", "SDH", "IPH"), volume_ml = c(30, 12, 5))
ggplot(vols, aes(name, volume_ml, fill = name)) +
  geom_col() +
  scale_fill_lesion()
```
