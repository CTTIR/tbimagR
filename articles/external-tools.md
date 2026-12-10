# External Tools and Open Datasets

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

``` r

library(tbimagR)
```

## Segmentation tools

tbimagR wraps command-line tools that segment CT and MRI. They are
optional and installed separately. Each wrapper writes its output next
to the input (or in `output_dir`), skips the work if the output already
exists, and returns the path of the result, or `NA` with a warning if
the tool fails.

| Tool | Wrapper | Input | Output | Licence |
|----|----|----|----|----|
| BLAST-CT | [`blastct_segment()`](https://cttir.github.io/tbimagR/reference/blastct_segment.md) | head CT | IPH, extra-axial, oedema, IVH | Apache-2.0 |
| TotalSegmentator | [`totalseg_bleed()`](https://cttir.github.io/tbimagR/reference/totalseg_bleed.md) | head CT | intracerebral haemorrhage | Apache-2.0 |
| TotalSegmentator | [`totalseg_brain()`](https://cttir.github.io/tbimagR/reference/totalseg_bleed.md) | head CT | brain structures | free licence for academic use |
| SynthStrip | [`synthstrip_brain()`](https://cttir.github.io/tbimagR/reference/synthstrip_brain.md) | CT or MRI | skull-stripped brain | FreeSurfer licence |
| SynthSeg | [`synthseg_parcellate()`](https://cttir.github.io/tbimagR/reference/synthseg_parcellate.md) | CT or MRI | brain parcellation and volumes | FreeSurfer licence |

``` r

tbi_tools()
#> ✖ BLAST-CT: not found
#> ✖ SynthSeg: not found
#> ✖ TotalSegmentator: not found
#> ✖ dcm2niix: not found
#> ✖ pydicom: not found
#> # A tibble: 5 × 5
#>   tool             available version path  used_for                             
#>   <chr>            <lgl>     <chr>   <chr> <chr>                                
#> 1 BLAST-CT         FALSE     NA      NA    CT lesion segmentation (blastct_segm…
#> 2 SynthSeg         FALSE     NA      NA    Skull stripping and brain parcellati…
#> 3 TotalSegmentator FALSE     NA      NA    Haemorrhage and brain structures (to…
#> 4 dcm2niix         FALSE     NA      NA    DICOM to NIfTI (convert_dcm2niix)    
#> 5 pydicom          FALSE     NA      NA    DICOM metadata and anonymisation
```

A typical CT run (not evaluated here):

``` r

ct <- "data/nifti/TBI001/ses-01/TBI001_ses-01_ct.nii.gz"
mask <- blastct_segment(ct, device = "cuda")
vols <- lesion_volumes(mask, labels = tbi_labels("blastct"))
```

Automated masks need a visual check before they are used: look at every
mask with
[`plot_slice()`](https://cttir.github.io/tbimagR/reference/plot_slice.md)
and record the decision in the quality-control log.

## Open datasets

[`tbi_datasets()`](https://cttir.github.io/tbimagR/reference/tbi_datasets.md)
lists CT and MRI datasets useful for TBI method development and
teaching, with how to get access and the licence:

``` r

ds <- tbi_datasets()
ds[, c("id", "modality", "n", "licence", "redistributable")]
#> # A tibble: 24 × 5
#>    id                modality            n               licence redistributable
#>    <chr>             <chr>               <chr>           <chr>   <lgl>          
#>  1 miplab-ncct-atlas CT atlas            1 template (bu… CC0     TRUE           
#>  2 seg-cq500         NCCT                51 scans        CC BY … TRUE           
#>  3 cq500             NCCT                491 scans       CC BY-… FALSE          
#>  4 rsna-ich-2019     NCCT                25000+ exams    non-co… FALSE          
#>  5 physionet-ct-ich  NCCT                75 TBI patients Physio… FALSE          
#>  6 instance-2022     NCCT                100 labelled t… CC BY-… FALSE          
#>  7 bhsd              NCCT                192 labelled +… unclea… FALSE          
#>  8 hemseg            NCCT (RSNA images)  525             labels… FALSE          
#>  9 isles-2024        NCCT, CTA, CTP, DWI 149 public tra… CC BY-… FALSE          
#> 10 center-tbi        CT, MRI             4500+ patients  DUA; n… FALSE          
#> # ℹ 14 more rows
```

`use_academic` marks datasets that may be used for research and teaching
at an academic institution (some after registration or a data use
agreement); `redistributable` marks those whose licence also allows
sharing copies. Datasets that can be downloaded without registration are
fetched with
[`download_dataset()`](https://cttir.github.io/tbimagR/reference/download_dataset.md);
for the others it prints how to apply.

``` r

download_dataset("center-tbi")
#> ℹ CENTER-TBI cannot be downloaded directly.
#>   Access: study plan proposal and data use agreement.
#>   Licence: DUA; no redistribution.
#>   See <https://www.center-tbi.eu/data>.
```
