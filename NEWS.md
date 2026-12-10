# tbimagR 0.2.0

* Skull stripping of head CT in R: `ct_brain_mask()` (thresholds and morphology after Muschelli et al. 2015; keeps haematomas next to the skull) and `skull_strip()`.
* Registration: `register_images()` (rigid, affine, nonlinear; NiftyReg in R via the suggested package 'RNiftyReg'), `apply_transform()` for further images and masks, `affine_parameters()` to read off rotation and translation.
* Follow-up: `register_longitudinal()` aligns all scans of a patient to one reference scan and carries the lesion masks; `lesion_change_map()` maps new, stable and resolved lesion voxels.
* New phantom `ct_marshall2_followup`: the contusion has grown and the head was moved by a known rigid transform (`tbi_example_truth("movement")`).
* Plots: `plot_montage()`, `plot_checkerboard()` and `plot_difference()`; new vignette "Following Lesions Over Time".
* DICOM in R: `read_dicom_header()`; `extract_dicom_metadata()` and `anonymize_dicom()` now run in R by default (`engine = "r"`), with 'pydicom' as an optional engine. Both engines give the same metadata.
* Optional connections to more tools and Python: `synthmorph_register()`, `ants_register()`, `antspy_register()` (ANTsPy), their `*_apply()` functions, `check_registration_tools()`, `totalseg_brain_mask()`, and `tbi_python()`, which lists the relevant Python packages with the R function for the same job. Python is never required.

# tbimagR 0.1.0

First release.

* Images: `read_image()`, `write_image()` and voxel/world coordinates on top of RNifti.
* Lesion metrics: volumes with connected components, ABC/2 next to the voxel volume, extra-axial thickness, contusion progression with an explicit definition.
* CT scores: Marshall, Rotterdam, Helsinki, Stockholm, Fisher (and modified Fisher), Graeb (and modified Graeb).
* Midline shift from landmarks; Evans and bicaudate indices.
* Reader tables with validation, all scores at once, and reader agreement (quadratic weighted kappa, ICC(2,1)).
* Registry with hours since trauma and TBI phases (hyperacute, acute, subacute, chronic); quality-control logs and integrity checks adapted from scimagR.
* Wrappers for BLAST-CT, TotalSegmentator, SynthStrip and SynthSeg, with tool checks.
* Three synthetic head CT phantoms (Marshall II, IV, VI) with ground truth; slice plots with CT windows and a lesion palette.
* BIDS derivative export and a mapping to the TBI common data element concepts.
* Catalogue of 24 CT and MRI datasets with access route and licence; downloads for the openly licensed ones.
