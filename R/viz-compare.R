#' Montage of Several Slices
#'
#' Shows evenly spaced slices of an image in one figure, optionally with a
#' mask on top, in radiological convention (the patient's right on the
#' left of the picture).
#'
#' @inheritParams plot_slice
#' @param slices Integer vector of slices, or `NULL` (default) for `n`
#'   evenly spaced slices (through the mask if given).
#' @param n Integer. Number of slices when `slices` is `NULL`. Default 6.
#' @param ncol Integer. Number of columns. Default 3.
#' @return A ggplot object.
#' @export
#' @examples
#' plot_montage(tbi_example("ct_marshall6"), tbi_example("ct_marshall6", "mask"),
#'              n = 6, ncol = 3)
plot_montage <- function(img, mask = NULL, slices = NULL, n = 6L, ncol = 3L,
                         plane = c("axial", "coronal", "sagittal"),
                         window = c("brain", "subdural", "bone", "none"),
                         labels = tbi_labels(), alpha = 0.6, pixdim = NULL) {
  plane <- rlang::arg_match(plane)
  window <- rlang::arg_match(window)
  img <- resolve_image(img, pixdim)
  msk <- if (!is.null(mask)) reorient_ras(resolve_paired_image(mask, img))
  img <- reorient_ras(img)
  axis <- c(axial = 3L, coronal = 2L, sagittal = 1L)[[plane]]
  display_pixdim <- slice_display_spacing(img, axis)
  if (is.null(slices)) {
    keep <- if (!is.null(msk) && any(msk$data != 0, na.rm = TRUE)) {
      which(apply(msk$data != 0, axis, any, na.rm = TRUE))
    } else {
      which(apply(img$data > -200, axis, any, na.rm = TRUE))
    }
    if (length(keep) == 0L) keep <- seq_len(dim(img$data)[axis])
    slices <- unique(round(seq(min(keep), max(keep), length.out = n)))
  }
  df <- do.call(rbind, lapply(slices, function(s) {
    d <- slice_frame(img$data, axis, s, display_pixdim)
    d$slice <- s
    d
  }))
  df$value <- apply_window(df$value, window)
  df$panel <- factor(paste("slice", df$slice),
                     levels = paste("slice", slices))
  p <- ggplot2::ggplot(df, ggplot2::aes(.data$u, .data$v)) +
    ggplot2::geom_raster(ggplot2::aes(fill = .data$value)) +
    ggplot2::scale_fill_gradient(low = "black", high = "white",
                                 guide = "none", limits = c(0, 1))
  if (!is.null(msk)) {
    md <- do.call(rbind, lapply(slices, function(s) {
      d <- slice_frame(msk$data, axis, s, display_pixdim)
      d$slice <- s
      d
    }))
    md <- md[!is.na(md$value) & md$value != 0, ]
    if (nrow(md) > 0) {
      lab_names <- stats::setNames(as.character(labels$name), labels$label)
      md$lesion <- factor(lab_names[as.character(as.numeric(md$value))],
                          levels = as.character(labels$name))
      md$panel <- factor(paste("slice", md$slice),
                         levels = paste("slice", slices))
      p <- p + ggnewscale_free_fill(md, alpha)
    }
  }
  p +
    ggplot2::facet_wrap(ggplot2::vars(.data$panel), ncol = ncol) +
    orientation_letters(plane, df) +
    ggplot2::scale_x_reverse() +
    ggplot2::coord_fixed(expand = FALSE) +
    dark_theme() +
    ggplot2::labs(title = sprintf("%s montage", tools::toTitleCase(plane)),
                  subtitle = if (window != "none") paste(window, "window"))
}

#' Checkerboard of Two Images
#'
#' Interleaves two images in the same grid as a checkerboard: where they are
#' aligned, edges run straight across the tile borders; where they are not,
#' the skull and ventricles jump. This is the usual visual check of a
#' registration.
#'
#' @param a,b Two images in the same grid (`tbi_image`, NIfTI paths or
#'   arrays with `pixdim`), e.g. the fixed image and the registered moving
#'   image of [register_images()].
#' @inheritParams plot_slice
#' @param tiles Integer. Number of tiles along the longer side. Default 8.
#' @return A ggplot object.
#' @export
#' @examplesIf requireNamespace("RNiftyReg", quietly = TRUE)
#' \donttest{
#' base <- tbi_example("ct_marshall2")
#' fu <- tbi_example("ct_marshall2_followup")
#' plot_checkerboard(base, fu)  # before registration
#' reg <- register_images(fu, base)
#' plot_checkerboard(base, reg$image)  # after
#' }
plot_checkerboard <- function(a, b, slice = NULL,
                              plane = c("axial", "coronal", "sagittal"),
                              window = c("brain", "subdural", "bone", "none"),
                              tiles = 8L, pixdim = NULL) {
  plane <- rlang::arg_match(plane)
  window <- rlang::arg_match(window)
  a <- resolve_image(a, pixdim)
  b <- reorient_ras(resolve_paired_image(b, a, "b"))
  a <- reorient_ras(a)
  if (!identical(dim(a$data), dim(b$data))) {
    cli::cli_abort("{.arg a} and {.arg b} must have the same grid.",
                   class = "tbimagR_error_input")
  }
  axis <- c(axial = 3L, coronal = 2L, sagittal = 1L)[[plane]]
  display_pixdim <- slice_display_spacing(a, axis)
  slice <- slice %||% ((dim(a$data)[axis] + 1L) %/% 2L)
  da <- slice_frame(a$data, axis, slice, display_pixdim)
  db <- slice_frame(b$data, axis, slice, display_pixdim)
  size <- max(da$u, da$v) / tiles
  first <- (floor(da$u / size) + floor(da$v / size)) %% 2 == 0
  da$value <- apply_window(ifelse(first, da$value, db$value), window)
  da$source <- ifelse(first, "a", "b")
  ggplot2::ggplot(da, ggplot2::aes(.data$u, .data$v)) +
    ggplot2::geom_raster(ggplot2::aes(fill = .data$value)) +
    ggplot2::scale_fill_gradient(low = "black", high = "white",
                                 guide = "none", limits = c(0, 1)) +
    orientation_letters(plane, da) +
    ggplot2::scale_x_reverse() +
    ggplot2::coord_fixed(expand = FALSE) +
    dark_theme() +
    ggplot2::labs(title = sprintf("Checkerboard, %s slice %d", plane, slice),
                  subtitle = "alternate tiles from each image")
}

#' Difference of Two Images
#'
#' Shows `b - a` for one slice in a diverging colour scale. Before
#' registration the head outline lights up as a double contour; after a
#' good registration only true change remains, such as a growing
#' contusion.
#'
#' @inheritParams plot_checkerboard
#' @param limit Numeric. Differences beyond +/- `limit` (HU) are clipped.
#'   Default 80.
#' @param mask Optional mask in the same grid (e.g. from [ct_brain_mask()]):
#'   only voxels inside it are shown. This hides the bright rim that the
#'   interpolation leaves at the skull.
#' @return A ggplot object.
#' @export
#' @examples
#' plot_difference(tbi_example("ct_marshall2"), tbi_example("ct_marshall6"))
plot_difference <- function(a, b, slice = NULL,
                            plane = c("axial", "coronal", "sagittal"),
                            limit = 80, mask = NULL, pixdim = NULL) {
  plane <- rlang::arg_match(plane)
  a <- resolve_image(a, pixdim)
  if (!is.null(mask)) mask <- resolve_paired_image(mask, a)
  b <- reorient_ras(resolve_paired_image(b, a, "b"))
  a <- reorient_ras(a)
  if (!identical(dim(a$data), dim(b$data))) {
    cli::cli_abort("{.arg a} and {.arg b} must have the same grid.",
                   class = "tbimagR_error_input")
  }
  axis <- c(axial = 3L, coronal = 2L, sagittal = 1L)[[plane]]
  display_pixdim <- slice_display_spacing(a, axis)
  slice <- slice %||% ((dim(a$data)[axis] + 1L) %/% 2L)
  da <- slice_frame(a$data, axis, slice, display_pixdim)
  db <- slice_frame(b$data, axis, slice, display_pixdim)
  da$value <- pmin(pmax(db$value - da$value, -limit), limit)
  if (!is.null(mask)) {
    m <- reorient_ras(mask)
    if (!identical(dim(m$data), dim(a$data))) {
      cli::cli_abort("{.arg mask} must have the grid of {.arg a}.",
                     class = "tbimagR_error_input")
    }
    dm <- slice_frame(m$data, axis, slice, display_pixdim)
    da$value[is.na(dm$value) | dm$value == 0] <- NA
  }
  ggplot2::ggplot(da, ggplot2::aes(.data$u, .data$v)) +
    ggplot2::geom_raster(ggplot2::aes(fill = .data$value)) +
    ggplot2::scale_fill_gradient2(low = "#0072B2", mid = "black",
                                  high = "#E69F00", limits = c(-limit, limit),
                                  na.value = "black", name = "HU change") +
    orientation_letters(plane, da) +
    ggplot2::scale_x_reverse() +
    ggplot2::coord_fixed(expand = FALSE) +
    dark_theme() +
    ggplot2::labs(title = sprintf("Difference, %s slice %d", plane, slice))
}

dark_theme <- function() {
  ggplot2::theme_void() +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = "black", colour = NA),
      plot.title = ggplot2::element_text(colour = "white"),
      plot.subtitle = ggplot2::element_text(colour = "grey70"),
      strip.text = ggplot2::element_text(colour = "grey85",
                                         margin = ggplot2::margin(2, 0, 2, 0)),
      legend.text = ggplot2::element_text(colour = "white"),
      legend.title = ggplot2::element_text(colour = "white"),
      legend.position = "bottom"
    )
}
