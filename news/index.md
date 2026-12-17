# Changelog

## tbimagR 0.4.0

- Expand regression coverage for rater-specific QC decisions, invalid QC
  identifiers, label-transform arguments and failed-output restoration.

- BIDS derivative exports compare canonical session directory paths so
  mixed Windows separators cannot bypass the identifier collision
  safeguard.

- NIfTI units are normalized to mm; paired operations enforce physical
  grids, sparse overlays preserve voxel size and external tools receive
  current data.

- DICOM handling traverses supported sequence encodings and reports
  incomplete batches; derivative exports detect identifier collisions
  and protect outputs.

- Reader agreement reports evaluable denominators and respects nominal
  classes. Mask cleaning accounts for clipping; exact nearest-neighbour
  searches bound surface-distance memory. Output reuse requires
  complete, matching receipts.

- New exact lesion meshes, static 3D plots and an optional offline
  linked viewer accompany orthogonal views, annotated midline
  measurements and ABC/2 calipers.

- The README and tutorials include reproducible figures, meaningful text
  alternatives and explicit limits on synthetic and recorded validation
  evidence.

## tbimagR 0.3.0

Refinement after a code and science audit and a test on real head CTs
(Seg-CQ500, StrokeColombia, BHSD, `dcm_qa_ct`).

### Bug fixes

- Slice plots now honour the image orientation: every image is put in
  RAS order with the new
  [`reorient_ras()`](https://cttir.github.io/tbimagR/reference/reorient_ras.md)
  before plotting, so the patient’s right is on the left of the picture
  also for LAS-stored files (FSL style, most CQ500 scans). Letters at
  the panel edges show the orientation. Before, such images were shown
  left-right mirrored.
- [`reader_agreement()`](https://cttir.github.io/tbimagR/reference/reader_agreement.md)
  ordered numeric scores as text, which gave a wrong weighted kappa for
  Helsinki, Graeb and other scores with negative or two-digit values.
  Numeric scores are now ordered numerically.
- [`anonymize_dicom()`](https://cttir.github.io/tbimagR/reference/anonymize_dicom.md)
  follows the people and places part of the DICOM PS3.15 Basic Profile
  in both engines: identifiers are removed at every sequence depth
  (other patient IDs, request attributes, admission ID, requesting
  physician, military rank, comments, and more), private tags and group
  lengths are dropped at every depth, `PatientIdentityRemoved` is set,
  and DICOMDIR files are reported instead of left silently. Dates and
  UIDs are kept and documented as such.
- [`read_image()`](https://cttir.github.io/tbimagR/reference/tbi_image.md)
  takes the sform when set (as nibabel and FSL do), derives the voxel
  size from it (with the slice spacing perpendicular to the slice plane,
  so a gantry tilt keeps the right voxel volume), drops trailing
  singleton dimensions, pads 2D images and refuses 4D images unless
  `volume` picks one.
  [`write_image()`](https://cttir.github.io/tbimagR/reference/tbi_image.md)
  keeps sheared affines exactly.
- `as_tbi_image(x, affine = )` takes the voxel size from the affine;
  ABC/2, thickness and plots no longer use a default of 1 mm.
- `apply_transform(interpolation = "auto")` recognises label maps with
  any number of labels (e.g. SynthSeg), so they are resampled by nearest
  neighbour.
- [`filter_evaluable()`](https://cttir.github.io/tbimagR/reference/filter_evaluable.md)
  keeps all modalities by default; before, CT-only sessions were
  dropped.
- [`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md)
  limits the growth step to `extra_mm` on every axis (before, up to
  three slices on 5 mm CT).
- [`lesion_volumes()`](https://cttir.github.io/tbimagR/reference/lesion_volumes.md)
  refuses non-integer mask values;
  [`register_longitudinal()`](https://cttir.github.io/tbimagR/reference/register_longitudinal.md)
  refuses unnamed masks;
  [`lesion_change_map()`](https://cttir.github.io/tbimagR/reference/lesion_change_map.md)
  checks that both masks share the grid.
- Every error and warning now has a `tbimagR_*` condition class.

### Changes

- [`contusion_progression()`](https://cttir.github.io/tbimagR/reference/contusion_progression.md)
  gains the presets `"pct33"`, `"pct33_or_6ml"`, `"pct33_or_12.5ml"`
  (Dowlatshahi et al. 2011) and `"abs5"`, and `strict = TRUE` for “more
  than” definitions. A new lesion counts as progression only if it
  reaches an absolute threshold, when one is set.
- [`ct_brain_mask()`](https://cttir.github.io/tbimagR/reference/ct_brain_mask.md)
  refines the mask at full resolution up to the inner table, and keeps
  large brain parts that erosion splits off inside the skull (thin
  slabs). Dice with the Seg-CQ500 brain masks rose from 0.963 to 0.983;
  on BHSD the share of subdural haematomas fully inside the mask rose
  from 27 % to 94 %, of epidural ones from 43 % to 91 %, at no extra run
  time.
- New
  [`segmentation_agreement()`](https://cttir.github.io/tbimagR/reference/segmentation_agreement.md):
  Dice, Jaccard, HD95, average surface distance, normalised surface Dice
  and volume difference between two masks (Metrics Reloaded).
- New
  [`clean_lesion_mask()`](https://cttir.github.io/tbimagR/reference/clean_lesion_mask.md):
  removes components below a volume per label and clips to a brain mask,
  with a record of what was removed.
- [`register_images()`](https://cttir.github.io/tbimagR/reference/register_images.md)
  gains `estimate_mm`, which estimates rigid and affine transforms (and
  the affine start of a nonlinear one) on block-averaged copies and
  applies them to the original images: much faster on thin-slice CT.
  `symmetric` can be switched off.
  [`affine_parameters()`](https://cttir.github.io/tbimagR/reference/affine_parameters.md)
  takes a registration directly.
- Dataset catalogue: StrokeColombia, STBI (serial TBI CT with outcome,
  embargoed until mid-2027), `dcm_qa_ct` and the Rorden CT template
  added; CQ500 now via its Hugging Face mirror, BHSD with its new
  location and licence note, PhysioNet CT-ICH access updated.
- [`score_all()`](https://cttir.github.io/tbimagR/reference/reader_template.md)
  uses an optional `suprasellar` column for the Helsinki score (Raj et
  al. grade the suprasellar cistern), with `cisterns` as proxy.
- Documentation: bicaudate index after Barr et al. (1978) with the
  outer-table width; nonlinear registration cites Modat et al. (2010);
  midline shift relates to the A/2 - B measurement; ABC/2 notes on B and
  on the unweighted rule; the CT brain mask cites its own validation
  instead of claiming Muschelli’s validated pipeline; epidural
  thresholds of the BTF guideline.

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
