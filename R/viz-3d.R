#' Reconstruct the Exact Boundary of Labelled Voxels
#'
#' Triangulates the exposed faces of each selected voxel class. This is an
#' exact, unsmoothed voxel-boundary surface, not a subvoxel anatomical
#' estimate. Adjacent voxels of the same class share no interior face.
#' Image edges are closed; vertices lie half a voxel from voxel centres.
#' The full affine maps vertices into RAS world millimetres, including
#' shear and reflections. Triangle winding is outward even for a reflected
#' affine. Numeric volumes always come from the original labelled voxels.
#'
#' @param mask Label map as a `tbi_image`, NIfTI path, or array.
#' @param labels Data frame with unique integer `label` and `name` columns.
#' @param select Integer vector of positive labels to include; `NULL` includes
#'   all nonzero labels present. Unlisted labels receive a numeric name.
#' @param pixdim Voxel size in mm for a plain array.
#' @param max_triangles Maximum number of triangles; larger surfaces fail
#'   with an actionable message, without silently simplifying the data.
#' @return A `tbi_mesh` list containing `vertices` (world mm), `triangles`
#'   (one-based indices), per-triangle `label` and `component`, a `summary`
#'   table of source-mask volumes, and geometry/provenance metadata. Component
#'   identifiers are numbered within each class using 6-neighbour connectivity.
#' @export
#' @examples
#' mesh <- lesion_mesh(tbi_example("ct_marshall2", "mask"))
#' mesh$summary
#' plot_lesion_3d(mesh)
lesion_mesh <- function(mask, labels = tbi_labels(), select = NULL,
                        pixdim = NULL, max_triangles = 200000L) {
  img <- resolve_image(mask, pixdim)
  check_labels(labels)
  if (!is.numeric(labels$label) || anyNA(labels$label) || anyDuplicated(labels$label) ||
      anyNA(labels$name) || any(labels$label != floor(labels$label))) {
    cli::cli_abort("{.arg labels} needs unique integer labels and nonmissing names.",
                   class = "tbimagR_error_input")
  }
  x <- img$data
  if (any(!is.finite(x)) || any(x < 0 | x != floor(x))) {
    cli::cli_abort("{.arg mask} must contain finite, nonnegative integer labels.",
                   class = "tbimagR_error_input")
  }
  if (length(max_triangles) != 1L || !is.finite(max_triangles) ||
      max_triangles < 0 || max_triangles != floor(max_triangles)) {
    cli::cli_abort("{.arg max_triangles} must be a nonnegative integer.",
                   class = "tbimagR_error_input")
  }
  if (is.null(select)) select <- sort(unique(as.vector(x[x > 0])))
  if (!is.numeric(select) || anyNA(select) || any(!is.finite(select)) ||
      any(select <= 0 | select != floor(select))) {
    cli::cli_abort("{.arg select} must contain positive integer labels.",
                   class = "tbimagR_error_input")
  }
  select <- sort(unique(select))
  vertices <- triangles <- face_labels <- components <- list()
  nvert <- ntri <- 0L
  counts <- numeric(length(select))
  dims <- dim(x)
  for (li in seq_along(select)) {
    lab <- select[li]
    inside <- x == lab
    positions <- which(inside, arr.ind = TRUE)
    counts[li] <- nrow(positions)
    if (!nrow(positions)) next
    comp <- label_components(inside, connectivity = 6L)
    for (axis in 1:3) for (direction in c(-1L, 1L)) {
      neighbour <- positions
      neighbour[, axis] <- neighbour[, axis] + direction
      valid <- neighbour[, axis] >= 1L & neighbour[, axis] <= dims[axis]
      exposed <- !valid
      exposed[valid] <- !inside[neighbour[valid, , drop = FALSE]]
      pos <- positions[exposed, , drop = FALSE]
      n <- nrow(pos)
      if (!n) next
      if (ntri + 2 * n > max_triangles) {
        cli::cli_abort(c("Surface exceeds {.arg max_triangles} ({max_triangles}).",
                        "i" = "Select fewer classes or explicitly increase the limit; no simplification was applied."),
                       class = "tbimagR_error_input")
      }
      # Integer doubled coordinates avoid rounding when welding vertices.
      centres <- 2 * (pos - 1L)
      centres[, axis] <- centres[, axis] + direction
      u <- axis %% 3L + 1L
      v <- (axis + 1L) %% 3L + 1L
      offsets <- matrix(0, 4L, 3L)
      offsets[, u] <- c(-1, 1, 1, -1)
      offsets[, v] <- c(-1, -1, 1, 1)
      if (direction < 0) offsets <- offsets[c(1, 4, 3, 2), , drop = FALSE]
      q <- do.call(rbind, lapply(seq_len(4L), function(j) {
        sweep(centres, 2L, offsets[j, ], "+")
      }))
      idx <- seq_len(n)
      tri <- rbind(cbind(idx, idx + n, idx + 2L * n),
                   cbind(idx, idx + 2L * n, idx + 3L * n)) + nvert
      vertices[[length(vertices) + 1L]] <- q
      triangles[[length(triangles) + 1L]] <- tri
      face_labels[[length(face_labels) + 1L]] <- rep(lab, 2L * n)
      components[[length(components) + 1L]] <- rep(comp[pos], 2L)
      nvert <- nvert + nrow(q)
      ntri <- ntri + nrow(tri)
    }
  }
  if (length(vertices)) {
    vv <- do.call(rbind, vertices)
    keys <- paste(vv[, 1L], vv[, 2L], vv[, 3L], sep = ":")
    unique_vertex <- !duplicated(keys)
    map <- match(keys, keys[unique_vertex])
    tt <- matrix(map[do.call(rbind, triangles)], ncol = 3L)
    vv <- (cbind(vv[unique_vertex, , drop = FALSE] / 2, 1) %*%
             t(img$affine))[, 1:3, drop = FALSE]
    if (det(img$affine[1:3, 1:3]) < 0) tt <- tt[, c(1L, 3L, 2L), drop = FALSE]
  } else {
    vv <- matrix(numeric(), ncol = 3L)
    tt <- matrix(integer(), ncol = 3L)
  }
  colnames(vv) <- c("x", "y", "z")
  colnames(tt) <- c("a", "b", "c")
  names <- as.character(labels$name[match(select, labels$label)])
  names[is.na(names)] <- paste("Label", select[is.na(names)])
  cols <- unname(pal_lesion()[names])
  cols[is.na(cols)] <- "#AA88CC"
  summary <- data.frame(label = select, name = names, colour = cols,
                        n_voxels = counts,
                        volume_ml = counts * abs(det(img$affine[1:3, 1:3])) / 1000)
  structure(list(vertices = vv, triangles = tt,
                 label = unlist(face_labels, use.names = FALSE),
                 component = unlist(components, use.names = FALSE),
                 summary = summary,
                 source = list(dim = dims, affine = img$affine, pixdim = img$pixdim),
                 method = "exact voxel boundary", coordinate_system = "RAS mm",
                 smoothed = FALSE, simplified = FALSE), class = "tbi_mesh")
}

#' Draw a Shaded Static View of Lesion Surfaces
#'
#' Orthographic projection of the same world-coordinate mesh used by
#' [view_lesions()]. All surfaces retain the voxel resolution. A `context`
#' mesh may show an explicitly supplied brain/head mask, but is not a
#' cortical reconstruction. Camera angles change only the display.
#'
#' @param mesh A `tbi_mesh` from [lesion_mesh()].
#' @param context Optional context `tbi_mesh`, drawn translucently.
#' @param azimuth,elevation Camera angles in degrees; elevation must lie
#'   between -89 and 89.
#' @param opacity Opacity of lesion faces, from zero to one.
#' @param context_alpha Opacity of context faces, from zero to one.
#' @param title Plot title.
#' @return A ggplot object, usable with [save_fig()] or `ggsave()`.
#' @export
#' @examples
#' plot_lesion_3d(lesion_mesh(tbi_example("ct_marshall6", "mask")))
plot_lesion_3d <- function(mesh, context = NULL, azimuth = 35, elevation = 25,
                           opacity = 0.95, context_alpha = 0.08,
                           title = "Lesion surfaces") {
  check_tbi_mesh(mesh)
  if (!is.null(context)) check_tbi_mesh(context)
  check_mesh_camera(azimuth, elevation)
  if (length(opacity) != 1L || !is.finite(opacity) || opacity < 0 || opacity > 1 ||
      length(context_alpha) != 1L || !is.finite(context_alpha) ||
      context_alpha < 0 || context_alpha > 1) {
    cli::cli_abort("Surface opacities must lie between zero and one.",
                   class = "tbimagR_error_input")
  }
  frame <- mesh_plot_frame(mesh, azimuth, elevation, opacity)
  if (!is.null(context)) {
    cf <- mesh_plot_frame(context, azimuth, elevation, context_alpha)
    cf$face <- paste0("context-", cf$face)
    frame <- rbind(cf, frame)
  }
  if (nrow(frame)) {
    frame <- frame[order(frame$depth, frame$face, frame$corner), ]
    frame$face <- factor(frame$face, levels = unique(frame$face))
  }
  legend <- mesh$summary[mesh$summary$n_voxels > 0, , drop = FALSE]
  p <- ggplot2::ggplot(frame, ggplot2::aes(.data$u, .data$v)) +
    ggplot2::geom_polygon(ggplot2::aes(group = .data$face, fill = .data$colour,
                                      alpha = .data$alpha), colour = NA) +
    ggplot2::scale_fill_identity() + ggplot2::scale_alpha_identity() +
    ggplot2::coord_equal(expand = TRUE) +
    ggplot2::labs(title = title,
                  subtitle = "Exact voxel boundary \u00b7 RAS world coordinates",
                  caption = "Source-mask volume; unsmoothed voxel faces") +
    ggplot2::theme_void(base_size = 11) +
    ggplot2::theme(plot.background = ggplot2::element_rect(fill = "#101927", colour = NA),
                   plot.title = ggplot2::element_text(colour = "white", face = "bold"),
                   plot.subtitle = ggplot2::element_text(colour = "#BCCADA", size = 9),
                   plot.caption = ggplot2::element_text(colour = "#BCCADA", size = 8),
                   legend.position = "bottom", legend.text = ggplot2::element_text(colour = "white"),
                   legend.background = ggplot2::element_rect(fill = "#101927", colour = NA))
  if (nrow(legend)) {
    legend$text <- paste0(legend$name, " \u00b7 ", formatC(legend$volume_ml, digits = 2, format = "f"), " mL")
    p <- p + ggplot2::geom_point(data = legend,
        ggplot2::aes(x = NA_real_, y = NA_real_, colour = .data$text),
        inherit.aes = FALSE, na.rm = TRUE) +
      ggplot2::scale_colour_manual(values = stats::setNames(legend$colour, legend$text),
        name = NULL, guide = ggplot2::guide_legend(override.aes = list(shape = 15, size = 4)))
  }
  if (!nrow(frame)) {
    p <- p + ggplot2::annotate("text", x = 0, y = 0,
      label = "No selected foreground voxels", colour = "white")
  } else {
    camera <- mesh_camera(azimuth, elevation)
    ur <- range(frame$u); vr <- range(frame$v)
    span <- min(diff(ur), diff(vr)) * 0.12
    origin <- c(ur[1L] + diff(ur) * 0.08, vr[1L] + diff(vr) * 0.08)
    axes <- data.frame(u = origin[1L], v = origin[2L],
                        end_u = origin[1L] + span * camera$right,
                        end_v = origin[2L] + span * camera$up,
                        text = c("R", "A", "S"))
    p <- p + ggplot2::geom_segment(data = axes,
      ggplot2::aes(x = .data$u, y = .data$v, xend = .data$end_u, yend = .data$end_v),
      inherit.aes = FALSE, colour = "#91CAFF", linewidth = 0.4) +
      ggplot2::geom_text(data = axes,
        ggplot2::aes(x = .data$end_u, y = .data$end_v, label = .data$text),
        inherit.aes = FALSE, colour = "#C2E4FF", size = 2.8, vjust = -0.5)
  }
  p
}

check_tbi_mesh <- function(mesh) {
  if (!inherits(mesh, "tbi_mesh") || !is.matrix(mesh$vertices) ||
      ncol(mesh$vertices) != 3L || !is.matrix(mesh$triangles) ||
      ncol(mesh$triangles) != 3L || any(!is.finite(mesh$vertices)) ||
      anyNA(mesh$triangles) || any(mesh$triangles != floor(mesh$triangles)) ||
      any(mesh$triangles < 1 | mesh$triangles > nrow(mesh$vertices)) ||
      length(mesh$label) != nrow(mesh$triangles)) {
    cli::cli_abort("{.arg mesh} must be a valid object from {.fn lesion_mesh}.",
                   class = "tbimagR_error_input")
  }
  invisible(mesh)
}

check_mesh_camera <- function(azimuth, elevation) {
  if (length(azimuth) != 1L || !is.finite(azimuth) || length(elevation) != 1L ||
      !is.finite(elevation) || abs(elevation) > 89) {
    cli::cli_abort("Camera angles must be finite; elevation must be between -89 and 89 degrees.",
                   class = "tbimagR_error_input")
  }
}

mesh_camera <- function(azimuth, elevation) {
  a <- azimuth * pi / 180
  e <- elevation * pi / 180
  list(right = c(-sin(a), cos(a), 0),
       up = c(-sin(e) * cos(a), -sin(e) * sin(a), cos(e)),
       view = c(cos(e) * cos(a), cos(e) * sin(a), sin(e)))
}

mesh_plot_frame <- function(mesh, azimuth, elevation, alpha) {
  empty <- data.frame(u = numeric(), v = numeric(), face = character(),
                      corner = integer(), depth = numeric(), colour = character(), alpha = numeric())
  if (!nrow(mesh$triangles)) return(empty)
  camera <- mesh_camera(azimuth, elevation)
  a <- mesh$vertices[mesh$triangles[, 1L], , drop = FALSE]
  b <- mesh$vertices[mesh$triangles[, 2L], , drop = FALSE]
  c <- mesh$vertices[mesh$triangles[, 3L], , drop = FALSE]
  ab <- b - a
  ac <- c - a
  normal <- cbind(ab[, 2L] * ac[, 3L] - ab[, 3L] * ac[, 2L],
                  ab[, 3L] * ac[, 1L] - ab[, 1L] * ac[, 3L],
                  ab[, 1L] * ac[, 2L] - ab[, 2L] * ac[, 1L])
  normal <- normal / sqrt(rowSums(normal^2))
  visible <- as.vector(normal %*% camera$view) > 0
  if (!any(visible)) return(empty)
  tri <- mesh$triangles[visible, , drop = FALSE]
  points <- mesh$vertices[as.vector(t(tri)), , drop = FALSE]
  shade <- 0.48 + 0.52 * pmax(0, as.vector(normal[visible, , drop = FALSE] %*%
                                           ((camera$view + camera$up) / sqrt(2))))
  colour <- mesh$summary$colour[match(mesh$label[visible], mesh$summary$label)]
  rgb <- grDevices::col2rgb(colour) / 255
  rgb <- sweep(rgb, 2L, shade, "*")
  colour <- grDevices::rgb(rgb[1L, ], rgb[2L, ], rgb[3L, ])
  data.frame(u = as.vector(points %*% camera$right),
             v = as.vector(points %*% camera$up),
             face = rep(as.character(which(visible)), each = 3L),
             corner = rep(1:3, times = nrow(tri)),
             depth = rep(as.vector(((a[visible, , drop = FALSE] + b[visible, , drop = FALSE] +
                                      c[visible, , drop = FALSE]) / 3) %*% camera$view), each = 3L),
             colour = rep(colour, each = 3L), alpha = alpha)
}
