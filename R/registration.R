#' Register One Image to Another
#'
#' Aligns a moving image (e.g. a follow-up CT) to a fixed image (e.g. the
#' baseline CT of the same patient), so that both can be compared voxel by
#' voxel. The result holds the moving image resampled into the grid of the
#' fixed image and the transform, which [apply_transform()] applies to other
#' images in the moving space, such as lesion masks.
#'
#' Three engines are available:
#'
#' - `"niftyreg"` (default): NiftyReg inside R via the 'RNiftyReg' package
#'   (block matching for rigid and affine, Modat et al. 2014; free-form
#'   deformation for nonlinear, Modat et al. 2010). No external tool
#'   needed.
#' - `"synthmorph"`: FreeSurfer's learned, contrast-agnostic registration
#'   (Hoffmann et al. 2022), see [synthmorph_register()].
#' - `"ants"`: ANTs SyN (Avants et al. 2008), see [ants_register()].
#' - `"antspy"`: the ANTs algorithms from Python (ANTsPy, `pip install
#'   antspyx`), run as a subprocess, see [antspy_register()].
#'
#' Only `"niftyreg"` is needed for the full functionality of tbimagR; the
#' other engines are optional and never required.
#'
#' **Which type?** Scans of the same patient are best aligned with a rigid
#' transform (6 parameters: the head moved, the skull did not change shape).
#' Use `"affine"` between scanners or patients, and `"nonlinear"` only when
#' anatomy truly differs, e.g. to an atlas: a nonlinear transform can also
#' shrink or grow lesions, which hides the change you want to measure.
#'
#' For CT, skull and scalp dominate a rigid registration, which is usually
#' what is wanted for the same patient. Masks (`fixed_mask`, e.g. from
#' [ct_brain_mask()]) restrict the cost function to the brain.
#'
#' @param moving,fixed Images: `tbi_image`, NIfTI paths, or arrays (then
#'   `pixdim` is needed).
#' @param type Character. `"rigid"` (default), `"affine"` or `"nonlinear"`.
#' @param method Character. `"niftyreg"` (default), `"synthmorph"`,
#'   `"ants"` or `"antspy"`.
#' @param fixed_mask,moving_mask Optional masks in the grid of `fixed` and
#'   `moving` (niftyreg only).
#' @param output_dir Character. Folder for the files of the external tools
#'   (`"synthmorph"`, `"ants"`, `"antspy"`). Default: a temporary folder.
#' @param threads Integer. Number of threads. Default: the option
#'   `tbimagR.threads`, else 1 (NiftyReg gains little from more threads on
#'   head CT). External tools use their own default unless `threads` is
#'   given.
#' @param verbose Logical. Show the tool output. Default `FALSE`.
#' @param estimate_mm Numeric or `NULL`. With `"niftyreg"`: estimate the
#'   rigid or affine transform (for `"nonlinear"`, its affine start) on
#'   copies of the images block-averaged to voxels of about this size, then
#'   apply it to the original images. Rigid and affine transforms act in
#'   world space, so this changes the result very little and makes
#'   registration of thin-slice CT (e.g. 0.5 mm, 512 x 512 x 300) many
#'   times faster; 2 mm is a good choice there. On two CQ500 scans
#'   (0.5 x 0.5 x 0.6 mm) the affine registration took 178 s at full
#'   resolution and 38 s with `estimate_mm = 2`, with brain-mask Dice 0.929
#'   and 0.918 after registration. `NULL` (default) uses the full resolution.
#' @param symmetric Logical. With `"niftyreg"`: symmetric registration
#'   (default `TRUE`), which is more robust but resamples both images in
#'   every iteration.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return An object of class `tbi_registration`: a list with `image` (the
#'   moving image in the fixed grid, a `tbi_image`), `transform` (for
#'   `"niftyreg"` the 'RNiftyReg' transform, otherwise the paths of the
#'   transform files), `method`, `type`, `fixed` (the fixed image header,
#'   used as reference grid) and `affine` (the 4 x 4 world-space matrix for
#'   rigid and affine registrations with niftyreg, else `NULL`).
#' @references Modat M, Ridgway GR, Taylor ZA, et al. (2010). Fast
#'   free-form deformation using graphics processing units. *Computer
#'   Methods and Programs in Biomedicine* 98(3):278--284.
#'   \doi{10.1016/j.cmpb.2009.09.002}
#'
#'   Modat M, Cash DM, Daga P, et al. (2014). Global image
#'   registration using a symmetric block-matching approach. *Journal of
#'   Medical Imaging* 1(2):024003. \doi{10.1117/1.JMI.1.2.024003}
#'
#'   Hoffmann M, Billot B, Greve DN, et al. (2022). SynthMorph: learning
#'   contrast-invariant registration without acquired images. *IEEE
#'   Transactions on Medical Imaging* 41(3):543--558.
#'   \doi{10.1109/TMI.2021.3116879}
#'
#'   Avants BB, Epstein CL, Grossman M, Gee JC (2008). Symmetric
#'   diffeomorphic image registration with cross-correlation: evaluating
#'   automated labeling of elderly and neurodegenerative brain. *Medical
#'   Image Analysis* 12(1):26--41. \doi{10.1016/j.media.2007.06.004}
#' @seealso [apply_transform()], [register_longitudinal()],
#'   [lesion_change_map()]
#' @export
#' @examplesIf requireNamespace("RNiftyReg", quietly = TRUE)
#' \donttest{
#' base <- tbi_example("ct_marshall2")
#' follow <- tbi_example("ct_marshall2_followup")
#' reg <- register_images(follow, base, type = "rigid")
#' reg
#' mask <- apply_transform(tbi_example("ct_marshall2_followup", "mask"), reg)
#' lesion_volumes(mask)
#' }
register_images <- function(moving, fixed,
                            type = c("rigid", "affine", "nonlinear"),
                            method = c("niftyreg", "synthmorph", "ants", "antspy"),
                            fixed_mask = NULL, moving_mask = NULL,
                            output_dir = NULL,
                            threads = getOption("tbimagR.threads", 1L),
                            verbose = FALSE, pixdim = NULL,
                            estimate_mm = NULL, symmetric = TRUE) {
  type <- rlang::arg_match(type)
  method <- rlang::arg_match(method)
  moving <- resolve_image(moving, pixdim)
  fixed <- resolve_image(fixed, pixdim)
  if (method != "niftyreg" && (!is.null(fixed_mask) || !is.null(moving_mask))) {
    cli::cli_abort("Registration masks are currently supported only by method = 'niftyreg'.",
                   class = "tbimagR_error_input")
  }

  if (method == "niftyreg") {
    rlang::check_installed("RNiftyReg", "for registration with NiftyReg")
    scope <- if (type == "nonlinear") "nonlinear" else type
    fmask <- if (!is.null(fixed_mask)) resolve_paired_image(fixed_mask, fixed, "fixed_mask")
    mmask <- if (!is.null(moving_mask)) resolve_paired_image(moving_mask, moving, "moving_mask")
    niftyreg_args <- function(mov, fix, mm, fm, scope) {
      a <- list(source = to_nifti(mov), target = to_nifti(fix),
                scope = scope, symmetric = isTRUE(symmetric))
      if (!is.null(fm)) a$targetMask <- to_nifti(fm)
      if (!is.null(mm)) a$sourceMask <- to_nifti(mm)
      if (!is.null(threads)) a$threads <- as.integer(threads)
      a
    }
    # Rigid and affine transforms act in world space, so they can be
    # estimated on coarser copies of the images and then used on the
    # original grids.
    linear_scope <- if (type == "nonlinear") "affine" else type
    if (!is.null(estimate_mm)) {
      check_estimate_mm(estimate_mm)
      est <- do.call(RNiftyReg::niftyreg, niftyreg_args(
        downsample_image(moving, estimate_mm),
        downsample_image(fixed, estimate_mm),
        if (!is.null(mmask)) downsample_image(mmask, estimate_mm, mask = TRUE),
        if (!is.null(fmask)) downsample_image(fmask, estimate_mm, mask = TRUE),
        linear_scope
      ))
      linear <- RNiftyReg::asAffine(world_affine(RNiftyReg::forward(est)),
                                    source = to_nifti(moving),
                                    target = to_nifti(fixed))
    } else {
      linear <- NULL
    }
    args <- niftyreg_args(moving, fixed, mmask, fmask, scope)
    if (type == "nonlinear") {
      # Initialise the deformation with an affine step.
      if (is.null(linear)) {
        init <- do.call(RNiftyReg::niftyreg,
                        utils::modifyList(args, list(scope = "affine")))
        linear <- RNiftyReg::forward(init)
      }
      args$init <- linear
      reg <- do.call(RNiftyReg::niftyreg, args)
    } else {
      reg <- linear %||% do.call(RNiftyReg::niftyreg, args)
    }
    out_img <- from_nifti(niftyreg_resample(reg, moving, nearest = FALSE),
                          fixed)
    aff <- if (type != "nonlinear") {
      world_affine(niftyreg_forward(reg))
    }
    transform <- reg
  } else {
    output_dir <- output_dir %||% tempfile("tbimagR-reg-")
    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
    # External tools choose their own thread count unless asked.
    if (missing(threads)) threads <- NULL
    mov_path <- image_path(moving, output_dir, "moving")
    fix_path <- image_path(fixed, output_dir, "fixed")
    if (method == "synthmorph") {
      model <- switch(type, rigid = "rigid", affine = "affine",
                      nonlinear = "joint")
      res <- synthmorph_register(mov_path, fix_path, output_dir = output_dir,
                                 type = model, threads = threads,
                                 verbose = verbose)
    } else if (method == "ants") {
      code <- switch(type, rigid = "r", affine = "a", nonlinear = "s")
      res <- ants_register(mov_path, fix_path, output_dir = output_dir,
                           type = code, threads = threads, verbose = verbose)
    } else {
      code <- switch(type, rigid = "Rigid", affine = "Affine",
                     nonlinear = "SyN")
      res <- antspy_register(mov_path, fix_path, output_dir = output_dir,
                             type = code, verbose = verbose)
    }
    if (is.na(res)) {
      cli::cli_abort("Registration with {method} failed.",
                     class = "tbimagR_error_tool")
    }
    out_img <- read_image(as.vector(res))
    transform <- attr(res, "transform")
    aff <- NULL
    fixed$path <- fix_path
  }
  structure(
    list(image = out_img, transform = transform, method = method,
         type = type, fixed = header_only(fixed), affine = aff),
    class = "tbi_registration"
  )
}

#' @export
print.tbi_registration <- function(x, ...) {
  cli::cli_text("{.cls tbi_registration}: {x$type} registration with {x$method}")
  cli::cli_text("Fixed grid: {paste(x$fixed$dim, collapse = ' x ')} voxels of {paste(format(x$fixed$pixdim, digits = 3), collapse = ' x ')} mm")
  if (!is.null(x$affine)) {
    p <- affine_parameters(x$affine)
    cli::cli_text("Rotation (degrees about x, y, z): {paste(format(p$angles_deg, digits = 3), collapse = ', ')}")
    cli::cli_text("Translation (mm): {paste(format(p$translation_mm, digits = 3), collapse = ', ')}")
  }
  invisible(x)
}

#' Apply a Registration to Another Image
#'
#' Resamples an image that lies in the space of the moving image of a
#' registration (for example the lesion mask drawn on the follow-up scan)
#' into the grid of the fixed image.
#'
#' Use `interpolation = "nearest"` for label maps and masks so that labels
#' stay labels. With `"auto"`, an image counts as a label map when it
#' holds only whole numbers and most neighbouring voxels share their value
#' (true for masks and parcellations with any number of labels, e.g.
#' 'SynthSeg' output; not for CT in HU or MRI).
#'
#' @param x Image in the moving space: `tbi_image`, NIfTI path or array.
#' @param registration A `tbi_registration` from [register_images()].
#' @param interpolation Character. `"auto"` (default), `"nearest"` or
#'   `"linear"`.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A `tbi_image` in the grid of the fixed image.
#' @export
#' @examplesIf requireNamespace("RNiftyReg", quietly = TRUE)
#' \donttest{
#' reg <- register_images(tbi_example("ct_marshall2_followup"),
#'                        tbi_example("ct_marshall2"))
#' m <- apply_transform(tbi_example("ct_marshall2_followup", "mask"), reg)
#' table(m$data)
#' }
apply_transform <- function(x, registration,
                            interpolation = c("auto", "nearest", "linear"),
                            pixdim = NULL) {
  if (!inherits(registration, "tbi_registration")) {
    cli::cli_abort("{.arg registration} must come from {.fn register_images}.",
                   class = "tbimagR_error_input")
  }
  interpolation <- rlang::arg_match(interpolation)
  x <- resolve_image(x, pixdim)
  if (interpolation == "auto") {
    interpolation <- if (is_label_image(x$data)) "nearest" else "linear"
  }
  nearest <- interpolation == "nearest"
  if (registration$method == "niftyreg") {
    rlang::check_installed("RNiftyReg")
    res <- niftyreg_resample(registration$transform, x, nearest)
    out <- from_nifti(res, registration$fixed)
  } else {
    dir <- tempfile("tbimagR-apply-")
    dir.create(dir)
    on.exit(unlink(dir, recursive = TRUE), add = TRUE)
    inp <- image_path(x, dir, "input")
    outp <- file.path(dir, "output.nii.gz")
    ref <- registration$fixed$path
    res <- switch(registration$method,
      synthmorph = synthmorph_apply(
        registration$transform, inp, outp,
        interpolation = if (nearest) "nearest" else "linear", verbose = FALSE),
      ants = ants_apply(inp, ref, registration$transform, outp,
                        interpolation = if (nearest) "label" else "linear",
                        verbose = FALSE),
      antspy = antspy_apply(inp, ref, registration$transform, outp,
                            interpolation = if (nearest) "label" else "linear",
                            verbose = FALSE)
    )
    if (is.na(res)) {
      cli::cli_abort("Applying the transform failed.",
                     class = "tbimagR_error_tool")
    }
    out <- read_image(res)
    out$path <- NA_character_
  }
  if (nearest) {
    out$data <- array(as.integer(round(out$data)), dim(out$data))
  }
  out
}

#' Size, Rotation and Translation of an Affine Transform
#'
#' Splits a 4 x 4 world-space affine matrix (e.g. `registration$affine`
#' from [register_images()]) into rotation angles, translation, scales and
#' skews. For a rigid registration of two scans of one patient this shows
#' how far the head moved between the scans.
#'
#' @param affine A 4 x 4 matrix, or a `tbi_registration` from a rigid or
#'   affine [register_images()] with `method = "niftyreg"`.
#' @return A list with `angles_deg` (rotation about x, y and z in degrees),
#'   `translation_mm`, `scales` and `skews`.
#' @export
#' @examples
#' a <- diag(4)
#' a[1:3, 4] <- c(5, -2, 3)
#' affine_parameters(a)
affine_parameters <- function(affine) {
  if (inherits(affine, "tbi_registration")) {
    if (is.null(affine$affine)) {
      cli::cli_abort(
        "This registration has no affine matrix (nonlinear or external engine).",
        class = "tbimagR_error_input"
      )
    }
    affine <- affine$affine
  }
  check_affine(affine)
  m <- affine[1:3, 1:3]
  # QR-like decomposition: m = R %*% S with R a rotation.
  sx <- sqrt(sum(m[, 1]^2))
  r1 <- m[, 1] / sx
  skew_xy <- sum(r1 * m[, 2])
  c2 <- m[, 2] - skew_xy * r1
  sy <- sqrt(sum(c2^2))
  r2 <- c2 / sy
  skew_xz <- sum(r1 * m[, 3])
  skew_yz <- sum(r2 * m[, 3])
  c3 <- m[, 3] - skew_xz * r1 - skew_yz * r2
  sz <- sqrt(sum(c3^2))
  r3 <- c3 / sz
  rot <- cbind(r1, r2, r3)
  if (det(rot) < 0) {
    rot[, 3] <- -rot[, 3]
    sz <- -sz
  }
  # Angles for R = Rz %*% Ry %*% Rx.
  ay <- asin(-max(-1, min(1, rot[3, 1])))
  ax <- atan2(rot[3, 2], rot[3, 3])
  az <- atan2(rot[2, 1], rot[1, 1])
  list(
    angles_deg = c(x = ax, y = ay, z = az) * 180 / pi,
    translation_mm = stats::setNames(affine[1:3, 4], c("x", "y", "z")),
    scales = c(x = sx, y = sy, z = sz),
    skews = c(xy = skew_xy / sy, xz = skew_xz / sz, yz = skew_yz / sz)
  )
}

# --- helpers ----------------------------------------------------------------

to_nifti <- function(img) {
  nii <- RNifti::asNifti(img$data)
  RNifti::pixdim(nii) <- img$pixdim
  RNifti::sform(nii) <- structure(img$affine, code = 2L)
  RNifti::qform(nii) <- structure(img$affine,
                                  code = if (is_rigid_scaled(img$affine)) 2L else 0L)
  nii
}

# Resample with a NiftyReg transform. Voxels that come from outside the
# moving image get its lowest value (air in CT, -1024 HU) rather than 0,
# which would look like brain tissue.
# The forward transform of a NiftyReg result, or the affine itself.
niftyreg_forward <- function(transform) {
  if (inherits(transform, "niftyreg")) RNiftyReg::forward(transform) else
    transform
}

# A block-averaged copy of an image with voxels of about `mm` (never
# finer than the original); masks are thresholded at one half.
downsample_image <- function(img, mm, mask = FALSE) {
  block <- pmax(1L, as.integer(round(mm / img$pixdim)))
  if (all(block == 1L)) return(img)
  x <- img$data
  x[is.na(x)] <- if (mask) 0 else min(x, na.rm = TRUE)
  data <- block_reduce(x, block)
  if (mask) data <- array(as.integer(data >= 0.5), dim(data))
  aff <- img$affine
  new <- aff
  new[1:3, 1:3] <- aff[1:3, 1:3] %*% diag(block, 3)
  new[1:3, 4] <- (aff %*% c((block - 1) / 2, 1))[1:3]
  new_tbi_image(data, affine_pixdim(new), new, NA_character_)
}

check_estimate_mm <- function(x, call = rlang::caller_env()) {
  if (!is.numeric(x) || length(x) != 1L || is.na(x) || x <= 0) {
    cli::cli_abort("{.arg estimate_mm} must be one positive number (mm).",
                   class = "tbimagR_error_input", call = call)
  }
}

niftyreg_resample <- function(transform, img, nearest) {
  if (nearest) {
    return(RNiftyReg::applyTransform(niftyreg_forward(transform),
                                     to_nifti(img), interpolation = 0L))
  }
  lo <- min(img$data, na.rm = TRUE)
  shifted <- img
  shifted$data <- img$data - lo
  res <- RNiftyReg::applyTransform(niftyreg_forward(transform),
                                   to_nifti(shifted), interpolation = 1L)
  as.array(res) + lo
}

from_nifti <- function(nii, reference) {
  data <- as.array(nii)
  attributes(data) <- list(dim = dim(nii)[1:3])
  new_tbi_image(data, reference$pixdim, reference$affine, NA_character_)
}

header_only <- function(img) {
  list(dim = dim(img$data), pixdim = img$pixdim, affine = img$affine,
       path = img$path)
}

# The world-space (mm) matrix that maps fixed-space points to moving-space
# points, as RNiftyReg stores it.
world_affine <- function(transform) {
  m <- unclass(transform)
  attributes(m) <- list(dim = c(4L, 4L))
  m
}

is_label_image <- function(x) {
  n <- length(x)
  # a fixed, evenly spaced sample keeps this fast on 512 x 512 x 300 CT
  idx <- if (n > 2e6) unique(round(seq(1, n, length.out = 2e6))) else seq_len(n)
  v <- x[idx]
  v <- v[!is.na(v)]
  if (!length(v) || any(v != round(v))) return(FALSE)
  if (length(unique(v)) <= 2L) {
    return(TRUE)                     # binary mask
  }
  d <- dim(x)
  if (is.null(d) || d[1] < 2L) {
    return(length(unique(v)) <= 32L)
  }
  # Label maps are piecewise constant: away from the most common value
  # (background), neighbours along axis 1 nearly always agree. Intensity
  # images (CT in HU, MRI) are noisy, so they rarely do.
  i <- idx[idx %% d[1] != 0]         # voxels with a neighbour at i + 1
  a <- x[i]
  b <- x[i + 1]
  bg <- as.numeric(names(which.max(table(v))))
  keep <- !is.na(a) & !is.na(b) & (a != bg | b != bg)
  if (!any(keep)) return(TRUE)
  mean(a[keep] == b[keep]) > 0.6
}

# Materialize the current object: a source path may predate edits to its
# voxel array or affine, so it cannot establish that its contents match.
image_path <- function(img, dir, stem) {
  inputs <- file.path(dir, "inputs")
  dir.create(inputs, recursive = TRUE, showWarnings = FALSE)
  stage <- tempfile(paste0(stem, "-"), tmpdir = inputs, fileext = ".nii.gz")
  on.exit(unlink(stage), add = TRUE)
  write_image(img, stage)
  checksum <- unname(tools::md5sum(stage))
  path <- file.path(inputs, paste0(stem, "-", checksum, ".nii.gz"))
  if (file.exists(path)) {
    if (!identical(unname(tools::md5sum(path)), checksum)) {
      cli::cli_abort("A materialized input has changed unexpectedly: {.path {path}}.",
                     class = "tbimagR_error_input")
    }
  } else if (!file.rename(stage, path)) {
    cli::cli_abort("Could not materialize the current image in {.path {inputs}}.",
                   class = "tbimagR_error_input")
  }
  path
}
