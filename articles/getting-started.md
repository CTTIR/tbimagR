# Getting Started with tbimagR

![tbimagR logo](figures/logo.svg)![tbimagR logo](figures/logo-dark.svg)

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and
will resolve after publication.

In tbimagR, the analysis of CT and MRI data in traumatic brain injury
(TBI) comprises reading images, measuring lesions, the CT scores used in
TBI research, landmark measurements, reader tables, an imaging registry
with injury phases, quality control and plots. It is written for
research and for teaching, so every example runs on a synthetic head CT
that ships with the package. No external tool and no patient data are
needed to follow this vignette.

``` r

library(tbimagR)
```

## A head CT phantom

Four phantoms are included. They are a real elderly head CT atlas (CC0)
with synthetic skull, scalp and lesions of known size on a 2 x 2 x 4 mm
grid: a frontal contusion (Marshall II), an acute subdural haematoma
(Marshall IV), an epidural haematoma with intraventricular blood
(Marshall VI), and a follow-up of the contusion two days later. Each has
a lesion mask and ground-truth tables.

``` r

library(patchwork)
phantoms <- c("ct_marshall2", "ct_marshall4", "ct_marshall6")
titles <- c("Contusion · II", "Subdural · IV", "Epidural + IVH · VI")
wrap_plots(lapply(seq_along(phantoms), function(i) {
  plot_slice(tbi_example(phantoms[i]), tbi_example(phantoms[i], "mask"),
             window = "subdural") +
    ggplot2::labs(title = titles[i], subtitle = NULL) +
    ggplot2::theme(plot.title = ggplot2::element_text(size = 12))
}), nrow = 1) +
  plot_layout(guides = "collect") &
  ggplot2::theme(legend.position = "bottom")
```

![Three synthetic CT cases with known contusion, subdural, epidural and
ventricular lesion masks; short headings identify the teaching
classifications.](getting-started_files/figure-html/gallery-1.png)

``` r

ct <- read_image(tbi_example("ct_marshall4"))
ct
#> <tbi_image> 96 x 114 x 48 voxels of 2 x 2 x 4 mm; values -1000 to 903
#> File:
#> /home/runner/work/_temp/Library/tbimagR/extdata/phantom/ct_marshall4.nii.gz
```

[`plot_slice()`](https://cttir.github.io/tbimagR/reference/plot_slice.md)
shows a slice in a CT window, in radiological convention (the patient’s
right on the left of the picture). With a mask it picks the slice with
the largest lesion:

``` r

mask <- read_image(tbi_example("ct_marshall4", "mask"))
plot_slice(ct, mask, window = "subdural")
```

![Synthetic CT slice with the supplied lesion mask; orientation letters
show patient side and the displayed CT window is
stated.](getting-started_files/figure-html/unnamed-chunk-4-1.png)

[`plot_montage()`](https://cttir.github.io/tbimagR/reference/plot_montage.md)
displays several slices simultaneously, in this case across the entire
epidural haematoma:

``` r

plot_montage(tbi_example("ct_marshall6"), tbi_example("ct_marshall6", "mask"),
             n = 6, window = "subdural")
```

![Six axial slices show the extent of the synthetic epidural lesion in a
consistent subdural
window.](getting-started_files/figure-html/montage-1.png)

## Inspect one location in three planes

``` r

plot_orthogonal(ct, mask, window = "subdural")
```

![Linked axial, coronal and sagittal views through the synthetic
subdural mask; blue crosshairs mark one location and scale bars show
millimetres.](getting-started_files/figure-html/three-planes-1.png)

The crosshairs identify the same voxel. Oblique acquisitions retain
their native planes; this view does not silently reslice the anatomy.
See the [3D and interactive
tutorial](https://cttir.github.io/tbimagR/articles/three-dimensional.md)
to navigate the volume.

## Measure the lesions

``` r

vols <- lesion_volumes(mask)
vols
#> # A tibble: 6 × 6
#>   label name   n_voxels volume_ml n_components largest_ml
#>   <int> <chr>     <int>     <dbl>        <int>      <dbl>
#> 1     1 EDH           0       0              0        0  
#> 2     2 SDH        1047      16.8            1       16.8
#> 3     3 IPH           0       0              0        0  
#> 4     4 IVH           0       0              0        0  
#> 5     5 SAH           0       0              0        0  
#> 6     6 oedema        0       0              0        0
plot_lesion_volumes(vols)
```

![Voxel-count lesion volumes by class for the synthetic subdural
teaching case.](getting-started_files/figure-html/unnamed-chunk-5-1.png)

The volumes match the ground truth used to build the phantom:

``` r

tbi_example_truth("volumes")
#> # A tibble: 24 × 7
#>    label name   n_voxels volume_ml n_components largest_ml variant  
#>    <dbl> <chr>     <dbl>     <dbl>        <dbl>      <dbl> <chr>    
#>  1     1 EDH           0      0               0       0    marshall2
#>  2     2 SDH           0      0               0       0    marshall2
#>  3     3 IPH         260      4.16            1       4.16 marshall2
#>  4     4 IVH           0      0               0       0    marshall2
#>  5     5 SAH           0      0               0       0    marshall2
#>  6     6 oedema      376      6.02            2       6    marshall2
#>  7     1 EDH           0      0               0       0    marshall4
#>  8     2 SDH        1047     16.8             1      16.8  marshall4
#>  9     3 IPH           0      0               0       0    marshall4
#> 10     4 IVH           0      0               0       0    marshall4
#> # ℹ 14 more rows
```

## Score the scan

Most CT scores are read by a radiologist. tbimagR keeps the readings in
a reader table (one row per patient, session and reader) and computes
all scores from it:

``` r

reader <- tbi_example_truth("reader")
scored <- score_all(reader)
scored[, c("pat_id", "midline_shift_mm", "mass_ml", "marshall",
           "rotterdam", "helsinki", "stockholm")]
#> # A tibble: 3 × 7
#>   pat_id    midline_shift_mm mass_ml marshall rotterdam helsinki stockholm
#>   <chr>                <dbl>   <dbl> <fct>        <int>    <int>     <dbl>
#> 1 marshall2                0     4.2 II               2        2       1  
#> 2 marshall4                7    16.8 IV               4        3       1.7
#> 3 marshall6                6    39   VI               4        3       1.6
```

## A study project

[`tbi_create_project()`](https://cttir.github.io/tbimagR/reference/tbi_create_project.md)
sets up a project folder with registry templates, analysis scripts and a
quality-control log.
[`tbi_run_pipeline()`](https://cttir.github.io/tbimagR/reference/tbi_run_pipeline.md)
lists the processing steps and the function that performs each one.

``` r

proj <- file.path(tempdir(), "tbi-study")
tbi_create_project(proj, open = FALSE)
#> 
#> ── Creating TBI project: TBI Imaging Analysis ──────────────────────────────────
#> ✔ Directory structure created.
#> ✔ Templates created.
#> ✔ Project created at /tmp/RtmpAFbQVp/tbi-study
#> ℹ Next steps:
#>   1. Place DICOM files in data/raw/dicom/
#>   2. Fill in data/metadata/imaging_registry.csv
#>   3. Fill in data/metadata/clinical_data.csv
#>   and the reader scores in data/metadata/reader_scores.csv
#>   4. Plan the processing steps with `tbi_run_pipeline()`
plan <- tbi_run_pipeline(proj, verbose = FALSE)
plan[, c("step", "name", "message")]
#> # A tibble: 9 × 3
#>    step name                        message                                     
#>   <int> <chr>                       <chr>                                       
#> 1     1 DICOM metadata extraction   run extract_dicom_metadata()                
#> 2     2 Anonymisation               anonymize = FALSE                           
#> 3     3 DICOM to NIfTI conversion   run convert_batch()                         
#> 4     4 Imaging registry            run create_registry() and validate_registry…
#> 5     5 Skull stripping             run synthstrip_brain()                      
#> 6     6 CT lesion segmentation      run blastct_segment() or totalseg_bleed()   
#> 7     7 Lesion volumes              run lesion_volumes() and abc2_from_mask()   
#> 8     8 Reader scores and landmarks run score_all() and midline_shift_from_land…
#> 9     9 Merge and export            run export_bids_derivatives() and save_tabl…
unlink(proj, recursive = TRUE)
```

## Where next

- [`vignette("measuring-haematoma")`](https://cttir.github.io/tbimagR/articles/measuring-haematoma.md):
  voxel volume against ABC/2, thickness and progression.
- [`vignette("ct-scores")`](https://cttir.github.io/tbimagR/articles/ct-scores.md):
  the Marshall, Rotterdam, Helsinki and Stockholm scores and reader
  agreement.
- [`vignette("midline-shift")`](https://cttir.github.io/tbimagR/articles/midline-shift.md):
  landmarks and ventricular indices.
- [`vignette("longitudinal-registration")`](https://cttir.github.io/tbimagR/articles/longitudinal-registration.md):
  skull stripping, registration of follow-up scans and maps of new and
  resolved lesion.
- [`vignette("three-dimensional")`](https://cttir.github.io/tbimagR/articles/three-dimensional.md):
  exact lesion surfaces and linked interactive inspection.
- [`vignette("study-workflow")`](https://cttir.github.io/tbimagR/articles/study-workflow.md):
  a registry, explicit QC decisions and traceable exports.
- [`vignette("validation-agreement")`](https://cttir.github.io/tbimagR/articles/validation-agreement.md):
  overlap, boundaries and method agreement.
- [`vignette("external-tools")`](https://cttir.github.io/tbimagR/articles/external-tools.md):
  segmentation with BLAST-CT, TotalSegmentator and SynthSeg, and the
  open datasets.
