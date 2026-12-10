# tbimagR <picture class="cttir-readme-logo"><source class="cttir-logo-dark-source" media="(prefers-color-scheme: dark)" srcset="man/figures/logo-with-name-dark.png" /><img src="man/figures/logo-with-name.png" align="right" alt="tbimagR logo" width="120" height="139" /></picture>


<!-- badges: start -->
[![R-CMD-check](https://github.com/CTTIR/tbimagR/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/CTTIR/tbimagR/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/CTTIR/tbimagR/actions/workflows/pkgdown.yaml/badge.svg)](https://cttir.github.io/tbimagR/)
[![Codecov test coverage](https://codecov.io/gh/CTTIR/tbimagR/branch/main/graph/badge.svg)](https://app.codecov.io/gh/CTTIR/tbimagR?branch=main)
[![Licence: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

Building blocks for CT and MRI analysis in traumatic brain injury (TBI)
research and teaching: the established CT scores, lesion volumes by voxel
count and by ABC/2, midline shift and ventricular indices, reader tables and
reader agreement, skull stripping of head CT, registration of follow-up
scans with change maps of new and resolved lesion, an imaging registry with
injury phases, quality control, slice plots, DICOM reading and
anonymisation, wrappers for segmentation and registration tools and a
catalogue of open datasets. Four synthetic head CT phantoms with known
lesions make every example run without external tools or patient data.

Everything runs in R. External tools and Python packages are optional
connections, never requirements.

## Installation

```r
# install.packages("pak")
pak::pak("cttir/tbimagR")
```

## Optional external tools

The wrappers below connect to tools outside R. Each is optional: for every
job there is also a function that runs in R alone (`ct_brain_mask()`,
`register_images()`, `read_dicom_header()`, ...).

| Tool | Purpose | Licence |
|------|---------|---------|
| [BLAST-CT](https://github.com/biomedia-mira/blast-ct) | CT lesion segmentation (IPH, extra-axial, oedema, IVH) | Apache-2.0 |
| [TotalSegmentator](https://github.com/wasserth/TotalSegmentator) >= 2.4 | CT haemorrhage (`cerebral_bleed`) and brain structures | Apache-2.0; `brain_structures` free for academic use with a licence key |
| [FreeSurfer](https://surfer.nmr.mgh.harvard.edu) >= 7.3 | SynthStrip skull stripping and SynthSeg parcellation of CT or MRI | FreeSurfer licence |
| [FreeSurfer](https://surfer.nmr.mgh.harvard.edu) >= 7.4 | SynthMorph registration of CT or MRI | FreeSurfer licence |
| [ANTs](https://github.com/ANTsX/ANTs) | SyN registration | Apache-2.0 |
| [dcm2niix](https://github.com/rordenlab/dcm2niix) | DICOM to NIfTI | BSD |
| Python 3 + [pydicom](https://pydicom.github.io) | DICOM metadata and anonymisation (the R engine is the default) | MIT |
| Python 3 + [ANTsPy](https://github.com/ANTsX/ANTsPy) | ANTs registration from Python | Apache-2.0 |

Registration in R uses the suggested package
[RNiftyReg](https://cran.r-project.org/package=RNiftyReg). `tbi_python()`
lists the Python packages tbimagR can use and others that are relevant for
TBI imaging (nibabel, SimpleITK, HD-BET, nnU-Net, MONAI, TorchIO), each with
the R function that does the same job.

```r
library(tbimagR)
tbi_tools()
tbi_python()
```

## Quick start

```r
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
|--------|---------------|-------------|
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
| **Plots** | `plot_slice()`, `plot_montage()`, `plot_checkerboard()`, `plot_difference()`, `plot_lesion_volumes()`, `theme_tbi()` | Slices with masks, montages, registration checks, volumes, publication theme |
| **Export** | `export_bids_derivatives()`, `cde_dictionary()`, `save_table()` | BIDS derivatives, CDE mapping |
| **Teaching** | `tbi_example()`, `tbi_example_truth()`, `tbi_datasets()` | Phantoms with ground truth, open datasets |
| **Projects** | `tbi_create_project()`, `tbi_run_pipeline()`, `tbi_pipeline_status()` | Project scaffold and step plan |

## Data

The phantoms are built on the symmetric non-contrast CT atlas of Rajashekar
et al. (2020, CC0), see `inst/COPYRIGHTS`. The package contains no patient
data. Datasets with non-commercial or restricted licences are listed in
`tbi_datasets()` with their access route; they are never bundled.

## Citation

```r
citation("tbimagR")
```

## Licence

MIT

## Use of LLM tools

Where applicable, LLM tools were used for narrowly defined, non-authorial tasks:
copyediting, prose refinement, Markdown/LaTeX formatting, boilerplate scaffolding
(such as CI configurations and build scripts), and code refactoring. Tools included
[Chat AI](https://kisski.gwdg.de/leistungen/2-02-llm-service/), the KISSKI
(GWDG) service, and self-hosted **Mistral Small (24B, Apache-2.0)** served through
a local **vLLM architecture** on an Ubuntu Linux workstation with Intel
processors and NVIDIA GPUs. Self-hosted use also includes models that were
further trained (fine-tuned) or weight-edited in-house for specific tasks.
All self-hosted models ran locally, with no data sent to third parties.

All scientific claims, methodological choices, analyses, interpretations and
conclusions remain the authors' own. Where applicable, LLM-generated material
must be reviewed and revised before inclusion, and references must be verified
against their DOI, arXiv ID or ISBN.

Local software setup: vLLM with Python/PyTorch, plus R and RStudio.

## Branding

Editable R artwork and regeneration instructions are in [tools/branding](https://github.com/CTTIR/tbimagR/blob/main/tools/branding/README.md).
