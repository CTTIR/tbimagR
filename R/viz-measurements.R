#' Three Linked Orthogonal Slice Views
#'
#' Shows the axial, coronal and sagittal storage planes through one point,
#' after RAS reorientation. Crosshairs identify the same location in all
#' panels. Oblique acquisitions retain their native planes; this is not
#' anatomical reslicing. A scale bar is shown in each panel. Nonorthogonal
#' grids require explicit reslicing or [view_lesions()] instead.
#'
#' @inheritParams plot_slice
#' @param point One world-coordinate point in mm, or `NULL` for the centre
#'   of the foreground mask (the image centre when no foreground exists).
#' @return A patchwork composition of three ggplots.
#' @export
#' @examplesIf requireNamespace("patchwork", quietly = TRUE)
#' plot_orthogonal(tbi_example("ct_marshall4"),
#'                 tbi_example("ct_marshall4", "mask"), window = "subdural")
plot_orthogonal <- function(img, mask = NULL, point = NULL,
                            window = "brain", labels = tbi_labels(),
                            alpha = .5, pixdim = NULL) {
  rlang::check_installed("patchwork", "for a three-plane composition")
  img <- resolve_image(img, pixdim)
  if (!is.null(mask)) mask <- reorient_ras(resolve_paired_image(mask, img))
  img <- reorient_ras(img)
  if (is.null(point)) {
    fg <- if (!is.null(mask)) which(!is.na(mask$data) & mask$data != 0, arr.ind = TRUE)
    ijk <- if (length(fg)) colMeans(fg) else (dim(img$data) + 1) / 2
  } else {
    xyz <- as_points(point)
    if (nrow(xyz) != 1L || any(!is.finite(xyz))) {
      cli::cli_abort("{.arg point} must contain one finite world-coordinate point.",
                     class = "tbimagR_error_input")
    }
    ijk <- as.numeric(world_to_voxel(img, xyz))
  }
  if (any(ijk < .5 | ijk > dim(img$data) + .5)) {
    cli::cli_abort("{.arg point} lies outside the image.", class = "tbimagR_error_input")
  }
  ijk <- pmax(1, pmin(dim(img$data), round(ijk)))
  plots <- lapply(c("axial", "coronal", "sagittal"), function(plane) {
    axis <- c(axial = 3L, coronal = 2L, sagittal = 1L)[[plane]]
    ip <- setdiff(1:3, axis)
    p <- plot_slice(img, mask, slice = ijk[axis], plane = plane,
                    window = window, labels = labels, alpha = alpha)
    spacing <- slice_display_spacing(img, axis)
    uv <- (ijk[ip] - 1) * spacing[ip]
    extent <- (dim(img$data)[ip] - 1) * spacing[ip]
    bar <- max(c(1, 2, 5, 10, 20, 50)[c(1, 2, 5, 10, 20, 50) <= max(1, extent[1] / 4)])
    p + ggplot2::geom_vline(xintercept = uv[1], colour = "#56B4E9", linewidth = .25) +
      ggplot2::geom_hline(yintercept = uv[2], colour = "#56B4E9", linewidth = .25) +
      ggplot2::annotate("segment", x = extent[1] * .92, xend = extent[1] * .92 - bar,
                        y = extent[2] * .08, yend = extent[2] * .08,
                        colour = "white", linewidth = .8) +
      ggplot2::annotate("text", x = extent[1] * .92 - bar / 2,
                        y = extent[2] * .14, label = paste(bar, "mm"),
                        colour = "white", size = 2.8) +
      ggplot2::labs(title = tools::toTitleCase(plane), subtitle = NULL)
  })
  patchwork::wrap_plots(plots, nrow = 1, guides = "collect") &
    ggplot2::theme(legend.position = "bottom", plot.title = ggplot2::element_text(size = 12))
}

#' Plot Midline Landmarks and Their Measured Displacement
#'
#' The three landmarks are projected onto the RAS-ordered axial storage
#' slice containing the septum. The dashed line joins the two midline
#' landmarks; the solid segment is the perpendicular to this line. The
#' displayed measurement uses [compute_midline_shift()] in world x-y mm.
#' This composition requires axis-aligned axial images; reslice oblique
#' images before comparing a world-plane distance with this slice view.
#'
#' @inheritParams plot_slice
#' @inheritParams compute_midline_shift
#' @return A ggplot with the signed shift stored as `midline_shift_mm`.
#' @export
#' @examples
#' lm <- subset(tbi_example_truth("landmarks"), pat_id == "marshall4")
#' xyz <- function(n) as.numeric(lm[lm$landmark == n, c("x", "y", "z")])
#' plot_midline(tbi_example("ct_marshall4"), xyz("midline_anterior"),
#'              xyz("midline_posterior"), xyz("septum_pellucidum"))
plot_midline <- function(img, anterior, posterior, septum, mask = NULL,
                         window = "subdural", pixdim = NULL, labels = tbi_labels()) {
  img <- resolve_image(img, pixdim)
  if (!is.null(mask)) mask <- reorient_ras(resolve_paired_image(mask, img))
  img <- reorient_ras(img)
  linear <- img$affine[1:3, 1:3]
  if (max(abs(linear - diag(diag(linear)))) > 1e-5) {
    cli::cli_abort("Reslice oblique or sheared images before plotting world-plane midline measurements.",
                   class = "tbimagR_error_input")
  }
  points <- rbind(as_points(anterior), as_points(posterior), as_points(septum))
  if (nrow(points) != 3L || any(!is.finite(points))) {
    cli::cli_abort("Supply three finite points, one per landmark.", class = "tbimagR_error_input")
  }
  xyz <- world_to_voxel(img, points)
  if (any(xyz < .5) || any(sweep(xyz, 2, dim(img$data) + .5, ">"))) {
    cli::cli_abort("Landmarks must lie inside the image.", class = "tbimagR_error_input")
  }
  xy <- sweep(xyz[, 1:2, drop = FALSE] - 1, 2, img$pixdim[1:2], "*")
  direction <- xy[2, ] - xy[1, ]
  if (sum(direction^2) == 0) {
    cli::cli_abort("The two midline landmarks must be distinct.", class = "tbimagR_error_input")
  }
  foot <- xy[1, ] + direction * sum((xy[3, ] - xy[1, ]) * direction) / sum(direction^2)
  shift <- compute_midline_shift(points[1, ], points[2, ], points[3, ])
  p <- plot_slice(img, mask, slice = round(xyz[3, 3]), window = window, labels = labels) +
    ggplot2::annotate("segment", x = xy[1, 1], xend = xy[2, 1],
                      y = xy[1, 2], yend = xy[2, 2], colour = "#56B4E9", linetype = "dashed") +
    ggplot2::annotate("segment", x = foot[1], xend = xy[3, 1],
                      y = foot[2], yend = xy[3, 2], colour = "#F0E442", linewidth = 1.2) +
    ggplot2::annotate("point", x = xy[, 1], y = xy[, 2], colour = "#F0E442", size = 2) +
    ggplot2::labs(title = "Midline displacement", subtitle = sprintf("%+.1f mm in world coordinates", shift))
  attr(p, "midline_shift_mm") <- shift
  p
}

#' Show the Calipers Used by the ABC/2 Estimate
#'
#' Draws A (the maximum corner-to-corner diameter) and B (the perpendicular
#' extent) on the largest lesion slice. The image is first put in RAS order;
#' calculations use those native planes. Oblique/sheared acquisitions must
#' be resliced explicitly. For an irregular or multifocal mask, the calipers
#' span its full extent and may overestimate a single-haematoma volume.
#'
#' @inheritParams plot_slice
#' @inheritParams abc2_from_mask
#' @return A ggplot with the calculation stored as `abc2`.
#' @export
#' @examples
#' plot_abc2(tbi_example("ct_marshall6"), tbi_example("ct_marshall6", "mask"), label = 1)
plot_abc2 <- function(img, mask, label = 1L, weights = TRUE,
                      window = "subdural", pixdim = NULL, labels = tbi_labels()) {
  img <- resolve_image(img, pixdim)
  mask <- reorient_ras(resolve_paired_image(mask, img))
  img <- reorient_ras(img)
  linear <- img$affine[1:3, 1:3]
  if (max(abs(linear - diag(diag(linear)))) > 1e-5) {
    cli::cli_abort("Reslice oblique or sheared images before plotting ABC/2 calipers.",
                   class = "tbimagR_error_input")
  }
  selected <- !is.na(mask$data) & mask$data == label
  if (!any(selected)) {
    cli::cli_abort("The selected label has no voxels.", class = "tbimagR_error_input")
  }
  slice <- which.max(apply(selected, 3, sum))
  calipers <- slice_diameters(selected[, , slice], img$pixdim[1:2], details = TRUE)
  result <- abc2_from_mask(mask, label = label, weights = weights)
  p <- plot_slice(img, mask, slice = slice, window = window, labels = labels)
  for (name in c("a", "b")) {
    xy <- calipers[[paste0(name, "_points")]]
    p <- p + ggplot2::annotate("segment", x = xy[1, 1], xend = xy[2, 1],
                              y = xy[1, 2], yend = xy[2, 2], linewidth = .85,
                              colour = if (name == "a") "#F0E442" else "#56B4E9")
  }
  p <- p + ggplot2::labs(title = "ABC/2: inspect the geometric assumption",
    subtitle = sprintf("A %.1f \u00b7 B %.1f \u00b7 C %.1f cm | %.1f mL (voxel count %.1f mL)",
      result$a_cm, result$b_cm, result$c_cm, result$abc2_ml, result$voxel_ml),
    caption = "A: yellow \u00b7 B: blue \u00b7 C: slice extent with the selected weighting") +
    ggplot2::theme(plot.caption = ggplot2::element_text(colour = "grey80", size = 9))
  attr(p, "abc2") <- result
  p
}
