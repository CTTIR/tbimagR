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
reader agreement, an imaging registry with injury phases, quality control,
slice plots, wrappers for segmentation tools and a catalogue of open
datasets. Three synthetic head CT phantoms with known lesions make every
example run without external tools or patient data.

## Installation

```r
# install.packages("pak")
pak::pak("cttir/tbimagR")
```

## Optional external tools

The segmentation wrappers need the following tools. Everything else works
without them.

| Tool | Purpose | Licence |
|------|---------|---------|
| [BLAST-CT](https://github.com/biomedia-mira/blast-ct) | CT lesion segmentation (IPH, extra-axial, oedema, IVH) | Apache-2.0 |
| [TotalSegmentator](https://github.com/wasserth/TotalSegmentator) >= 2.4 | CT haemorrhage (`cerebral_bleed`) and brain structures | Apache-2.0; `brain_structures` free for academic use with a licence key |
| [FreeSurfer](https://surfer.nmr.mgh.harvard.edu) >= 7.3 | SynthStrip skull stripping and SynthSeg parcellation of CT or MRI | FreeSurfer licence |
| [dcm2niix](https://github.com/rordenlab/dcm2niix) | DICOM to NIfTI | BSD |
| Python 3 + pydicom | DICOM metadata and anonymisation | MIT |

```r
library(tbimagR)
tbi_tools()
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
```

## Modules

| Module | Key functions | Description |
|--------|---------------|-------------|
| **Images** | `read_image()`, `write_image()`, `voxel_to_world()` | NIfTI input and output with world coordinates |
| **Lesion metrics** | `lesion_volumes()`, `abc2_from_mask()`, `lesion_thickness()`, `contusion_progression()` | Voxel volume, ABC/2, thickness, progression |
| **CT scores** | `score_marshall()`, `score_rotterdam()`, `score_helsinki()`, `score_stockholm()`, `score_fisher()`, `score_graeb()` | Published CT classifications |
| **Geometry** | `compute_midline_shift()`, `midline_shift_from_landmarks()`, `compute_evans_index()` | Landmark measurements |
| **Reader tables** | `validate_reader_scores()`, `score_all()`, `reader_agreement()` | Radiologist readings, all scores, agreement |
| **Tool wrappers** | `blastct_segment()`, `totalseg_bleed()`, `synthstrip_brain()`, `synthseg_parcellate()` | External segmentation |
| **DICOM** | `extract_dicom_metadata()`, `anonymize_dicom()`, `convert_batch()` | Metadata, anonymisation, conversion |
| **Registry and QC** | `create_registry()`, `classify_phase()`, `filter_evaluable()` | Time since trauma, phases, exclusions |
| **Plots** | `plot_slice()`, `plot_lesion_volumes()`, `theme_tbi()` | Slices with masks, volumes, publication theme |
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
