# Changelog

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
