# Registration with External Tools: SynthMorph, ANTs and ANTsPy

Low-level wrappers for registration engines outside R. They are
optional:
[`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md)
works without any of them with its default engine (NiftyReg in R). Each
wrapper writes its files into `output_dir` and returns the path of the
registered image with the transform as attribute `transform`, or `NA`
with a warning when the tool fails.

## Usage

``` r
synthmorph_register(
  moving,
  fixed,
  output_dir = NULL,
  type = c("rigid", "affine", "deform", "joint"),
  threads = NULL,
  gpu = FALSE,
  overwrite = FALSE,
  verbose = TRUE
)

synthmorph_apply(
  transform,
  image,
  output,
  interpolation = c("linear", "nearest"),
  verbose = TRUE
)

ants_register(
  moving,
  fixed,
  output_dir = NULL,
  type = c("r", "a", "s"),
  threads = NULL,
  overwrite = FALSE,
  verbose = TRUE
)

ants_apply(
  image,
  reference,
  transform,
  output,
  interpolation = c("linear", "label"),
  verbose = TRUE
)

antspy_register(
  moving,
  fixed,
  output_dir = NULL,
  type = c("Rigid", "Affine", "SyN"),
  python = Sys.getenv("PYTHON_BIN", "python3"),
  overwrite = FALSE,
  verbose = TRUE
)

antspy_apply(
  image,
  reference,
  transform,
  output,
  interpolation = c("linear", "label"),
  python = Sys.getenv("PYTHON_BIN", "python3"),
  verbose = TRUE
)
```

## Arguments

- moving, fixed:

  Character. Paths of the moving and fixed images (`.nii` or `.nii.gz`).

- output_dir:

  Character. Folder for the outputs. Default: the folder of `moving`.

- type:

  Character. Transform type, see Details.

- threads:

  Integer or `NULL`. Number of threads.

- gpu:

  Logical. Use the GPU (SynthMorph only). Default `FALSE`.

- overwrite:

  Logical. Run again if the output exists. Default `FALSE`: reuse
  requires the complete output set and a matching
  `<output>.tbimagr-run.rds` receipt. Outputs from older versions
  without receipts need a new output directory or explicit
  `overwrite = TRUE`. Replacement runs preserve and restore previous
  outputs on failure; requested transforms must be produced by the
  current run. Output locks prevent concurrent writes to the same
  artifacts.

- verbose:

  Logical. Show the command. Default `TRUE`.

- transform:

  Character. Transform file(s) from a `*_register()` call.

- image:

  Character. Path of the image to transform.

- output:

  Character. Path of the transformed image.

- interpolation:

  Character. `"linear"` for images, `"nearest"` (or `"label"`) for masks
  and label maps.

- reference:

  Character. Image that defines the output grid (the fixed image of the
  registration).

- python:

  Character. Python executable for ANTsPy. Default: the `PYTHON_BIN`
  environment variable or `"python3"`.

## Value

The `*_register()` functions: path of the registered image with
attribute `transform` (path or paths of the transform files), or `NA`.
The `*_apply()` functions: path of the output image, or `NA`.

## Details

- `synthmorph_register()`: FreeSurfer `mri_synthmorph register`
  (Hoffmann et al. 2022). Models `"rigid"`, `"affine"`, `"deform"` and
  `"joint"` (affine + deformable). Linear transforms are written as
  `.lta`, deformable ones as `.nii.gz`. The developers demonstrate CT by
  clipping the HU scale; check the result visually.

- `ants_register()`: `antsRegistrationSyNQuick.sh` from ANTs (Avants et
  al. 2008). Types `"r"` rigid, `"a"` rigid + affine, `"s"` rigid +
  affine + SyN.

- `antspy_register()`: the same algorithms from Python with ANTsPy
  (`pip install antspyx`), run as a subprocess with the script shipped
  in `inst/python/`. Python is never needed by tbimagR itself.

- `synthmorph_apply()`, `ants_apply()` and `antspy_apply()` apply saved
  transforms to further images, with nearest-neighbour (label)
  interpolation for masks.

## References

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

[`register_images()`](https://cttir.github.io/tbimagR/dev/reference/register_images.md),
[`check_registration_tools()`](https://cttir.github.io/tbimagR/dev/reference/check_registration_tools.md)

## Examples

``` r
# These wrappers need the tools; tbi_tools() shows what is installed.
check_registration_tools(verbose = FALSE)
```
