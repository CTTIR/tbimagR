# External Tools and Open Datasets

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and
will resolve after publication.

``` r

library(tbimagR)
```

## Segmentation tools

For the segmentation of CT and MRI data, tbimagR provides wrappers for
optional command-line tools that are installed separately. Each wrapper
writes its output next to the input (or in `output_dir`), reuses
complete outputs only when their input/parameter receipt matches, and
returns the path of the result, or `NA` with a warning if the tool
fails.

| Tool | Wrapper | Input | Output | Licence |
|----|----|----|----|----|
| BLAST-CT | [`blastct_segment()`](https://cttir.github.io/tbimagR/reference/blastct_segment.md) | head CT | IPH, extra-axial, oedema, IVH | Apache-2.0 |
| TotalSegmentator | [`totalseg_bleed()`](https://cttir.github.io/tbimagR/reference/totalseg_bleed.md) | head CT | intracerebral haemorrhage | Apache-2.0 |
| TotalSegmentator | [`totalseg_brain()`](https://cttir.github.io/tbimagR/reference/totalseg_bleed.md) | head CT | brain structures | free licence for academic use |
| SynthStrip | [`synthstrip_brain()`](https://cttir.github.io/tbimagR/reference/synthstrip_brain.md) | CT or MRI | skull-stripped brain | FreeSurfer licence |
| SynthSeg | [`synthseg_parcellate()`](https://cttir.github.io/tbimagR/reference/synthseg_parcellate.md) | CT or MRI | brain parcellation and volumes | FreeSurfer licence |
| TotalSegmentator | [`totalseg_brain_mask()`](https://cttir.github.io/tbimagR/reference/totalseg_bleed.md) | head CT | brain mask | Apache-2.0 |
| SynthMorph | [`synthmorph_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md) | CT or MRI | registered image, transform | FreeSurfer licence |
| ANTs | [`ants_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md) | CT or MRI | registered image, transforms | Apache-2.0 |
| ANTsPy | [`antspy_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md) | CT or MRI | registered image, transforms | Apache-2.0 |

Several core operations have R implementations:
[`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md)
instead of SynthStrip or TotalSegmentator for CT brain masks,
[`register_images()`](https://cttir.github.io/tbimagR/reference/register_images.md)
(NiftyReg via the ‘RNiftyReg’ package) instead of SynthMorph or ANTs,
and manual or imported masks for lesion volumes. Manual masks are
reference inputs; they are not an automatic lesion-segmentation engine.
DICOM conversion requires dcm2niix.

``` r

tbi_tools()
#> ✖ BLAST-CT: not found
#> ✖ SynthSeg: not found
#> ✖ TotalSegmentator: not found
#> ✖ dcm2niix: not found
#> ✖ pydicom: not found
#> ✖ SynthMorph: not found
#> ✖ ANTs: not found
#> ✔ RNiftyReg: 2.8.6
#> # A tibble: 8 × 5
#>   tool             available version path  used_for                             
#>   <chr>            <lgl>     <chr>   <chr> <chr>                                
#> 1 BLAST-CT         FALSE     NA      NA    CT lesion segmentation (blastct_segm…
#> 2 SynthSeg         FALSE     NA      NA    Skull stripping and brain parcellati…
#> 3 TotalSegmentator FALSE     NA      NA    Haemorrhage and brain structures (to…
#> 4 dcm2niix         FALSE     NA      NA    DICOM to NIfTI (convert_dcm2niix)    
#> 5 pydicom          FALSE     NA      NA    DICOM metadata and anonymisation (op…
#> 6 SynthMorph       FALSE     NA      NA    Registration of CT and MRI (synthmor…
#> 7 ANTs             FALSE     NA      NA    Registration with SyN (ants_register)
#> 8 RNiftyReg        TRUE      2.8.6   NA    Registration in R, default engine (r…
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

## Keep the evidence chain visible

``` r

steps <- data.frame(x=1:5, y=1, label=c("Input image", "External tool", "Label map", "Visual QC", "Measurement"))
ggplot2::ggplot(steps, ggplot2::aes(x,y)) +
  ggplot2::geom_segment(data=data.frame(x=1:4,y=1), ggplot2::aes(xend=x+.7,yend=1),
                        arrow=grid::arrow(length=grid::unit(.12,"inches")), colour="#56758A") +
  ggplot2::geom_label(ggplot2::aes(label=label), fill="#EAF3F8", colour="#17374D", size=3.5) +
  ggplot2::coord_cartesian(xlim=c(.5,5.5),ylim=c(.7,1.3)) +
  ggplot2::labs(title="A file is one part of a completed run", subtitle="Keep input hashes, parameters, tool identity, required outputs and the QC decision") +
  ggplot2::theme_void()
```

![Processing flow from input image through an optional external tool,
label-map verification, human QC and measured outputs with a matching
run receipt.](external-tools_files/figure-html/tool-flow-1.png)

No external-model prediction is substituted for a manual mask in this
tutorial. The commands above are examples until the named tools have
actually run. An existing image with a missing requested mask or volume
table is incomplete.

## Python

tbimagR never needs Python. Where appropriate, tbimagR can call a Python
package in a separate process. Python is not embedded in R and no
software is installed automatically.
[`tbi_python()`](https://cttir.github.io/tbimagR/reference/tbi_python.md)
lists these packages, and other Python packages that are useful for TBI
imaging, with the R function that does the same job:

``` r

py <- tbi_python()
py[, c("package", "purpose", "tbimagR")]
#> # A tibble: 11 × 3
#>    package          purpose                                              tbimagR
#>    <chr>            <chr>                                                <chr>  
#>  1 pydicom          DICOM metadata and anonymisation                     "extra…
#>  2 antspyx          ANTs registration (rigid, affine, SyN)               "regis…
#>  3 TotalSegmentator CT segmentation: haemorrhage, brain, brain structur… "total…
#>  4 blast-ct         CT lesion segmentation (IPH, extra-axial, oedema, I… "blast…
#>  5 nibabel          NIfTI and other neuroimaging formats                 "refer…
#>  6 SimpleITK        Image processing and registration (ITK)              "refer…
#>  7 dicom2nifti      DICOM to NIfTI conversion                            "refer…
#>  8 HD-BET           Brain extraction for MRI (deep learning)             "refer…
#>  9 nnunetv2         Training of own segmentation models                  "refer…
#> 10 monai            Deep learning for medical imaging (PyTorch)          "refer…
#> 11 torchio          Augmentation and patch sampling for 3D images        "refer…
```

To use them, install them in a virtual environment and point tbimagR at
its Python with the `PYTHON_BIN` environment variable (in `.Renviron` to
make it permanent). Command-line tools installed with pip
(`TotalSegmentator`, `blast-ct`) must be on the `PATH`.

``` bash
python3 -m venv ~/venvs/tbi
~/venvs/tbi/bin/pip install pydicom antspyx TotalSegmentator
```

``` r

Sys.setenv(PYTHON_BIN = "~/venvs/tbi/bin/python")
tbi_python(check = TRUE)[, c("package", "installed")]

# DICOM: the R engine is the default; pydicom also reads big-endian files.
extract_dicom_metadata("data/dicom", "data/dicom_metadata.csv",
                       engine = "pydicom")

# Registration with ANTs from Python instead of NiftyReg in R
reg <- register_images("ses-02_ct.nii.gz", "ses-01_ct.nii.gz",
                       type = "nonlinear", method = "antspy")
```

## Open datasets

[`tbi_datasets()`](https://cttir.github.io/tbimagR/reference/tbi_datasets.md)
lists CT and MRI datasets for TBI method development and teaching,
together with the respective access conditions and licence:

``` r

ds <- tbi_datasets()
ds[, c("id", "modality", "n", "licence", "redistributable")]
#> # A tibble: 28 × 5
#>    id                modality            n               licence redistributable
#>    <chr>             <chr>               <chr>           <chr>   <lgl>          
#>  1 miplab-ncct-atlas CT atlas            1 template (bu… CC0     TRUE           
#>  2 seg-cq500         NCCT                51 scans        CC BY … TRUE           
#>  3 cq500             NCCT                491 scans       CC BY-… FALSE          
#>  4 rsna-ich-2019     NCCT                25000+ exams    non-co… FALSE          
#>  5 physionet-ct-ich  NCCT                75 TBI patients Physio… FALSE          
#>  6 instance-2022     NCCT                100 labelled t… CC BY-… FALSE          
#>  7 bhsd              NCCT                192 labelled +… MIT on… FALSE          
#>  8 hemseg            NCCT (RSNA images)  525             labels… FALSE          
#>  9 isles-2024        NCCT, CTA, CTP, DWI 149 public tra… CC BY-… FALSE          
#> 10 center-tbi        CT, MRI             4500+ patients  DUA; n… FALSE          
#> # ℹ 18 more rows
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
