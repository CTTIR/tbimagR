#' Align All Scans of a Patient to One Reference Scan
#'
#' Registers every scan of one patient to a reference scan (by default the
#' first, usually the admission CT), so that lesions can be followed voxel
#' by voxel over time. Lesion masks drawn on each scan are carried along
#' with nearest-neighbour interpolation.
#'
#' Within one patient a rigid registration is the default: the head is in a
#' different position, but the skull has the same shape. Volumes measured
#' on the original masks and on the registered masks should agree; a large
#' difference points to a failed registration (check with [plot_slice()]).
#'
#' @param images Scans of one patient: a named character vector of NIfTI
#'   paths or a named list of `tbi_image` objects. The names are the
#'   sessions, e.g. `c("ses-01" = "...", "ses-02" = "...")`.
#' @param masks Optional lesion masks, in the same form and with the same
#'   names as `images` (sessions without a mask may be left out).
#' @param reference Name or position of the reference scan. Default 1.
#' @param type,method Passed to [register_images()]. Defaults `"rigid"` and
#'   `"niftyreg"`.
#' @param brain_mask Logical. Restrict the registration cost to the brain
#'   with [ct_brain_mask()] of the reference scan (CT only). Default
#'   `FALSE`.
#' @param output_dir Character or `NULL`. If given, the registered images
#'   and masks are written there as
#'   `<session>_space-<reference>[_mask].nii.gz`.
#' @param ... Further arguments to [register_images()].
#' @return A tibble with one row per session: `session`, `is_reference`,
#'   `image` and `mask` (list columns of `tbi_image` in the reference
#'   grid; `mask` is `NULL` where none was given), `registration` (list
#'   column of `tbi_registration`, `NULL` for the reference), and
#'   `rotation_deg` and `translation_mm` (size of the head movement for
#'   rigid and affine registrations: the largest absolute angle and the
#'   length of the translation vector).
#' @seealso [lesion_change_map()], [contusion_progression()]
#' @export
#' @examplesIf requireNamespace("RNiftyReg", quietly = TRUE)
#' \donttest{
#' series <- c(
#'   "ses-01" = tbi_example("ct_marshall2"),
#'   "ses-02" = tbi_example("ct_marshall2_followup")
#' )
#' masks <- c(
#'   "ses-01" = tbi_example("ct_marshall2", "mask"),
#'   "ses-02" = tbi_example("ct_marshall2_followup", "mask")
#' )
#' long <- register_longitudinal(series, masks)
#' long[, c("session", "is_reference", "rotation_deg", "translation_mm")]
#' change <- lesion_change_map(long$mask[[1]], long$mask[[2]], label = 3)
#' change$summary
#' plot_slice(long$image[[2]], change$map, window = "brain",
#'            labels = change$labels)
#' }
register_longitudinal <- function(images, masks = NULL, reference = 1,
                                  type = c("rigid", "affine", "nonlinear"),
                                  method = c("niftyreg", "synthmorph", "ants",
                                             "antspy"),
                                  brain_mask = FALSE, output_dir = NULL,
                                  ...) {
  type <- rlang::arg_match(type)
  method <- rlang::arg_match(method)
  images <- as.list(images)
  sessions <- names(images)
  if (is.null(sessions) || any(!nzchar(sessions)) || anyDuplicated(sessions)) {
    cli::cli_abort("{.arg images} must be named by session, with unique names.",
                   class = "tbimagR_error_input")
  }
  if (length(images) < 2L) {
    cli::cli_abort("{.arg images} needs at least two scans.",
                   class = "tbimagR_error_input")
  }
  ref <- if (is.character(reference)) match(reference, sessions) else
    as.integer(reference)
  if (length(ref) != 1L || is.na(ref) || ref < 1L || ref > length(images)) {
    cli::cli_abort("{.arg reference} must name or number one of the scans.",
                   class = "tbimagR_error_input")
  }
  masks <- if (is.null(masks)) list() else as.list(masks)
  if (length(masks) && (is.null(names(masks)) || any(names(masks) == "") ||
                          !all(names(masks) %in% sessions))) {
    cli::cli_abort(
      "The names of {.arg masks} must be sessions of {.arg images}.",
      class = "tbimagR_error_input"
    )
  }

  imgs <- lapply(images, resolve_image)
  fixed <- imgs[[ref]]
  fixed_mask <- if (isTRUE(brain_mask)) ct_brain_mask(fixed)
  if (!is.null(output_dir)) {
    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  }

  rows <- lapply(seq_along(imgs), function(i) {
    ses <- sessions[i]
    mask_in <- masks[[ses]]
    if (!is.null(mask_in)) mask_in <- resolve_paired_image(mask_in, imgs[[i]])
    if (i == ref) {
      reg <- NULL
      img <- fixed
      msk <- if (!is.null(mask_in)) resolve_image(mask_in, fixed$pixdim)
      rot <- 0
      trans <- 0
    } else {
      cli::cli_inform("Registering {ses} to {sessions[ref]} ({type}, {method})")
      reg <- register_images(imgs[[i]], fixed, type = type, method = method,
                             fixed_mask = fixed_mask, ...)
      img <- reg$image
      msk <- if (!is.null(mask_in)) {
        apply_transform(mask_in, reg, interpolation = "nearest")
      }
      if (!is.null(reg$affine)) {
        p <- affine_parameters(reg$affine)
        rot <- max(abs(p$angles_deg))
        trans <- sqrt(sum(p$translation_mm^2))
      } else {
        rot <- NA_real_
        trans <- NA_real_
      }
    }
    if (!is.null(output_dir)) {
      stem <- file.path(output_dir,
                        sprintf("%s_space-%s", ses, sessions[ref]))
      write_image(img, paste0(stem, ".nii.gz"))
      if (!is.null(msk)) write_image(msk, paste0(stem, "_mask.nii.gz"))
    }
    tibble::tibble(
      session = ses, is_reference = i == ref, image = list(img),
      mask = list(msk), registration = list(reg),
      rotation_deg = rot, translation_mm = trans
    )
  })
  dplyr::bind_rows(rows)
}

#' Map of New, Stable and Resolved Lesion Voxels
#'
#' Compares two lesion masks in the same grid, typically the baseline mask
#' and the registered follow-up mask from [register_longitudinal()]. Each
#' voxel is classed as stable (lesion in both), new (only at follow-up) or
#' resolved (only at baseline). This shows where a contusion grew, and
#' complements the volume-based [contusion_progression()].
#'
#' @param baseline,followup Lesion masks in the same grid: `tbi_image`,
#'   NIfTI paths or arrays (then `pixdim` is needed).
#' @param label Integer or `NULL`. Compare only this label (e.g. 3 for
#'   intraparenchymal haemorrhage in [tbi_labels()]); `NULL` (default)
#'   compares any lesion against none.
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return A list with `map` (a `tbi_image`: 0 none, 1 resolved, 2 stable,
#'   3 new), `labels` (tibble of these codes, usable as `labels` in
#'   [plot_slice()]) and `summary` (tibble with `baseline_ml`,
#'   `followup_ml`, `stable_ml`, `new_ml`, `resolved_ml`, `change_ml` and
#'   `dice`, the overlap of the two masks).
#' @export
#' @examples
#' a <- array(0L, c(20, 20, 10)); a[5:10, 5:10, 3:6] <- 3L
#' b <- array(0L, c(20, 20, 10)); b[6:13, 5:11, 3:7] <- 3L
#' res <- lesion_change_map(a, b, label = 3, pixdim = c(1, 1, 2))
#' res$summary
lesion_change_map <- function(baseline, followup, label = NULL,
                              pixdim = NULL) {
  b <- resolve_image(baseline, pixdim)
  f <- resolve_image(followup, pixdim %||% b$pixdim)
  if (!identical(dim(b$data), dim(f$data)) ||
        !isTRUE(all.equal(b$affine, f$affine, tolerance = 1e-3,
                          check.attributes = FALSE))) {
    cli::cli_abort(c(
      "{.arg baseline} and {.arg followup} must have the same grid.",
      "i" = paste("Register the follow-up first, e.g. with",
                  "{.fn register_longitudinal}.")
    ), class = "tbimagR_error_input")
  }
  sel <- function(x) {
    x[is.na(x)] <- 0
    if (is.null(label)) x != 0 else x == label
  }
  in_b <- sel(b$data)
  in_f <- sel(f$data)
  map <- array(0L, dim(b$data))
  map[in_b & !in_f] <- 1L
  map[in_b & in_f] <- 2L
  map[!in_b & in_f] <- 3L
  vox_ml <- voxel_volume_mm3(b) / 1000
  n <- function(x) sum(x) * vox_ml
  summary <- tibble::tibble(
    label = if (is.null(label)) NA_integer_ else as.integer(label),
    baseline_ml = n(in_b), followup_ml = n(in_f),
    stable_ml = n(in_b & in_f), new_ml = n(!in_b & in_f),
    resolved_ml = n(in_b & !in_f),
    change_ml = n(in_f) - n(in_b),
    dice = if (sum(in_b) + sum(in_f) == 0) NA_real_ else
      2 * sum(in_b & in_f) / (sum(in_b) + sum(in_f))
  )
  list(
    map = new_tbi_image(map, b$pixdim, b$affine, NA_character_),
    labels = tibble::tibble(label = 1:3,
                            name = c("resolved", "stable", "new")),
    summary = summary
  )
}
