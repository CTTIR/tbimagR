# tbimagR ![tbimagR logo](reference/figures/logo-with-name.png)

Research and teaching tools for traumatic brain injury imaging: inspect
CT/MRI, measure labelled lesions, compute CT classifications, compare
readers and follow change across registered scans. Work from transparent
image geometry, explicit definitions and reproducible figures.

![One synthetic contusion case: source CT, lesion overlay, exact 3D
voxel-boundary surface and registered stable/new/resolved change
map.](reference/figures/showcase-overview.png)

One synthetic contusion case: source CT, lesion overlay, exact 3D
voxel-boundary surface and registered stable/new/resolved change map.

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

![Axial, coronal and sagittal views of a synthetic subdural lesion.
Crosshairs mark one location; scale bars show
millimetres.](reference/figures/showcase-orthogonal.png)

Axial, coronal and sagittal views of a synthetic subdural lesion.
Crosshairs mark one location; scale bars show millimetres.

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
controls.](reference/figures/showcase-surface.png)](https://cttir.github.io/tbimagR/articles/three-dimensional.html)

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

![Before and after rigid-registration checkerboards, followed by stable,
new and resolved contusion volumes measured in the common reference
grid.](reference/figures/showcase-longitudinal.png)

Before and after rigid-registration checkerboards, followed by stable,
new and resolved contusion volumes measured in the common reference
grid.

Always inspect alignment and distinguish native-mask volumes from
volumes after resampling. The [longitudinal
tutorial](https://cttir.github.io/tbimagR/articles/longitudinal-registration.html)
shows both and compares estimated motion with known synthetic truth.

## Learn from the measurements

![Subdural teaching case with the ideal midline, three supplied
landmarks and a perpendicular 7 mm
displacement.](reference/figures/showcase-midline.png)

Subdural teaching case with the ideal midline, three supplied landmarks
and a perpendicular 7 mm displacement.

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

![Identity and Bland–Altman plots for weighted ABC/2 versus voxel volume
of the largest connected component in 51 Seg-CQ500 reference masks. Bias
and limits of agreement are
shown.](reference/figures/showcase-validation.png)

Identity and Bland–Altman plots for weighted ABC/2 versus voxel volume
of the largest connected component in 51 Seg-CQ500 reference masks. Bias
and limits of agreement are shown.

This figure reproduces the recorded 0.3.0 results: 51 reference masks,
largest component, weighted ABC/2. It shows why strong correlation does
not establish interchangeability. See [the validation
report](https://cttir.github.io/tbimagR/dev/validation/README.md) for
cohort scope and failure cases. These are method-agreement results, not
clinical qualification or a new validation of the current development
changes.

Rebuild the gallery with `Rscript tools/render-showcase.R` from the
source checkout. The [asset
manifest](https://cttir.github.io/tbimagR/dev/man/figures/showcase-manifest.json)
records input and output checksums, parameters and computed annotations;
the [agreement
data](https://cttir.github.io/tbimagR/dev/man/figures/showcase-validation.csv)
and [print
figure](https://cttir.github.io/tbimagR/dev/man/figures/showcase-validation.pdf)
accompany the image.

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
[`tbi_python()`](https://cttir.github.io/tbimagR/dev/reference/tbi_python.md)
lists the Python packages tbimagR can use and others that are relevant
for TBI imaging (nibabel, SimpleITK, HD-BET, nnU-Net, MONAI, TorchIO),
each with the R function that does the same job.

``` r

library(tbimagR)
tbi_tools()
tbi_python()
```

## Modules

| Module | Key functions | Description |
|----|----|----|
| **Images** | [`read_image()`](https://cttir.github.io/tbimagR/dev/reference/tbi_image.md), [`write_image()`](https://cttir.github.io/tbimagR/dev/reference/tbi_image.md), [`voxel_to_world()`](https://cttir.github.io/tbimagR/dev/reference/voxel_to_world.md), [`reorient_ras()`](https://cttir.github.io/tbimagR/dev/reference/reorient_ras.md) | NIfTI input and output with world coordinates; any storage orientation |
| **Lesion metrics** | [`lesion_volumes()`](https://cttir.github.io/tbimagR/dev/reference/lesion_volumes.md), [`abc2_from_mask()`](https://cttir.github.io/tbimagR/dev/reference/compute_abc2.md), [`lesion_thickness()`](https://cttir.github.io/tbimagR/dev/reference/lesion_thickness.md), [`contusion_progression()`](https://cttir.github.io/tbimagR/dev/reference/contusion_progression.md), [`clean_lesion_mask()`](https://cttir.github.io/tbimagR/dev/reference/clean_lesion_mask.md) | Voxel volume, ABC/2, thickness, progression with explicit definitions, cleaning of tool masks |
| **Segmentation agreement** | [`segmentation_agreement()`](https://cttir.github.io/tbimagR/dev/reference/segmentation_agreement.md) | Dice, HD95, surface Dice and volume difference between two masks |
| **CT scores** | [`score_marshall()`](https://cttir.github.io/tbimagR/dev/reference/score_marshall.md), [`score_rotterdam()`](https://cttir.github.io/tbimagR/dev/reference/score_rotterdam.md), [`score_helsinki()`](https://cttir.github.io/tbimagR/dev/reference/score_helsinki.md), [`score_stockholm()`](https://cttir.github.io/tbimagR/dev/reference/score_stockholm.md), [`score_fisher()`](https://cttir.github.io/tbimagR/dev/reference/score_fisher.md), [`score_graeb()`](https://cttir.github.io/tbimagR/dev/reference/score_graeb.md) | Published CT classifications |
| **Geometry** | [`compute_midline_shift()`](https://cttir.github.io/tbimagR/dev/reference/compute_midline_shift.md), [`midline_shift_from_landmarks()`](https://cttir.github.io/tbimagR/dev/reference/landmarks_template.md), [`compute_evans_index()`](https://cttir.github.io/tbimagR/dev/reference/compute_evans_index.md) | Landmark measurements |
| **Reader tables** | [`validate_reader_scores()`](https://cttir.github.io/tbimagR/dev/reference/reader_template.md), [`score_all()`](https://cttir.github.io/tbimagR/dev/reference/reader_template.md), [`reader_agreement()`](https://cttir.github.io/tbimagR/dev/reference/reader_agreement.md) | Radiologist readings, all scores, agreement |
| **Skull stripping** | [`ct_brain_mask()`](https://cttir.github.io/tbimagR/dev/reference/ct_brain_mask.md), [`skull_strip()`](https://cttir.github.io/tbimagR/dev/reference/ct_brain_mask.md) | Brain mask of head CT in R |
| **Registration and follow-up** | [`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md), [`apply_transform()`](https://cttir.github.io/tbimagR/dev/reference/apply_transform.md), [`register_longitudinal()`](https://cttir.github.io/tbimagR/dev/reference/register_longitudinal.md), [`lesion_change_map()`](https://cttir.github.io/tbimagR/dev/reference/lesion_change_map.md) | Align scans over time; new, stable and resolved lesion |
| **Tool wrappers** | [`blastct_segment()`](https://cttir.github.io/tbimagR/dev/reference/blastct_segment.md), [`totalseg_bleed()`](https://cttir.github.io/tbimagR/dev/reference/totalseg_bleed.md), [`synthstrip_brain()`](https://cttir.github.io/tbimagR/dev/reference/synthstrip_brain.md), [`synthseg_parcellate()`](https://cttir.github.io/tbimagR/dev/reference/synthseg_parcellate.md), [`synthmorph_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md), [`ants_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md), [`antspy_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md) | Optional external segmentation and registration |
| **DICOM** | [`read_dicom_header()`](https://cttir.github.io/tbimagR/dev/reference/read_dicom_header.md), [`extract_dicom_metadata()`](https://cttir.github.io/tbimagR/dev/reference/extract_dicom_metadata.md), [`anonymize_dicom()`](https://cttir.github.io/tbimagR/dev/reference/anonymize_dicom.md), [`convert_batch()`](https://cttir.github.io/tbimagR/dev/reference/convert_batch.md) | Header reading, metadata and anonymisation in R; conversion |
| **Registry and QC** | [`create_registry()`](https://cttir.github.io/tbimagR/dev/reference/create_registry.md), [`classify_phase()`](https://cttir.github.io/tbimagR/dev/reference/classify_phase.md), [`filter_evaluable()`](https://cttir.github.io/tbimagR/dev/reference/filter_evaluable.md) | Time since trauma, phases, exclusions |
| **3D and interaction** | [`lesion_mesh()`](https://cttir.github.io/tbimagR/dev/reference/lesion_mesh.md), [`plot_lesion_3d()`](https://cttir.github.io/tbimagR/dev/reference/plot_lesion_3d.md), [`view_lesions()`](https://cttir.github.io/tbimagR/dev/reference/view_lesions.md) | Exact voxel surfaces in world coordinates, static export and linked offline exploration |
| **Measurement figures** | [`plot_orthogonal()`](https://cttir.github.io/tbimagR/dev/reference/plot_orthogonal.md), [`plot_midline()`](https://cttir.github.io/tbimagR/dev/reference/plot_midline.md), [`plot_abc2()`](https://cttir.github.io/tbimagR/dev/reference/plot_abc2.md) | Crosshairs, physical scale bars, landmarks and actual calipers |
| **Plots** | [`plot_slice()`](https://cttir.github.io/tbimagR/dev/reference/plot_slice.md), [`plot_montage()`](https://cttir.github.io/tbimagR/dev/reference/plot_montage.md), [`plot_checkerboard()`](https://cttir.github.io/tbimagR/dev/reference/plot_checkerboard.md), [`plot_difference()`](https://cttir.github.io/tbimagR/dev/reference/plot_difference.md), [`plot_lesion_volumes()`](https://cttir.github.io/tbimagR/dev/reference/plot_lesion_volumes.md), [`theme_tbi()`](https://cttir.github.io/tbimagR/dev/reference/theme_tbi.md) | Slices with masks, montages, registration checks, volumes, publication theme |
| **Export** | [`export_bids_derivatives()`](https://cttir.github.io/tbimagR/dev/reference/export_bids_derivatives.md), [`cde_dictionary()`](https://cttir.github.io/tbimagR/dev/reference/cde_dictionary.md), [`save_table()`](https://cttir.github.io/tbimagR/dev/reference/save_table.md) | BIDS derivatives, CDE mapping |
| **Teaching** | [`tbi_example()`](https://cttir.github.io/tbimagR/dev/reference/tbi_example.md), [`tbi_example_truth()`](https://cttir.github.io/tbimagR/dev/reference/tbi_example.md), [`tbi_datasets()`](https://cttir.github.io/tbimagR/dev/reference/tbi_datasets.md) | Phantoms with ground truth, open datasets |
| **Projects** | [`tbi_create_project()`](https://cttir.github.io/tbimagR/dev/reference/tbi_create_project.md), [`tbi_run_pipeline()`](https://cttir.github.io/tbimagR/dev/reference/tbi_run_pipeline.md), [`tbi_pipeline_status()`](https://cttir.github.io/tbimagR/dev/reference/tbi_pipeline_status.md) | Project scaffold and step plan |

## Data

The phantoms are built on the symmetric non-contrast CT atlas of
Rajashekar et al. (2020, CC0), see `inst/COPYRIGHTS`. The package
contains no patient data. Datasets with non-commercial or restricted
licences are listed in
[`tbi_datasets()`](https://cttir.github.io/tbimagR/dev/reference/tbi_datasets.md)
with their access route; they are never bundled.

## Citation

``` r

citation("tbimagR")
```

## Licence

MIT

## Branding

Editable R artwork and regeneration instructions are in
[tools/branding](https://github.com/CTTIR/tbimagR/blob/main/tools/branding/README.md).
