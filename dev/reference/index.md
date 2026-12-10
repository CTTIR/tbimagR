# Package index

## Images

Read and write NIfTI images; voxel and world coordinates.

- [`read_image()`](https://cttir.github.io/tbimagR/dev/reference/tbi_image.md)
  [`as_tbi_image()`](https://cttir.github.io/tbimagR/dev/reference/tbi_image.md)
  [`write_image()`](https://cttir.github.io/tbimagR/dev/reference/tbi_image.md)
  : Read, Create and Write Images
- [`reorient_ras()`](https://cttir.github.io/tbimagR/dev/reference/reorient_ras.md)
  : Reorient an Image to RAS Storage
- [`voxel_to_world()`](https://cttir.github.io/tbimagR/dev/reference/voxel_to_world.md)
  [`world_to_voxel()`](https://cttir.github.io/tbimagR/dev/reference/voxel_to_world.md)
  : Convert Between Voxel and World Coordinates

## Lesion metrics

- [`tbi_labels()`](https://cttir.github.io/tbimagR/dev/reference/tbi_labels.md)
  : Lesion Label Schemes
- [`lesion_volumes()`](https://cttir.github.io/tbimagR/dev/reference/lesion_volumes.md)
  : Lesion Volumes from a Label Map
- [`label_components()`](https://cttir.github.io/tbimagR/dev/reference/label_components.md)
  : Label Connected Components
- [`compute_abc2()`](https://cttir.github.io/tbimagR/dev/reference/compute_abc2.md)
  [`abc2_from_mask()`](https://cttir.github.io/tbimagR/dev/reference/compute_abc2.md)
  : Haematoma Volume by the ABC/2 Rule
- [`segmentation_agreement()`](https://cttir.github.io/tbimagR/dev/reference/segmentation_agreement.md)
  : Agreement Between Two Segmentations
- [`clean_lesion_mask()`](https://cttir.github.io/tbimagR/dev/reference/clean_lesion_mask.md)
  : Clean a Lesion Mask
- [`lesion_thickness()`](https://cttir.github.io/tbimagR/dev/reference/lesion_thickness.md)
  : Maximal Thickness of an Extra-axial Haematoma
- [`contusion_progression()`](https://cttir.github.io/tbimagR/dev/reference/contusion_progression.md)
  [`lesion_change()`](https://cttir.github.io/tbimagR/dev/reference/contusion_progression.md)
  : Haemorrhagic Progression of Contusion

## CT scores

- [`score_marshall()`](https://cttir.github.io/tbimagR/dev/reference/score_marshall.md)
  : Marshall CT Classification
- [`score_rotterdam()`](https://cttir.github.io/tbimagR/dev/reference/score_rotterdam.md)
  : Rotterdam CT Score
- [`score_helsinki()`](https://cttir.github.io/tbimagR/dev/reference/score_helsinki.md)
  : Helsinki CT Score
- [`score_stockholm()`](https://cttir.github.io/tbimagR/dev/reference/score_stockholm.md)
  [`stockholm_tsah_score()`](https://cttir.github.io/tbimagR/dev/reference/score_stockholm.md)
  : Stockholm CT Score
- [`score_fisher()`](https://cttir.github.io/tbimagR/dev/reference/score_fisher.md)
  : Fisher and Modified Fisher Grades
- [`score_graeb()`](https://cttir.github.io/tbimagR/dev/reference/score_graeb.md)
  : Graeb and Modified Graeb Scores for Intraventricular Haemorrhage

## Midline shift and ventricles

- [`compute_midline_shift()`](https://cttir.github.io/tbimagR/dev/reference/compute_midline_shift.md)
  : Midline Shift from Landmarks
- [`landmarks_template()`](https://cttir.github.io/tbimagR/dev/reference/landmarks_template.md)
  [`midline_shift_from_landmarks()`](https://cttir.github.io/tbimagR/dev/reference/landmarks_template.md)
  : Landmarks Table
- [`compute_evans_index()`](https://cttir.github.io/tbimagR/dev/reference/compute_evans_index.md)
  [`compute_bicaudate_index()`](https://cttir.github.io/tbimagR/dev/reference/compute_evans_index.md)
  : Ventricular Indices

## Reader tables

- [`reader_template()`](https://cttir.github.io/tbimagR/dev/reference/reader_template.md)
  [`validate_reader_scores()`](https://cttir.github.io/tbimagR/dev/reference/reader_template.md)
  [`score_all()`](https://cttir.github.io/tbimagR/dev/reference/reader_template.md)
  : Reader Scores: Template, Validation and All CT Scores at Once
- [`reader_agreement()`](https://cttir.github.io/tbimagR/dev/reference/reader_agreement.md)
  : Agreement Between Readers

## Skull stripping, registration and follow-up

Brain masks for head CT, registration of scans to each other, and change
maps over time. All in R.

- [`ct_brain_mask()`](https://cttir.github.io/tbimagR/dev/reference/ct_brain_mask.md)
  [`skull_strip()`](https://cttir.github.io/tbimagR/dev/reference/ct_brain_mask.md)
  : Brain Mask and Skull Stripping for Head CT
- [`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md)
  : Register One Image to Another
- [`apply_transform()`](https://cttir.github.io/tbimagR/dev/reference/apply_transform.md)
  : Apply a Registration to Another Image
- [`affine_parameters()`](https://cttir.github.io/tbimagR/dev/reference/affine_parameters.md)
  : Size, Rotation and Translation of an Affine Transform
- [`register_longitudinal()`](https://cttir.github.io/tbimagR/dev/reference/register_longitudinal.md)
  : Align All Scans of a Patient to One Reference Scan
- [`lesion_change_map()`](https://cttir.github.io/tbimagR/dev/reference/lesion_change_map.md)
  : Map of New, Stable and Resolved Lesion Voxels

## Segmentation and registration tools

Wrappers for optional external tools and Python packages. None is needed
for the R functions.

- [`check_blastct()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`check_synthseg()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`check_totalseg()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`check_dcm2niix()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`check_pydicom()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`tbi_tools()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  : Check Whether the External Tools Are Installed
- [`tbi_python()`](https://cttir.github.io/tbimagR/dev/reference/tbi_python.md)
  : Optional Python Packages
- [`blastct_segment()`](https://cttir.github.io/tbimagR/dev/reference/blastct_segment.md)
  : Segment TBI Lesions on Head CT with BLAST-CT
- [`totalseg_bleed()`](https://cttir.github.io/tbimagR/dev/reference/totalseg_bleed.md)
  [`totalseg_brain()`](https://cttir.github.io/tbimagR/dev/reference/totalseg_bleed.md)
  [`totalseg_brain_mask()`](https://cttir.github.io/tbimagR/dev/reference/totalseg_bleed.md)
  : Segment Intracerebral Haemorrhage and Brain Structures with
  TotalSegmentator
- [`synthstrip_brain()`](https://cttir.github.io/tbimagR/dev/reference/synthstrip_brain.md)
  : Strip the Skull with SynthStrip
- [`synthseg_parcellate()`](https://cttir.github.io/tbimagR/dev/reference/synthseg_parcellate.md)
  : Segment Brain Structures with SynthSeg
- [`check_registration_tools()`](https://cttir.github.io/tbimagR/dev/reference/check_registration_tools.md)
  : Check the Optional Registration Tools
- [`synthmorph_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md)
  [`synthmorph_apply()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md)
  [`ants_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md)
  [`ants_apply()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md)
  [`antspy_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md)
  [`antspy_apply()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md)
  : Registration with External Tools: SynthMorph, ANTs and ANTsPy

## DICOM tools

Header reading, metadata extraction and anonymisation in R (‘pydicom’
optional); NIfTI conversion with ‘dcm2niix’.

- [`read_dicom_header()`](https://cttir.github.io/tbimagR/dev/reference/read_dicom_header.md)
  [`dicom_value()`](https://cttir.github.io/tbimagR/dev/reference/read_dicom_header.md)
  : Read a DICOM Header in R
- [`check_blastct()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`check_synthseg()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`check_totalseg()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`check_dcm2niix()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`check_pydicom()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  [`tbi_tools()`](https://cttir.github.io/tbimagR/dev/reference/check_tools.md)
  : Check Whether the External Tools Are Installed
- [`extract_dicom_metadata()`](https://cttir.github.io/tbimagR/dev/reference/extract_dicom_metadata.md)
  : Extract DICOM Header Metadata
- [`anonymize_dicom()`](https://cttir.github.io/tbimagR/dev/reference/anonymize_dicom.md)
  : Anonymise DICOM Files
- [`convert_dcm2niix()`](https://cttir.github.io/tbimagR/dev/reference/convert_dcm2niix.md)
  : Convert DICOM to NIfTI
- [`convert_batch()`](https://cttir.github.io/tbimagR/dev/reference/convert_batch.md)
  : Batch Convert DICOM to NIfTI

## Imaging registry and phases

- [`create_registry()`](https://cttir.github.io/tbimagR/dev/reference/create_registry.md)
  : Create an Imaging Registry from DICOM Metadata
- [`validate_registry()`](https://cttir.github.io/tbimagR/dev/reference/validate_registry.md)
  : Validate an Imaging Registry
- [`coverage_matrix()`](https://cttir.github.io/tbimagR/dev/reference/coverage_matrix.md)
  : Create a Modality Coverage Matrix
- [`plot_coverage()`](https://cttir.github.io/tbimagR/dev/reference/plot_coverage.md)
  : Plot Modality Coverage Matrix
- [`classify_phase()`](https://cttir.github.io/tbimagR/dev/reference/classify_phase.md)
  : Classify the TBI Phase from the Time Since Trauma
- [`phase_from_days()`](https://cttir.github.io/tbimagR/dev/reference/phase_from_days.md)
  : Classify the TBI Phase When Only the Dates Are Known
- [`classify_artifact()`](https://cttir.github.io/tbimagR/dev/reference/classify_artifact.md)
  : Classify the Image Artefact Grade

## Quality control

- [`create_qc_log()`](https://cttir.github.io/tbimagR/dev/reference/create_qc_log.md)
  : Create a QC Segmentation Log
- [`update_qc_log()`](https://cttir.github.io/tbimagR/dev/reference/update_qc_log.md)
  : Update a QC Log
- [`validate_qc_log()`](https://cttir.github.io/tbimagR/dev/reference/validate_qc_log.md)
  : Validate a QC Log
- [`apply_qc()`](https://cttir.github.io/tbimagR/dev/reference/apply_qc.md)
  : Apply Explicit Segmentation QC Decisions to a Registry
- [`filter_evaluable()`](https://cttir.github.io/tbimagR/dev/reference/filter_evaluable.md)
  : Filter to Evaluable Imaging Sessions
- [`log_exclusion()`](https://cttir.github.io/tbimagR/dev/reference/log_exclusion.md)
  : Log an Exclusion Step
- [`integrity_summary()`](https://cttir.github.io/tbimagR/dev/reference/integrity_summary.md)
  : Print Data Integrity Summary

## Plots, theme and palettes

- [`plot_slice()`](https://cttir.github.io/tbimagR/dev/reference/plot_slice.md)
  : Plot an Image Slice with an Optional Lesion Mask
- [`plot_orthogonal()`](https://cttir.github.io/tbimagR/dev/reference/plot_orthogonal.md)
  : Three Linked Orthogonal Slice Views
- [`plot_midline()`](https://cttir.github.io/tbimagR/dev/reference/plot_midline.md)
  : Plot Midline Landmarks and Their Measured Displacement
- [`plot_abc2()`](https://cttir.github.io/tbimagR/dev/reference/plot_abc2.md)
  : Show the Calipers Used by the ABC/2 Estimate
- [`lesion_mesh()`](https://cttir.github.io/tbimagR/dev/reference/lesion_mesh.md)
  : Reconstruct the Exact Boundary of Labelled Voxels
- [`plot_lesion_3d()`](https://cttir.github.io/tbimagR/dev/reference/plot_lesion_3d.md)
  : Draw a Shaded Static View of Lesion Surfaces
- [`view_lesions()`](https://cttir.github.io/tbimagR/dev/reference/view_lesions.md)
  : Explore Linked Slices and Lesion Surfaces Offline
- [`plot_montage()`](https://cttir.github.io/tbimagR/dev/reference/plot_montage.md)
  : Montage of Several Slices
- [`plot_checkerboard()`](https://cttir.github.io/tbimagR/dev/reference/plot_checkerboard.md)
  : Checkerboard of Two Images
- [`plot_difference()`](https://cttir.github.io/tbimagR/dev/reference/plot_difference.md)
  : Difference of Two Images
- [`plot_lesion_volumes()`](https://cttir.github.io/tbimagR/dev/reference/plot_lesion_volumes.md)
  : Plot Lesion Volumes
- [`pal_lesion()`](https://cttir.github.io/tbimagR/dev/reference/pal_lesion.md)
  [`scale_colour_lesion()`](https://cttir.github.io/tbimagR/dev/reference/pal_lesion.md)
  [`scale_fill_lesion()`](https://cttir.github.io/tbimagR/dev/reference/pal_lesion.md)
  : Lesion Colour Palette and Scales
- [`theme_tbi()`](https://cttir.github.io/tbimagR/dev/reference/theme_tbi.md)
  : TBI Publication Theme
- [`plot_violin_box()`](https://cttir.github.io/tbimagR/dev/reference/plot_violin_box.md)
  : Violin + Box Plot
- [`plot_spaghetti()`](https://cttir.github.io/tbimagR/dev/reference/plot_spaghetti.md)
  : Spaghetti Plot
- [`plot_forest()`](https://cttir.github.io/tbimagR/dev/reference/plot_forest.md)
  : Forest Plot
- [`scale_colour_artifact()`](https://cttir.github.io/tbimagR/dev/reference/scale_artifact.md)
  [`scale_fill_artifact()`](https://cttir.github.io/tbimagR/dev/reference/scale_artifact.md)
  : Colour and Fill Scales for Artefact Grades
- [`scale_colour_modality()`](https://cttir.github.io/tbimagR/dev/reference/scale_modality.md)
  [`scale_fill_modality()`](https://cttir.github.io/tbimagR/dev/reference/scale_modality.md)
  : Colour and Fill Scales for Imaging Modalities
- [`scale_colour_phase()`](https://cttir.github.io/tbimagR/dev/reference/scale_phase.md)
  [`scale_fill_phase()`](https://cttir.github.io/tbimagR/dev/reference/scale_phase.md)
  : Colour and Fill Scales for TBI Phases
- [`pal_artifact`](https://cttir.github.io/tbimagR/dev/reference/pal_artifact.md)
  : Artefact Grade Colour Palette
- [`pal_modality`](https://cttir.github.io/tbimagR/dev/reference/pal_modality.md)
  : Modality Colour Palette
- [`pal_phase`](https://cttir.github.io/tbimagR/dev/reference/pal_phase.md)
  : TBI Phase Colour Palette

## Teaching data and open datasets

- [`tbi_example()`](https://cttir.github.io/tbimagR/dev/reference/tbi_example.md)
  [`tbi_example_truth()`](https://cttir.github.io/tbimagR/dev/reference/tbi_example.md)
  : Example Head CT Phantoms
- [`tbi_datasets()`](https://cttir.github.io/tbimagR/dev/reference/tbi_datasets.md)
  : Imaging Datasets for TBI Research and Teaching
- [`download_dataset()`](https://cttir.github.io/tbimagR/dev/reference/download_dataset.md)
  : Download an Open Dataset
- [`tbi_cache_dir()`](https://cttir.github.io/tbimagR/dev/reference/tbi_cache_dir.md)
  : Cache Folder of tbimagR

## Projects, pipeline and export

- [`tbi_create_project()`](https://cttir.github.io/tbimagR/dev/reference/tbi_create_project.md)
  : Create a New TBI CT/MRI Analysis Project
- [`tbi_run_pipeline()`](https://cttir.github.io/tbimagR/dev/reference/tbi_run_pipeline.md)
  [`tbi_plan_pipeline()`](https://cttir.github.io/tbimagR/dev/reference/tbi_run_pipeline.md)
  : Plan the TBI Analysis Pipeline
- [`tbi_pipeline_status()`](https://cttir.github.io/tbimagR/dev/reference/tbi_pipeline_status.md)
  : Get Pipeline Status
- [`export_bids_derivatives()`](https://cttir.github.io/tbimagR/dev/reference/export_bids_derivatives.md)
  : Export a Lesion Mask as a BIDS Derivative
- [`cde_dictionary()`](https://cttir.github.io/tbimagR/dev/reference/cde_dictionary.md)
  : Map tbimagR Columns to TBI Common Data Element Concepts
- [`save_fig()`](https://cttir.github.io/tbimagR/dev/reference/save_fig.md)
  : Save Figure with Standard Conventions
- [`save_table()`](https://cttir.github.io/tbimagR/dev/reference/save_table.md)
  : Save Table as Excel
- [`save_rds()`](https://cttir.github.io/tbimagR/dev/reference/save_rds.md)
  : Save R Object as RDS
