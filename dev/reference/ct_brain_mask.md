# Brain Mask and Skull Stripping for Head CT

`ct_brain_mask()` finds the intracranial space on a non-contrast head CT
with Hounsfield-unit thresholds and morphology, without external tools.
`skull_strip()` applies a brain mask to an image. For MRI, or as a
learned alternative on CT, use
[`synthstrip_brain()`](https://cttir.github.io/tbimagR/dev/reference/synthstrip_brain.md)
(FreeSurfer).

## Usage

``` r
ct_brain_mask(
  img,
  brain_hu = c(0, 100),
  bone_hu = 300,
  erode_mm = 4,
  extra_mm = 6,
  grid_mm = 2,
  pixdim = NULL
)

skull_strip(img, mask, fill = NA, pixdim = NULL)
```

## Arguments

- img:

  A head CT in Hounsfield units: a `tbi_image`, a NIfTI path, or an
  array (then `pixdim` is needed).

- brain_hu:

  Numeric vector of length 2. HU range of intracranial tissue. Default
  `c(0, 100)`.

- bone_hu:

  Numeric. HU at or above which a voxel is bone. Default 300.

- erode_mm:

  Numeric. Radius (mm) of the opening that separates the brain from
  extracranial soft tissue. Default 4.

- extra_mm:

  Numeric. Distance (mm) the mask may grow through candidate tissue
  after the opening. Default 6.

- grid_mm:

  Numeric. Spacing (mm) of the coarse working grid. Default 2. Use the
  voxel size or less to work on the full grid (slower).

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

- mask:

  A brain mask in the grid of `img` (non-zero = brain), e.g. from
  `ct_brain_mask()` or
  [`synthstrip_brain()`](https://cttir.github.io/tbimagR/dev/reference/synthstrip_brain.md).

- fill:

  Value for voxels outside the mask. Default `NA`; use e.g. `-1024` to
  keep a valid CT.

## Value

`ct_brain_mask()`: a `tbi_image` with 1 inside the brain mask and 0
outside, in the grid of `img`.

`skull_strip()`: `img` with voxels outside the mask set to `fill`.

## Details

The method uses the 0 to 100 HU brain window of Muschelli et al. (2015);
their validated pipeline then smooths the image and runs FSL BET, while
the morphological steps below are tbimagR's own. They were validated
against the expert brain masks of Seg-CQ500 (51 scans: median Dice
0.983, haemorrhage coverage 1.000; see the package's `validation/`
folder on GitHub). The steps:

1.  The image is reduced to a coarse grid (`grid_mm`, default 2 mm) by
    block averaging, which makes the steps below fast and robust to
    noise.

2.  Bone is everything at or above `bone_hu` (default 300 HU). The head
    is the largest connected part above -500 HU.

3.  Candidate tissue is head tissue in `brain_hu` (default 0 to 100 HU:
    CSF, brain, oedema and fresh blood) that is not bone.

4.  Opening: the candidate is eroded by `erode_mm` (default 4 mm) to cut
    the thin bridges through the skull base and orbits; the largest
    connected part is kept, together with other large parts that lie
    inside the bone ring (thin slabs can split the brain), and the
    result is dilated back and limited to the candidate again.

5.  The result grows by up to `extra_mm` (default 6 mm) through
    candidate tissue only, so it reaches the inner table of the skull
    and includes thin extra-axial collections without crossing bone.

6.  Holes are filled (e.g. calcified choroid plexus) and the mask is
    taken back to the full grid, where bone voxels are removed once
    more.

7.  At full resolution the mask grows by up to one coarse block through
    tissue, so it ends at the inner table rather than up to one block
    short of it. On 51 Seg-CQ500 scans this raised the median Dice with
    the reference brain mask from 0.965 to 0.983, and it keeps thin
    subdural and epidural collections inside the mask.

Extra-axial haematomas lie inside the skull and are part of the mask;
that is intended, so that lesion masks stay inside it. Check every mask
visually, e.g. `plot_slice(ct, mask)`: images with large skull defects
(craniectomy), strong metal artefacts or a cut-off field of view can
fail.

## References

Muschelli J, Ullman NL, Mould WA, et al. (2015). Validated automatic
brain extraction of head CT images. *NeuroImage* 114:379–385.
[doi:10.1016/j.neuroimage.2015.03.074](https://doi.org/10.1016/j.neuroimage.2015.03.074)

## See also

[`synthstrip_brain()`](https://cttir.github.io/tbimagR/dev/reference/synthstrip_brain.md),
[`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md)

## Examples

``` r
ct <- read_image(tbi_example("ct_marshall6"))
brain <- ct_brain_mask(ct)
sum(brain$data) * prod(brain$pixdim) / 1000   # mL
#> [1] 1435.456
stripped <- skull_strip(ct, brain)
plot_slice(stripped)
```
