# Changelog

## tbimagR 0.2.0

- Skull stripping of head CT in R:
  [`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md)
  (thresholds and morphology after Muschelli et al. 2015; keeps
  haematomas next to the skull) and
  [`skull_strip()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md).
- Registration:
  [`register_images()`](https://cttir.github.io/tbimagR/reference/register_images.md)
  (rigid, affine, nonlinear; NiftyReg in R via the suggested package
  ‘RNiftyReg’),
  [`apply_transform()`](https://cttir.github.io/tbimagR/reference/apply_transform.md)
  for further images and masks,
  [`affine_parameters()`](https://cttir.github.io/tbimagR/reference/affine_parameters.md)
  to read off rotation and translation.
- Follow-up:
  [`register_longitudinal()`](https://cttir.github.io/tbimagR/reference/register_longitudinal.md)
  aligns all scans of a patient to one reference scan and carries the
  lesion masks;
  [`lesion_change_map()`](https://cttir.github.io/tbimagR/reference/lesion_change_map.md)
  maps new, stable and resolved lesion voxels.
- New phantom `ct_marshall2_followup`: the contusion has grown and the
  head was moved by a known rigid transform
  (`tbi_example_truth("movement")`).
- Plots:
  [`plot_montage()`](https://cttir.github.io/tbimagR/reference/plot_montage.md),
  [`plot_checkerboard()`](https://cttir.github.io/tbimagR/reference/plot_checkerboard.md)
  and
  [`plot_difference()`](https://cttir.github.io/tbimagR/reference/plot_difference.md);
  new vignette “Following Lesions Over Time”.
- DICOM in R:
  [`read_dicom_header()`](https://cttir.github.io/tbimagR/reference/read_dicom_header.md);
  [`extract_dicom_metadata()`](https://cttir.github.io/tbimagR/reference/extract_dicom_metadata.md)
  and
  [`anonymize_dicom()`](https://cttir.github.io/tbimagR/reference/anonymize_dicom.md)
  now run in R by default (`engine = "r"`), with ‘pydicom’ as an
  optional engine. Both engines give the same metadata.
- Optional connections to more tools and Python:
  [`synthmorph_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md),
  [`ants_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md),
  [`antspy_register()`](https://cttir.github.io/tbimagR/reference/registration_tools.md)
  (ANTsPy), their `*_apply()` functions,
  [`check_registration_tools()`](https://cttir.github.io/tbimagR/reference/check_registration_tools.md),
  [`totalseg_brain_mask()`](https://cttir.github.io/tbimagR/reference/totalseg_bleed.md),
  and
  [`tbi_python()`](https://cttir.github.io/tbimagR/reference/tbi_python.md),
  which lists the relevant Python packages with the R function for the
  same job. Python is never required.

## tbimagR 0.1.0

First release.

- Images:
  [`read_image()`](https://cttir.github.io/tbimagR/reference/tbi_image.md),
  [`write_image()`](https://cttir.github.io/tbimagR/reference/tbi_image.md)
  and voxel/world coordinates on top of RNifti.
- Lesion metrics: volumes with connected components, ABC/2 next to the
  voxel volume, extra-axial thickness, contusion progression with an
  explicit definition.
- CT scores: Marshall, Rotterdam, Helsinki, Stockholm, Fisher (and
  modified Fisher), Graeb (and modified Graeb).
- Midline shift from landmarks; Evans and bicaudate indices.
- Reader tables with validation, all scores at once, and reader
  agreement (quadratic weighted kappa, ICC(2,1)).
- Registry with hours since trauma and TBI phases (hyperacute, acute,
  subacute, chronic); quality-control logs and integrity checks adapted
  from scimagR.
- Wrappers for BLAST-CT, TotalSegmentator, SynthStrip and SynthSeg, with
  tool checks.
- Three synthetic head CT phantoms (Marshall II, IV, VI) with ground
  truth; slice plots with CT windows and a lesion palette.
- BIDS derivative export and a mapping to the TBI common data element
  concepts.
- Catalogue of 24 CT and MRI datasets with access route and licence;
  downloads for the openly licensed ones.
