# Register One Image to Another

Aligns a moving image (e.g. a follow-up CT) to a fixed image (e.g. the
baseline CT of the same patient), so that both can be compared voxel by
voxel. The result holds the moving image resampled into the grid of the
fixed image and the transform, which
[`apply_transform()`](https://cttir.github.io/tbimagR/dev/reference/apply_transform.md)
applies to other images in the moving space, such as lesion masks.

## Usage

``` r
register_images(
  moving,
  fixed,
  type = c("rigid", "affine", "nonlinear"),
  method = c("niftyreg", "synthmorph", "ants", "antspy"),
  fixed_mask = NULL,
  moving_mask = NULL,
  output_dir = NULL,
  threads = getOption("tbimagR.threads", 1L),
  verbose = FALSE,
  pixdim = NULL,
  estimate_mm = NULL,
  symmetric = TRUE
)
```

## Arguments

- moving, fixed:

  Images: `tbi_image`, NIfTI paths, or arrays (then `pixdim` is needed).

- type:

  Character. `"rigid"` (default), `"affine"` or `"nonlinear"`.

- method:

  Character. `"niftyreg"` (default), `"synthmorph"`, `"ants"` or
  `"antspy"`.

- fixed_mask, moving_mask:

  Optional masks in the grid of `fixed` and `moving` (niftyreg only).

- output_dir:

  Character. Folder for the files of the external tools (`"synthmorph"`,
  `"ants"`, `"antspy"`). Default: a temporary folder.

- threads:

  Integer. Number of threads. Default: the option `tbimagR.threads`,
  else 1 (NiftyReg gains little from more threads on head CT). External
  tools use their own default unless `threads` is given.

- verbose:

  Logical. Show the tool output. Default `FALSE`.

- pixdim:

  Numeric vector of length 3 (mm), for plain arrays.

- estimate_mm:

  Numeric or `NULL`. With `"niftyreg"`: estimate the rigid or affine
  transform (for `"nonlinear"`, its affine start) on copies of the
  images block-averaged to voxels of about this size, then apply it to
  the original images. Rigid and affine transforms act in world space,
  so this changes the result very little and makes registration of
  thin-slice CT (e.g. 0.5 mm, 512 x 512 x 300) many times faster; 2 mm
  is a good choice there. On two CQ500 scans (0.5 x 0.5 x 0.6 mm) the
  affine registration took 178 s at full resolution and 38 s with
  `estimate_mm = 2`, with brain-mask Dice 0.929 and 0.918 after
  registration. `NULL` (default) uses the full resolution.

- symmetric:

  Logical. With `"niftyreg"`: symmetric registration (default `TRUE`),
  which is more robust but resamples both images in every iteration.

## Value

An object of class `tbi_registration`: a list with `image` (the moving
image in the fixed grid, a `tbi_image`), `transform` (for `"niftyreg"`
the 'RNiftyReg' transform, otherwise the paths of the transform files),
`method`, `type`, `fixed` (the fixed image header, used as reference
grid) and `affine` (the 4 x 4 world-space matrix for rigid and affine
registrations with niftyreg, else `NULL`).

## Details

Three engines are available:

- `"niftyreg"` (default): NiftyReg inside R via the 'RNiftyReg' package
  (block matching for rigid and affine, Modat et al. 2014; free-form
  deformation for nonlinear, Modat et al. 2010). No external tool
  needed.

- `"synthmorph"`: FreeSurfer's learned, contrast-agnostic registration
  (Hoffmann et al. 2022), see
  [`synthmorph_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md).

- `"ants"`: ANTs SyN (Avants et al. 2008), see
  [`ants_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md).

- `"antspy"`: the ANTs algorithms from Python (ANTsPy,
  `pip install antspyx`), run as a subprocess, see
  [`antspy_register()`](https://cttir.github.io/tbimagR/dev/reference/registration_tools.md).

Only `"niftyreg"` is needed for the full functionality of tbimagR; the
other engines are optional and never required.

**Which type?** Scans of the same patient are best aligned with a rigid
transform (6 parameters: the head moved, the skull did not change
shape). Use `"affine"` between scanners or patients, and `"nonlinear"`
only when anatomy truly differs, e.g. to an atlas: a nonlinear transform
can also shrink or grow lesions, which hides the change you want to
measure.

For CT, skull and scalp dominate a rigid registration, which is usually
what is wanted for the same patient. Masks (`fixed_mask`, e.g. from
[`ct_brain_mask()`](https://cttir.github.io/tbimagR/dev/reference/ct_brain_mask.md))
restrict the cost function to the brain.

## References

Modat M, Ridgway GR, Taylor ZA, et al. (2010). Fast free-form
deformation using graphics processing units. *Computer Methods and
Programs in Biomedicine* 98(3):278–284.
[doi:10.1016/j.cmpb.2009.09.002](https://doi.org/10.1016/j.cmpb.2009.09.002)

Modat M, Cash DM, Daga P, et al. (2014). Global image registration using
a symmetric block-matching approach. *Journal of Medical Imaging*
1(2):024003.
[doi:10.1117/1.JMI.1.2.024003](https://doi.org/10.1117/1.JMI.1.2.024003)

Hoffmann M, Billot B, Greve DN, et al. (2022). SynthMorph: learning
contrast-invariant registration without acquired images. *IEEE
Transactions on Medical Imaging* 41(3):543–558.
[doi:10.1109/TMI.2021.3116879](https://doi.org/10.1109/TMI.2021.3116879)

Avants BB, Epstein CL, Grossman M, Gee JC (2008). Symmetric
diffeomorphic image registration with cross-correlation: evaluating
automated labeling of elderly and neurodegenerative brain. *Medical
Image Analysis* 12(1):26–41.
[doi:10.1016/j.media.2007.06.004](https://doi.org/10.1016/j.media.2007.06.004)

## See also

[`apply_transform()`](https://cttir.github.io/tbimagR/dev/reference/apply_transform.md),
[`register_longitudinal()`](https://cttir.github.io/tbimagR/dev/reference/register_longitudinal.md),
[`lesion_change_map()`](https://cttir.github.io/tbimagR/dev/reference/lesion_change_map.md)

## Examples

``` r
# \donttest{
base <- tbi_example("ct_marshall2")
follow <- tbi_example("ct_marshall2_followup")
reg <- register_images(follow, base, type = "rigid")
reg
#> <tbi_registration>: rigid registration with niftyreg
#> Fixed grid: 96 x 114 x 48 voxels of 2 x 2 x 4 mm
#> Rotation (degrees about x, y, z): -3.89, 2.53, -7.79
#> Translation (mm): 1.52, -1.41, -1.29
mask <- apply_transform(tbi_example("ct_marshall2_followup", "mask"), reg)
lesion_volumes(mask)
#> # A tibble: 6 × 6
#>   label name   n_voxels volume_ml n_components largest_ml
#>   <int> <chr>     <int>     <dbl>        <int>      <dbl>
#> 1     1 EDH           0      0               0       0   
#> 2     2 SDH           0      0               0       0   
#> 3     3 IPH         412      6.59            1       6.59
#> 4     4 IVH           0      0               0       0   
#> 5     5 SAH           0      0               0       0   
#> 6     6 oedema      578      9.25            1       9.25
# }
```
