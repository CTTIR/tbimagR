# Imaging Datasets for TBI Research and Teaching

A catalogue of CT and MRI datasets that are useful for developing,
validating and teaching TBI image analysis: haemorrhage segmentation
sets, TBI cohorts, open TBI MRI on OpenNeuro, normative controls and
other lesion benchmarks. It records for each dataset the modality, size,
labels, clinical variables, how to get access and the licence.

## Usage

``` r
tbi_datasets(modality = NULL, open_only = FALSE)
```

## Arguments

- modality:

  Character or `NULL`. Keep datasets whose `modality` contains this text
  (case-insensitive), e.g. `"CT"` or `"DTI"`.

- open_only:

  Logical. Keep only datasets that can be downloaded without
  registration. Default `FALSE`.

## Value

Tibble with columns `id`, `name`, `modality`, `n`, `labels`, `clinical`,
`access`, `licence`, `use_academic`, `redistributable`, `url`, `doi`,
`download_url`, `download_size_mb` and `notes`.

## Details

Two columns help to decide what a dataset can be used for:
`use_academic` (research and teaching at an academic institution is
allowed, possibly after registration or an agreement) and
`redistributable` (the licence allows sharing copies, e.g. in course
material; `TRUE` only for CC0 and CC BY). Always read the licence on the
dataset's page: the catalogue summarises it as of December 2026.

## See also

[`download_dataset()`](https://cttir.github.io/tbimagR/reference/download_dataset.md)

## Examples

``` r
tbi_datasets()
#> # A tibble: 24 × 15
#>    id           name  modality n     labels clinical access licence use_academic
#>    <chr>        <chr> <chr>    <chr> <chr>  <chr>    <chr>  <chr>   <lgl>       
#>  1 miplab-ncct… MIPL… CT atlas 1 te… none   none     open   CC0     TRUE        
#>  2 seg-cq500    Seg-… NCCT     51 s… voxel… none     open   CC BY … TRUE        
#>  3 cq500        CQ50… NCCT     491 … scan-… age, sex open … CC BY-… TRUE        
#>  4 rsna-ich-20… RSNA… NCCT     2500… slice… none     accou… non-co… TRUE        
#>  5 physionet-c… Phys… NCCT     75 T… per-s… age, sex crede… Physio… TRUE        
#>  6 instance-20… INST… NCCT     100 … binar… none     chall… CC BY-… TRUE        
#>  7 bhsd         BHSD… NCCT     192 … voxel… none     reque… unclea… TRUE        
#>  8 hemseg       HemS… NCCT (R… 525   voxel… none     label… labels… TRUE        
#>  9 isles-2024   ISLE… NCCT, C… 149 … infar… limited  open … CC BY-… TRUE        
#> 10 center-tbi   CENT… CT, MRI  4500… centr… GCS, GO… study… DUA; n… TRUE        
#> # ℹ 14 more rows
#> # ℹ 6 more variables: redistributable <lgl>, url <chr>, doi <chr>,
#> #   download_url <chr>, download_size_mb <dbl>, notes <chr>
tbi_datasets(modality = "NCCT")[, c("id", "n", "licence")]
#> # A tibble: 8 × 3
#>   id               n                                    licence                 
#>   <chr>            <chr>                                <chr>                   
#> 1 seg-cq500        51 scans                             CC BY 4.0               
#> 2 cq500            491 scans                            CC BY-NC-SA 4.0         
#> 3 rsna-ich-2019    25000+ exams                         non-commercial research…
#> 4 physionet-ct-ich 75 TBI patients                      PhysioNet Restricted He…
#> 5 instance-2022    100 labelled training scans          CC BY-NC-ND             
#> 6 bhsd             192 labelled + about 2000 unlabelled unclear (copyright noti…
#> 7 hemseg           525                                  labels: no licence stat…
#> 8 isles-2024       149 public training                  CC BY-NC-SA 4.0         
tbi_datasets(open_only = TRUE)$id
#>  [1] "miplab-ncct-atlas"  "seg-cq500"          "cq500"             
#>  [4] "isles-2024"         "openneuro-ds006445" "openneuro-ds003367"
#>  [7] "openneuro-ds002675" "openneuro-ds000220" "ixi"               
#> [10] "valdo-2021"         "wmh-2017"           "isles-2022"        
#> [13] "mslesseg"          
```
