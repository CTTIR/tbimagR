# Map tbimagR Columns to TBI Common Data Element Concepts

The NINDS Common Data Elements (CDEs) for TBI neuroimaging define the
pathoanatomic findings and measurements that studies should record
(Duhaime et al. 2010; Haacke et al. 2010). This table maps the column
names `tbimagR` uses in reader tables and results to those concepts, so
that data can be renamed or checked against a study's CDE case report
form.

## Usage

``` r
cde_dictionary()
```

## Value

Tibble with `name` (the `tbimagR` column), `cde_concept`, `unit`,
`cde_source` and `cde_id` (empty).

## Details

The CDE element identifiers and variable names change between NINDS
releases and are not included: take them from the current release at
<https://www.commondataelements.ninds.nih.gov> (column `cde_id` is
provided empty for that purpose).

## References

Duhaime AC, Gean AD, Haacke EM, et al. (2010). Common data elements in
radiologic imaging of traumatic brain injury. *Archives of Physical
Medicine and Rehabilitation* 91(11):1661–1666.
[doi:10.1016/j.apmr.2010.07.238](https://doi.org/10.1016/j.apmr.2010.07.238)

Haacke EM, Duhaime AC, Gean AD, et al. (2010). Common data elements in
radiologic imaging of traumatic brain injury. *Journal of Magnetic
Resonance Imaging* 32(3):516–543.
[doi:10.1002/jmri.22259](https://doi.org/10.1002/jmri.22259)

## Examples

``` r
cde_dictionary()
#> # A tibble: 14 × 5
#>    name             cde_concept                          unit  cde_source cde_id
#>    <chr>            <chr>                                <chr> <chr>      <chr> 
#>  1 edh              Epidural hematoma                    pres… Duhaime e… NA    
#>  2 sdh              Subdural hematoma (acute)            pres… Duhaime e… NA    
#>  3 ich              Contusion / intracerebral hematoma   pres… Duhaime e… NA    
#>  4 ivh              Intraventricular hemorrhage          pres… Duhaime e… NA    
#>  5 tsah             Traumatic subarachnoid hemorrhage    pres… Duhaime e… NA    
#>  6 dai              Traumatic axonal injury              pres… Duhaime e… NA    
#>  7 cisterns         Cisternal compression                pres… Duhaime e… NA    
#>  8 midline_shift_mm Midline shift (supratentorial)       mm    Duhaime e… NA    
#>  9 mass_ml          Volume of the largest mass lesion    mL    Duhaime e… NA    
#> 10 evacuated        Surgical evacuation of a mass lesion yes/… Duhaime e… NA    
#> 11 bilateral_sdh    Subdural hematoma, bilateral         yes/… Duhaime e… NA    
#> 12 convexity_sah_mm Traumatic subarachnoid hemorrhage, … mm    Duhaime e… NA    
#> 13 basal_sah_mm     Traumatic subarachnoid hemorrhage, … mm    Duhaime e… NA    
#> 14 volume_ml        Lesion volume                        mL    Duhaime e… NA    
```
