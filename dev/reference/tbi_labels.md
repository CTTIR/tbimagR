# Lesion Label Schemes

Label values and names of the lesion classes used by `tbimagR`.

## Usage

``` r
tbi_labels(scheme = c("tbimagR", "blastct"))
```

## Arguments

- scheme:

  Character. `"tbimagR"` (default) or `"blastct"`.

## Value

Tibble with `label` (integer), `name` (short name) and `description`.

## Details

- `"tbimagR"`: the scheme of the example phantoms and of manual
  segmentations made for `tbimagR`, following the pathoanatomic types of
  the NINDS TBI Common Data Elements: 1 EDH (epidural haematoma), 2 SDH
  (subdural haematoma), 3 contusion / intraparenchymal haemorrhage
  (IPH), 4 IVH (intraventricular haemorrhage), 5 SAH (traumatic
  subarachnoid haemorrhage), 6 oedema.

- `"blastct"`: the output of
  [`blastct_segment()`](https://cttir.github.io/tbimagR/dev/reference/blastct_segment.md):
  1 IPH, 2 extra-axial haemorrhage (EDH and SDH together), 3
  perilesional oedema, 4 IVH.

## Examples

``` r
tbi_labels()
#> # A tibble: 6 × 3
#>   label name   description                             
#>   <int> <chr>  <chr>                                   
#> 1     1 EDH    Epidural haematoma                      
#> 2     2 SDH    Subdural haematoma                      
#> 3     3 IPH    Contusion / intraparenchymal haemorrhage
#> 4     4 IVH    Intraventricular haemorrhage            
#> 5     5 SAH    Traumatic subarachnoid haemorrhage      
#> 6     6 oedema Perilesional oedema                     
tbi_labels("blastct")
#> # A tibble: 4 × 3
#>   label name        description                                    
#>   <int> <chr>       <chr>                                          
#> 1     1 IPH         Intraparenchymal haemorrhage                   
#> 2     2 extra-axial Extra-axial haemorrhage (epidural and subdural)
#> 3     3 oedema      Perilesional oedema                            
#> 4     4 IVH         Intraventricular haemorrhage                   
```
