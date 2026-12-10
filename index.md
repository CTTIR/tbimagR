# tbimagR ![tbimagR logo](reference/figures/logo-with-name.png)

Building blocks for CT and MRI analysis in traumatic brain injury (TBI)
research and teaching: the established CT scores, lesion volumes by
voxel count and by ABC/2, midline shift and ventricular indices, reader
tables and reader agreement, skull stripping of head CT, registration of
follow-up scans with change maps of new and resolved lesion, an imaging
registry with injury phases, quality control, slice plots, DICOM reading
and anonymisation, wrappers for segmentation and registration tools and
a catalogue of open datasets. Four synthetic head CT phantoms with known
lesions make every example run without external tools or patient data.

Everything runs in R. External tools and Python packages are optional
connections, never requirements.

## Installation

``` r

# install.packages("pak")
pak::pak("cttir/tbimagR")
```

## Optional external tools

The wrappers below connect to tools outside R. Each is optional: for
every job there is also a function that runs in R alone
([`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md),
[`register_images()`](https://cttir.github.io/tbimagR/reference/register_images.md),
[`read_dicom_header()`](https://cttir.github.io/tbimagR/reference/read_dicom_header.md),
…).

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
[`tbi_python()`](https://cttir.github.io/tbimagR/reference/tbi_python.md)
lists the Python packages tbimagR can use and others that are relevant
for TBI imaging (nibabel, SimpleITK, HD-BET, nnU-Net, MONAI, TorchIO),
each with the R function that does the same job.

``` r

library(tbimagR)
tbi_tools()
tbi_python()
```

## Quick start

``` r

library(tbimagR)

ct <- tbi_example("ct_marshall4")
mask <- tbi_example("ct_marshall4", "mask")
plot_slice(ct, mask, window = "subdural")

lesion_volumes(mask)
abc2_from_mask(mask, label = 2)

reader <- tbi_example_truth("reader")
score_all(reader)
midline_shift_from_landmarks(tbi_example_truth("landmarks"))

# Follow a contusion over time
long <- register_longitudinal(
  c("day-0" = tbi_example("ct_marshall2"),
    "day-2" = tbi_example("ct_marshall2_followup")),
  masks = c("day-0" = tbi_example("ct_marshall2", "mask"),
            "day-2" = tbi_example("ct_marshall2_followup", "mask"))
)
change <- lesion_change_map(long$mask[[1]], long$mask[[2]], label = 3)
plot_montage(long$image[[2]], change$map, labels = change$labels)
```

## Modules

| Module | Key functions | Description |
|----|----|----|
| **Images** | [`read_image()`](https://cttir.github.io/tbimagR/reference/tbi_image.md), [`write_image()`](https://cttir.github.io/tbimagR/reference/tbi_image.md), [`voxel_to_world()`](https://cttir.github.io/tbimagR/reference/voxel_to_world.md), [`reorient_ras()`](https://cttir.github.io/tbimagR/reference/reorient_ras.md) | NIfTI input and output with world coordinates; any storage orientation |
| **Lesion metrics** | [`lesion_volumes()`](https://cttir.github.io/tbimagR/reference/lesion_volumes.md), [`abc2_from_mask()`](https://cttir.github.io/tbimagR/reference/compute_abc2.md), [`lesion_thickness()`](https://cttir.github.io/tbimagR/reference/lesion_thickness.md), [`contusion_progression()`](https://cttir.github.io/tbimagR/reference/contusion_progression.md), [`clean_lesion_mask()`](https://cttir.github.io/tbimagR/reference/clean_lesion_mask.md) | Voxel volume, ABC/2, thickness, progression with explicit definitions, cleaning of tool masks |
| **Segmentation agreement** | [`segmentation_agreement()`](https://cttir.github.io/tbimagR/reference/segmentation_agreement.md) | Dice, HD95, surface Dice and volume difference between two masks |
| **CT scores** | [`score_marshall()`](https://cttir.github.io/tbimagR/reference/score_marshall.md), [`score_rotterdam()`](https://cttir.github.io/tbimagR/reference/score_rotterdam.md), [`score_helsinki()`](https://cttir.github.io/tbimagR/reference/score_helsinki.md), [`score_stockholm()`](https://cttir.github.io/tbimagR/reference/score_stockholm.md), [`score_fisher()`](https://cttir.github.io/tbimagR/reference/score_fisher.md), [`score_graeb()`](https://cttir.github.io/tbimagR/reference/score_graeb.md) | Published CT classifications |
| **Geometry** | [`compute_midline_shift()`](https://cttir.github.io/tbimagR/reference/compute_midline_shift.md), [`midline_shift_from_landmarks()`](https://cttir.github.io/tbimagR/reference/landmarks_template.md), [`compute_evans_index()`](https://cttir.github.io/tbimagR/reference/compute_evans_index.md) | Landmark measurements |
| **Reader tables** | [`validate_reader_scores()`](https://cttir.github.io/tbimagR/reference/reader_template.md), [`score_all()`](https://cttir.github.io/tbimagR/reference/reader_template.md), [`reader_agreement()`](https://cttir.github.io/tbimagR/reference/reader_agreement.md) | Radiologist readings, all scores, agreement |
| **Skull stripping** | [`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md), [`skull_strip()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md) | Brain mask of head CT in R |
| **Registration and follow-up** | [`register_images()`](https://cttir.github.io/tbimagR/reference/register_images.md), [`apply_transform()`](https://cttir.github.io/tbimagR/reference/apply_transform.md), [`register_longitudinal()`](https://cttir.github.io/tbimagR/reference/register_longitudinal.md), [`lesion_change_map()`](https://cttir.github.io/tbimagR/reference/lesion_change_map.md) | Align scans over time; new, stable and resolved lesion |
| **Tool wrappers** | [`blastct_segment()`](https://cttir.github.io/tbimagR/reference/blastct_segment.md), [`totalseg_bleed()`](https://cttir.github.io/tbimagR/reference/totalseg_bleed.md), [`synthstrip_brain()`](https://cttir.github.io/tbimagR/reference/synthstrip_brain.md), [`synthseg_parcellate()`](https://cttir.github.io/tbimagR/reference/synthseg_parcellate.md), [`synthmorph_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md), [`ants_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md), [`antspy_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md) | Optional external segmentation and registration |
| **DICOM** | [`read_dicom_header()`](https://cttir.github.io/tbimagR/reference/read_dicom_header.md), [`extract_dicom_metadata()`](https://cttir.github.io/tbimagR/reference/extract_dicom_metadata.md), [`anonymize_dicom()`](https://cttir.github.io/tbimagR/reference/anonymize_dicom.md), [`convert_batch()`](https://cttir.github.io/tbimagR/reference/convert_batch.md) | Header reading, metadata and anonymisation in R; conversion |
| **Registry and QC** | [`create_registry()`](https://cttir.github.io/tbimagR/reference/create_registry.md), [`classify_phase()`](https://cttir.github.io/tbimagR/reference/classify_phase.md), [`filter_evaluable()`](https://cttir.github.io/tbimagR/reference/filter_evaluable.md) | Time since trauma, phases, exclusions |
| **Plots** | [`plot_slice()`](https://cttir.github.io/tbimagR/reference/plot_slice.md), [`plot_montage()`](https://cttir.github.io/tbimagR/reference/plot_montage.md), [`plot_checkerboard()`](https://cttir.github.io/tbimagR/reference/plot_checkerboard.md), [`plot_difference()`](https://cttir.github.io/tbimagR/reference/plot_difference.md), [`plot_lesion_volumes()`](https://cttir.github.io/tbimagR/reference/plot_lesion_volumes.md), [`theme_tbi()`](https://cttir.github.io/tbimagR/reference/theme_tbi.md) | Slices with masks, montages, registration checks, volumes, publication theme |
| **Export** | [`export_bids_derivatives()`](https://cttir.github.io/tbimagR/reference/export_bids_derivatives.md), [`cde_dictionary()`](https://cttir.github.io/tbimagR/reference/cde_dictionary.md), [`save_table()`](https://cttir.github.io/tbimagR/reference/save_table.md) | BIDS derivatives, CDE mapping |
| **Teaching** | [`tbi_example()`](https://cttir.github.io/tbimagR/reference/tbi_example.md), [`tbi_example_truth()`](https://cttir.github.io/tbimagR/reference/tbi_example.md), [`tbi_datasets()`](https://cttir.github.io/tbimagR/reference/tbi_datasets.md) | Phantoms with ground truth, open datasets |
| **Projects** | [`tbi_create_project()`](https://cttir.github.io/tbimagR/reference/tbi_create_project.md), [`tbi_run_pipeline()`](https://cttir.github.io/tbimagR/reference/tbi_run_pipeline.md), [`tbi_pipeline_status()`](https://cttir.github.io/tbimagR/reference/tbi_pipeline_status.md) | Project scaffold and step plan |

## Data

The phantoms are built on the symmetric non-contrast CT atlas of
Rajashekar et al. (2020, CC0), see `inst/COPYRIGHTS`. The package
contains no patient data. Datasets with non-commercial or restricted
licences are listed in
[`tbi_datasets()`](https://cttir.github.io/tbimagR/reference/tbi_datasets.md)
with their access route; they are never bundled.

## Citation

``` r

citation("tbimagR")
```

## Licence

MIT

## Use of LLM tools

Where applicable, LLM tools were used for narrowly defined,
non-authorial tasks: copyediting, prose refinement, Markdown/LaTeX
formatting, boilerplate scaffolding (such as CI configurations and build
scripts), and code refactoring. Tools included [Chat
AI](https://kisski.gwdg.de/leistungen/2-02-llm-service/), the KISSKI
(GWDG) service, and self-hosted **Mistral Small (24B, Apache-2.0)**
served through a local **vLLM architecture** on an Ubuntu Linux
workstation with Intel processors and NVIDIA GPUs. Self-hosted use also
includes models that were further trained (fine-tuned) or weight-edited
in-house for specific tasks. All self-hosted models ran locally, with no
data sent to third parties.

All scientific claims, methodological choices, analyses, interpretations
and conclusions remain the authors’ own. Where applicable, LLM-generated
material must be reviewed and revised before inclusion, and references
must be verified against their DOI, arXiv ID or ISBN.

Local software setup: vLLM with Python/PyTorch, plus R and RStudio.

## Branding

Editable R artwork and regeneration instructions are in
[tools/branding](https://github.com/CTTIR/tbimagR/blob/main/tools/branding/README.md).
