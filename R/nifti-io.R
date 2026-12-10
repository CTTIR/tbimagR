#' Read, Create and Write Images
#'
#' `tbimagR` keeps an image as a small list of class `tbi_image`: the voxel
#' array, the voxel size in mm and the 4 x 4 voxel-to-world matrix. The
#' metric functions accept this object or a plain array with a voxel size,
#' so images read with any NIfTI reader can be used.
#'
#' - `read_image()` reads a NIfTI file (`.nii` or `.nii.gz`) with 'RNifti'.
#' - `as_tbi_image()` wraps an array.
#' - `write_image()` writes a `tbi_image` to a NIfTI file.
#'
#' World coordinates follow the NIfTI convention: millimetres in RAS
#' orientation, so x increases towards the patient's right, y towards
#' anterior and z towards superior.
#'
#' @param path Character. Path to a NIfTI file.
#' @param x A numeric or integer array with 2 or 3 dimensions.
#' @param pixdim Numeric vector of length 3. Voxel size in mm.
#' @param affine 4 x 4 numeric matrix mapping 0-based voxel indices to
#'   world mm. `NULL` (the default) gives a diagonal matrix from `pixdim`.
#' @param img A `tbi_image`.
#' @return `read_image()` and `as_tbi_image()` return a `tbi_image`: a list
#'   with `data` (array), `pixdim` (numeric, length 3), `affine` (4 x 4
#'   matrix) and `path` (character or `NA`). `write_image()` returns `path`
#'   invisibly.
#' @examples
#' img <- as_tbi_image(array(0, c(10, 10, 4)), pixdim = c(0.5, 0.5, 5))
#' img
#'
#' f <- tempfile(fileext = ".nii.gz")
#' write_image(img, f)
#' read_image(f)$pixdim
#' unlink(f)
#' @name tbi_image
NULL

#' @rdname tbi_image
#' @export
read_image <- function(path) {
  check_string(path)
  if (!file.exists(path)) {
    cli::cli_abort("File not found: {.path {path}}",
                   class = "tbimagR_error_input")
  }
  nii <- RNifti::readNifti(path)
  pixdim <- as.numeric(RNifti::pixdim(nii))
  pixdim <- c(pixdim, rep(1, 3))[1:3]
  affine <- unclass(RNifti::xform(nii))
  attributes(affine) <- list(dim = c(4L, 4L))
  data <- as.array(nii)
  attributes(data) <- list(dim = dim(nii))
  new_tbi_image(data, pixdim, affine, path)
}

#' @rdname tbi_image
#' @export
as_tbi_image <- function(x, pixdim = c(1, 1, 1), affine = NULL) {
  if (inherits(x, "tbi_image")) {
    return(x)
  }
  if (!is.array(x) && !is.matrix(x)) {
    cli::cli_abort("{.arg x} must be an array.", class = "tbimagR_error_input")
  }
  if (length(dim(x)) == 2L) {
    dim(x) <- c(dim(x), 1L)
  }
  if (length(dim(x)) != 3L) {
    cli::cli_abort("{.arg x} must have 2 or 3 dimensions.",
                   class = "tbimagR_error_input")
  }
  check_pixdim(pixdim)
  if (is.null(affine)) {
    affine <- diag(c(pixdim, 1))
  }
  check_affine(affine)
  new_tbi_image(x, as.numeric(pixdim), affine, NA_character_)
}

#' @rdname tbi_image
#' @export
write_image <- function(img, path) {
  img <- as_tbi_image(img)
  check_string(path)
  nii <- RNifti::asNifti(img$data)
  RNifti::pixdim(nii) <- img$pixdim
  RNifti::sform(nii) <- structure(img$affine, code = 2L)
  RNifti::qform(nii) <- structure(img$affine, code = 2L)
  RNifti::writeNifti(nii, path)
  invisible(path)
}

#' @export
print.tbi_image <- function(x, ...) {
  d <- dim(x$data)
  rng <- suppressWarnings(range(x$data, na.rm = TRUE))
  cli::cli_text(
    "<tbi_image> {paste(d, collapse = ' x ')} voxels of ",
    "{paste(format(x$pixdim, digits = 3), collapse = ' x ')} mm; ",
    "values {format(rng[1], digits = 4)} to {format(rng[2], digits = 4)}"
  )
  if (!is.na(x$path)) {
    cli::cli_text("File: {.path {x$path}}")
  }
  invisible(x)
}

#' Convert Between Voxel and World Coordinates
#'
#' Voxel indices are 1-based (R array indices); world coordinates are in mm
#' (RAS), from the image's voxel-to-world matrix.
#'
#' @param img A `tbi_image` (see [as_tbi_image()]).
#' @param ijk,xyz Numeric vector of length 3 or a matrix with 3 columns.
#' @return A matrix with 3 columns (`x`, `y`, `z` or `i`, `j`, `k`) and one
#'   row per point. `world_to_voxel()` returns fractional indices; round
#'   them to index the array.
#' @export
#' @examples
#' img <- as_tbi_image(array(0, c(10, 10, 4)), pixdim = c(0.5, 0.5, 5))
#' voxel_to_world(img, c(1, 1, 1))
#' voxel_to_world(img, c(3, 1, 2))
#' world_to_voxel(img, c(1, 0, 5))
voxel_to_world <- function(img, ijk) {
  img <- as_tbi_image(img)
  ijk <- as_points(ijk)
  out <- t(img$affine %*% rbind(t(ijk) - 1, 1))[, 1:3, drop = FALSE]
  colnames(out) <- c("x", "y", "z")
  out
}

#' @rdname voxel_to_world
#' @export
world_to_voxel <- function(img, xyz) {
  img <- as_tbi_image(img)
  xyz <- as_points(xyz)
  out <- t(solve(img$affine) %*% rbind(t(xyz), 1))[, 1:3, drop = FALSE] + 1
  colnames(out) <- c("i", "j", "k")
  out
}

# Internal ----------------------------------------------------------------

new_tbi_image <- function(data, pixdim, affine, path) {
  structure(
    list(data = data, pixdim = pixdim, affine = affine, path = path),
    class = "tbi_image"
  )
}

# Turn an image argument plus optional pixdim into a tbi_image. A path is
# read; an array uses `pixdim`.
resolve_image <- function(x, pixdim = NULL, arg = rlang::caller_arg(x),
                          call = rlang::caller_env()) {
  if (inherits(x, "tbi_image")) {
    return(x)
  }
  if (is.character(x) && length(x) == 1L) {
    return(read_image(x))
  }
  if (is.array(x) || is.matrix(x)) {
    if (is.null(pixdim)) {
      cli::cli_abort(
        "{.arg pixdim} is needed when {.arg {arg}} is a plain array.",
        class = "tbimagR_error_input", call = call
      )
    }
    return(as_tbi_image(x, pixdim = pixdim))
  }
  cli::cli_abort(
    "{.arg {arg}} must be a {.cls tbi_image}, a file path or an array.",
    class = "tbimagR_error_input", call = call
  )
}

check_pixdim <- function(pixdim, call = rlang::caller_env()) {
  if (!is.numeric(pixdim) || length(pixdim) != 3L || anyNA(pixdim) ||
        any(pixdim <= 0)) {
    cli::cli_abort("{.arg pixdim} must be 3 positive numbers (mm).",
                   class = "tbimagR_error_input", call = call)
  }
  invisible(pixdim)
}

check_affine <- function(affine, call = rlang::caller_env()) {
  if (!is.matrix(affine) || !all(dim(affine) == 4L) || anyNA(affine) ||
        abs(det(affine)) < 1e-12) {
    cli::cli_abort("{.arg affine} must be an invertible 4 x 4 matrix.",
                   class = "tbimagR_error_input", call = call)
  }
  invisible(affine)
}

as_points <- function(p, call = rlang::caller_env()) {
  if (is.data.frame(p)) {
    p <- as.matrix(p)
  }
  if (is.null(dim(p))) {
    if (length(p) != 3L) {
      cli::cli_abort("A point must have 3 coordinates.",
                     class = "tbimagR_error_input", call = call)
    }
    p <- matrix(p, nrow = 1)
  }
  if (ncol(p) != 3L || !is.numeric(p)) {
    cli::cli_abort("Points must be a numeric matrix with 3 columns.",
                   class = "tbimagR_error_input", call = call)
  }
  p
}
