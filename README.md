
# tbimagR <picture class="cttir-readme-logo"><source class="cttir-logo-dark-source" media="(prefers-color-scheme: dark)" srcset="man/figures/logo-with-name-dark.png" /><img src="man/figures/logo-with-name.png" align="right" alt="tbimagR logo" width="120" height="139" /></picture>

<!-- badges: start -->

[![R-CMD-check](https://github.com/CTTIR/tbimagR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/CTTIR/tbimagR/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/CTTIR/tbimagR/actions/workflows/pkgdown.yaml/badge.svg)](https://cttir.github.io/tbimagR/)
[![Codecov test
coverage](https://codecov.io/gh/CTTIR/tbimagR/branch/main/graph/badge.svg)](https://app.codecov.io/gh/CTTIR/tbimagR?branch=main)
[![Licence:
MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

The Zenodo DOI `10.5281/zenodo.25522739` is reserved for `tbimagR` and will resolve after publication.

Research and teaching tools for traumatic brain injury imaging: inspect
CT/MRI, measure labelled lesions, compute CT classifications, compare
readers and follow change across registered scans. Work from transparent
image geometry, explicit definitions and reproducible figures.

<figure>
<img src="man/figures/showcase-overview.png"
alt="One synthetic contusion case: source CT, lesion overlay, exact 3D voxel-boundary surface and registered stable/new/resolved change map." />
<figcaption aria-hidden="true">One synthetic contusion case: source CT,
lesion overlay, exact 3D voxel-boundary surface and registered
stable/new/resolved change map.</figcaption>
</figure>

*One case from image to measurement. The bundled 2 × 2 × 4 mm teaching
phantoms contain known synthetic lesions. Surface geometry preserves
those voxels; measurements come from the original masks.*

## Start with a visible result

``` r
# install.packages("pak")
pak::pak("CTTIR/tbimagR")
library(tbimagR)
ct <- tbi_example("ct_marshall4")
mask <- tbi_example("ct_marshall4", "mask")
plot_slice(ct, mask, window = "subdural")
lesion_volumes(mask)
plot_orthogonal(ct, mask, window = "subdural") # optional patchwork
```

<figure>
<img src="man/figures/showcase-orthogonal.png"
alt="Axial, coronal and sagittal views of a synthetic subdural lesion. Crosshairs mark one location; scale bars show millimetres." />
<figcaption aria-hidden="true">Axial, coronal and sagittal views of a
synthetic subdural lesion. Crosshairs mark one location; scale bars show
millimetres.</figcaption>
</figure>

NIfTI spatial units are normalized to millimetres. Image/mask pairs must
share physical coordinates; resampling is explicit. Legacy files with
unknown units retain a documented mm assumption; use
`read_image(..., unknown_units="error")` for strict ingestion.

## Explore lesions in three dimensions

``` r
mesh <- lesion_mesh(mask)
mesh$summary                 # volume from source voxels
plot_lesion_3d(mesh)          # static ggplot, no graphics server needed
view_lesions(ct, mask)       # optional htmlwidgets; offline controls
```

[![Exact, unsmoothed epidural and ventricular lesion surfaces in world
millimetres. Open the tutorial for linked slice and surface
controls.](man/figures/showcase-surface.png)](https://cttir.github.io/tbimagR/articles/three-dimensional.html)

[Explore the interactive
tutorial](https://cttir.github.io/tbimagR/articles/three-dimensional.html).
Linked slices, class toggles, window/level, camera controls and a reset
help inspect the same data. Static previews and volume tables remain
available. These are lesion surfaces, not inferred cortical anatomy.
Oblique acquisitions retain their native planes.

## Follow a lesion over time

``` r
series <- c("day-0"=tbi_example("ct_marshall2"),
            "day-2"=tbi_example("ct_marshall2_followup"))
masks <- c("day-0"=tbi_example("ct_marshall2", "mask"),
           "day-2"=tbi_example("ct_marshall2_followup", "mask"))
long <- register_longitudinal(series, masks)
change <- lesion_change_map(long$mask[[1]], long$mask[[2]], label=3)
change$summary
```

<figure>
<img src="man/figures/showcase-longitudinal.png"
alt="Before and after rigid-registration checkerboards, followed by stable, new and resolved contusion volumes measured in the common reference grid." />
<figcaption aria-hidden="true">Before and after rigid-registration
checkerboards, followed by stable, new and resolved contusion volumes
measured in the common reference grid.</figcaption>
</figure>

Always inspect alignment and distinguish native-mask volumes from
volumes after resampling. The [longitudinal
tutorial](https://cttir.github.io/tbimagR/articles/longitudinal-registration.html)
shows both and compares estimated motion with known synthetic truth.

## Learn from the measurements

<figure>
<img src="man/figures/showcase-midline.png"
alt="Subdural teaching case with the ideal midline, three supplied landmarks and a perpendicular 7 mm displacement." />
<figcaption aria-hidden="true">Subdural teaching case with the ideal
midline, three supplied landmarks and a perpendicular 7 mm
displacement.</figcaption>
</figure>

| Question | Tutorial |
|----|----|
| How do I read, inspect and measure a scan? | [Getting started](https://cttir.github.io/tbimagR/articles/getting-started.html) |
| When does ABC/2 disagree with voxel volume? | [Measuring haematoma](https://cttir.github.io/tbimagR/articles/measuring-haematoma.html) |
| Which findings enter a CT classification? | [CT scores and reader agreement](https://cttir.github.io/tbimagR/articles/ct-scores.html) |
| How is landmark displacement measured? | [Midline shift](https://cttir.github.io/tbimagR/articles/midline-shift.html) |
| How do I inspect exact lesion surfaces? | [3D and interaction](https://cttir.github.io/tbimagR/articles/three-dimensional.html) |
| How do QC decisions affect my denominator? | [Study workflow](https://cttir.github.io/tbimagR/articles/study-workflow.html) |
| What does validation establish? | [Validation and agreement](https://cttir.github.io/tbimagR/articles/validation-agreement.html) |

## Examine the evidence

<figure>
<img src="man/figures/showcase-validation.png"
alt="Identity and Bland–Altman plots for weighted ABC/2 versus voxel volume of the largest connected component in 51 Seg-CQ500 reference masks. Bias and limits of agreement are shown." />
<figcaption aria-hidden="true">Identity and Bland–Altman plots for
weighted ABC/2 versus voxel volume of the largest connected component in
51 Seg-CQ500 reference masks. Bias and limits of agreement are
shown.</figcaption>
</figure>

This figure reproduces the recorded 0.3.0 results: 51 reference masks,
largest component, weighted ABC/2. It shows why strong correlation does
not establish interchangeability. See [the validation
report](https://github.com/CTTIR/tbimagR/blob/main/validation/README.md) for cohort scope and failure cases. These
are method-agreement results, not clinical qualification or a new
validation of the current development changes.

Rebuild the gallery with `Rscript tools/render-showcase.R` from the
source checkout. The [asset
manifest](man/figures/showcase-manifest.json) records input and output
checksums, parameters and computed annotations; the [agreement
data](man/figures/showcase-validation.csv) and [print
figure](man/figures/showcase-validation.pdf) accompany the image.

## Optional external tools

The wrappers below connect to tools outside R. Core measurements, CT
masking and plotting work in R; registration uses the optional RNiftyReg
package. Automatic model-based lesion segmentation and DICOM conversion
require the respective external tools.

| Tool | Purpose | Licence |
|----|----|----|
| [BLAST-CT](https://github.com/biomedia-mira/blast-ct) | CT lesion segmentation (IPH, extra-axial, oedema, IVH) | Apache-2.0 |
| [TotalSegmentator](https://github.com/wasserth/TotalSegmentator) \>= 2.4 | CT haemorrhage (`cerebral_bleed`) and brain structures | Apache-2.0; `brain_structures` free for academic use with a licence key |
| [FreeSurfer](https://surfer.nmr.mgh.harvard.edu) \>= 7.3 | SynthStrip skull stripping and SynthSeg parcellation of CT or MRI | FreeSurfer licence |
| [FreeSurfer](https://surfer.nmr.mgh.harvard.edu) \>= 7.4 | SynthMorph registration of CT or MRI | FreeSurfer licence |
| [ANTs](https://github.com/ANTsX/ANTs) | SyN registration | Apache-2.0 |
| [dcm2niix](https://github.com/rordenlab/dcm2niix) | DICOM to NIfTI | BSD |
| Python 3 + [pydicom](https://pydicom.github.io) | DICOM metadata and anonymisation (the R engine is the default) | MIT |
| Python 3 + [ANTsPy](https://github.com/ANTsX/ANTsPy) | ANTs registration from Python | Apache-2.0 |

Registration in R uses the suggested package
[RNiftyReg](https://cran.r-project.org/package=RNiftyReg).
`tbi_python()` lists the Python packages tbimagR can use and others that
are relevant for TBI imaging (nibabel, SimpleITK, HD-BET, nnU-Net,
MONAI, TorchIO), each with the R function that does the same job.

``` r
library(tbimagR)
tbi_tools()
tbi_python()
```

## Modules

| Module | Key functions | Description |
|----|----|----|
| **Images** | `read_image()`, `write_image()`, `voxel_to_world()`, `reorient_ras()` | NIfTI input and output with world coordinates; any storage orientation |
| **Lesion metrics** | `lesion_volumes()`, `abc2_from_mask()`, `lesion_thickness()`, `contusion_progression()`, `clean_lesion_mask()` | Voxel volume, ABC/2, thickness, progression with explicit definitions, cleaning of tool masks |
| **Segmentation agreement** | `segmentation_agreement()` | Dice, HD95, surface Dice and volume difference between two masks |
| **CT scores** | `score_marshall()`, `score_rotterdam()`, `score_helsinki()`, `score_stockholm()`, `score_fisher()`, `score_graeb()` | Published CT classifications |
| **Geometry** | `compute_midline_shift()`, `midline_shift_from_landmarks()`, `compute_evans_index()` | Landmark measurements |
| **Reader tables** | `validate_reader_scores()`, `score_all()`, `reader_agreement()` | Radiologist readings, all scores, agreement |
| **Skull stripping** | `ct_brain_mask()`, `skull_strip()` | Brain mask of head CT in R |
| **Registration and follow-up** | `register_images()`, `apply_transform()`, `register_longitudinal()`, `lesion_change_map()` | Align scans over time; new, stable and resolved lesion |
| **Tool wrappers** | `blastct_segment()`, `totalseg_bleed()`, `synthstrip_brain()`, `synthseg_parcellate()`, `synthmorph_register()`, `ants_register()`, `antspy_register()` | Optional external segmentation and registration |
| **DICOM** | `read_dicom_header()`, `extract_dicom_metadata()`, `anonymize_dicom()`, `convert_batch()` | Header reading, metadata and anonymisation in R; conversion |
| **Registry and QC** | `create_registry()`, `classify_phase()`, `filter_evaluable()` | Time since trauma, phases, exclusions |
| **3D and interaction** | `lesion_mesh()`, `plot_lesion_3d()`, `view_lesions()` | Exact voxel surfaces in world coordinates, static export and linked offline exploration |
| **Measurement figures** | `plot_orthogonal()`, `plot_midline()`, `plot_abc2()` | Crosshairs, physical scale bars, landmarks and actual calipers |
| **Plots** | `plot_slice()`, `plot_montage()`, `plot_checkerboard()`, `plot_difference()`, `plot_lesion_volumes()`, `theme_tbi()` | Slices with masks, montages, registration checks, volumes, publication theme |
| **Export** | `export_bids_derivatives()`, `cde_dictionary()`, `save_table()` | BIDS derivatives, CDE mapping |
| **Teaching** | `tbi_example()`, `tbi_example_truth()`, `tbi_datasets()` | Phantoms with ground truth, open datasets |
| **Projects** | `tbi_create_project()`, `tbi_run_pipeline()`, `tbi_pipeline_status()` | Project scaffold and step plan |

## Data

The phantoms are built on the symmetric non-contrast CT atlas of
Rajashekar et al. (2020, CC0), see `inst/COPYRIGHTS`. The package
contains no patient data. Datasets with non-commercial or restricted
licences are listed in `tbi_datasets()` with their access route; they
are never bundled.

## Citation

``` r
citation("tbimagR")
```

## Licence

MIT

## Branding

Editable R artwork and regeneration instructions are in
[tools/branding](https://github.com/CTTIR/tbimagR/blob/main/tools/branding/README.md).
