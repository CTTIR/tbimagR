#' Haematoma Volume by the ABC/2 Rule
#'
#' The ABC/2 rule (Kothari et al. 1996) estimates the volume of an
#' intracranial haematoma as half the product of three diameters, as if the
#' haematoma were an ellipsoid:
#' \deqn{V = A \times B \times C / 2}
#' with A the largest diameter on the axial slice with the largest
#' haematoma area, B the largest diameter perpendicular to A on the same
#' slice, and C the number of slices with haematoma times the slice
#' thickness. Kothari et al. weight each slice by its haematoma area
#' relative to the largest slice: 1 if at least 75 %, 0.5 if 25 to 75 %,
#' 0 if less than 25 %. With A, B and C in cm the result is in mL.
#'
#' - `compute_abc2()` takes the three diameters, e.g. measured by a reader
#'   with calipers.
#' - `abc2_from_mask()` measures A, B and C on a segmentation and returns
#'   the ABC/2 volume next to the voxel-count volume. This shows how far the
#'   bedside estimate is from the segmented volume, which is useful in
#'   teaching and when comparing studies that used either method.
#'
#' The slice weights were introduced for irregular haemorrhages. On a smooth
#' ellipsoid they shorten C to about 0.68 of its height, so the weighted
#' ABC/2 is about 32 % below the true volume; with `weights = FALSE` ABC/2
#' is close to the ellipsoid volume (about 5 % below it, as 1/2 stands in
#' for pi/6). The example below shows both.
#'
#' `abc2_from_mask()` takes B as the width of the haematoma perpendicular
#' to A (its extent in that direction). For ellipses and other convex,
#' symmetric shapes this is the largest diameter perpendicular to A, as
#' Kothari et al. define it; for crescent or irregular shapes it can be
#' larger.
#'
#' The ellipsoid assumption fits epidural haematomas and round contusions
#' better than crescent-shaped subdural haematomas, for which ABC/2 tends to
#' overestimate the volume (Gebel et al. 1998).
#'
#' @param a_cm,b_cm,c_cm Numeric. Diameters A, B and C in cm.
#' @return `compute_abc2()`: numeric vector of volumes in mL.
#' @references Kothari RU, Brott T, Broderick JP, et al. (1996). The ABCs of
#'   measuring intracerebral hemorrhage volumes. *Stroke* 27(8):1304--1305.
#'   \doi{10.1161/01.str.27.8.1304}
#'
#'   Gebel JM, Sila CA, Sloan MA, et al. (1998). Comparison of the ABC/2
#'   estimation technique to computer-assisted volumetric analysis of
#'   intraparenchymal and subdural hematomas complicating the GUSTO-1 trial.
#'   *Stroke* 29(9):1799--1801. \doi{10.1161/01.str.29.9.1799}
#' @export
#' @examples
#' compute_abc2(a_cm = 4, b_cm = 3, c_cm = 2)
compute_abc2 <- function(a_cm, b_cm, c_cm) {
  check_metric_inputs(a_cm = a_cm, b_cm = b_cm, c_cm = c_cm)
  out <- a_cm * b_cm * c_cm / 2
  out[!is.na(out) & (rep_len(a_cm, length(out)) < 0 |
                       rep_len(b_cm, length(out)) < 0 |
                       rep_len(c_cm, length(out)) < 0)] <- NA_real_
  out
}

#' @rdname compute_abc2
#' @param mask A label map: a `tbi_image`, a NIfTI path, or an array (then
#'   `pixdim` is needed). The third array dimension must be the slice
#'   direction (axial for a standard head CT).
#' @param label Integer. The label value of the haematoma. Default 1.
#' @param pixdim Numeric vector of length 3 (mm). Only for a plain array.
#' @param weights Logical. Apply Kothari's slice weights to C (default
#'   `TRUE`), or count every slice with haematoma fully (`FALSE`).
#' @return `abc2_from_mask()`: tibble with one row: `label`, `a_cm`, `b_cm`,
#'   `c_cm`, `n_slices`, `abc2_ml` and `voxel_ml` (the volume by voxel
#'   count). All volumes are 0 if the label is absent.
#' @export
#' @examples
#' # An ellipsoid with semi-axes 20, 15 and 10 mm: true volume 12.6 mL
#' g <- expand.grid(x = 1:60, y = 1:60, z = 1:40)
#' inside <- ((g$x - 30.5) / 20)^2 + ((g$y - 30.5) / 15)^2 +
#'   ((g$z - 20.5) / 10)^2 <= 1
#' mask <- array(as.integer(inside), c(60, 60, 40))
#' abc2_from_mask(mask, pixdim = c(1, 1, 1))
#' abc2_from_mask(mask, pixdim = c(1, 1, 1), weights = FALSE)
abc2_from_mask <- function(mask, label = 1L, pixdim = NULL, weights = TRUE) {
  img <- resolve_image(mask, pixdim)
  data <- img$data
  in_label <- !is.na(data) & data == label
  voxel_ml <- sum(in_label) * voxel_volume_mm3(img) / 1000
  empty <- tibble::tibble(label = as.integer(label), a_cm = 0, b_cm = 0,
                          c_cm = 0, n_slices = 0L, abc2_ml = 0,
                          voxel_ml = voxel_ml)
  if (!any(in_label)) {
    return(empty)
  }

  area <- apply(in_label, 3, sum)
  ref <- which.max(area)
  ratio <- area / area[ref]
  w <- if (isTRUE(weights)) {
    ifelse(ratio >= 0.75, 1, ifelse(ratio >= 0.25, 0.5, 0))
  } else {
    as.numeric(area > 0)
  }
  c_cm <- sum(w) * img$pixdim[3] / 10

  ab <- slice_diameters(in_label[, , ref], img$pixdim[1:2])
  tibble::tibble(
    label = as.integer(label),
    a_cm = ab[["a"]] / 10,
    b_cm = ab[["b"]] / 10,
    c_cm = c_cm,
    n_slices = sum(area > 0),
    abc2_ml = (ab[["a"]] / 10) * (ab[["b"]] / 10) * c_cm / 2,
    voxel_ml = voxel_ml
  )
}

# Largest diameter (a) of a 2D binary slice and the largest extent
# perpendicular to it (b), in mm, measured on the pixel corners so that a
# single pixel has the extent of its size.
slice_diameters <- function(slice, pix, details = FALSE) {
  idx <- which(slice, arr.ind = TRUE)
  cx <- (idx[, 1] - 1) * pix[1]
  cy <- (idx[, 2] - 1) * pix[2]
  hx <- pix[1] / 2
  hy <- pix[2] / 2
  pts <- rbind(
    cbind(cx - hx, cy - hy), cbind(cx + hx, cy - hy),
    cbind(cx - hx, cy + hy), cbind(cx + hx, cy + hy)
  )
  pts <- unique(pts)
  hull <- pts[grDevices::chull(pts), , drop = FALSE]
  dmat <- as.matrix(stats::dist(hull))
  best <- which(dmat == max(dmat), arr.ind = TRUE)[1, ]
  a <- dmat[best[1], best[2]]
  dir <- (hull[best[2], ] - hull[best[1], ]) / a
  normal <- c(-dir[2], dir[1])
  proj <- hull %*% normal
  if (isTRUE(details)) {
    along <- mean(range(hull %*% dir))
    return(list(a = a, b = max(proj) - min(proj),
                a_points = hull[best, , drop = FALSE],
                b_points = rbind(along * dir + min(proj) * normal,
                                 along * dir + max(proj) * normal)))
  }
  c(a = a, b = max(proj) - min(proj))
}

#' Maximal Thickness of an Extra-axial Haematoma
#'
#' Approximates the maximal thickness of a lesion, as measured by a reader
#' perpendicular to the skull for subdural and epidural haematomas, by the
#' diameter of the largest circle that fits inside the lesion on any slice.
#' It is computed in mm in each slice from the largest distance between a
#' lesion pixel and the nearest pixel outside the lesion, and is accurate to
#' about one pixel.
#'
#' In the Brain Trauma Foundation surgical guidelines (Bullock et al. 2006)
#' a thickness above 10 mm is an indication for evacuating an acute
#' subdural haematoma. For epidural haematoma the main criterion is a
#' volume above 30 mL; a thickness below 15 mm is one of the conditions for
#' non-operative management. A reader's caliper measurement remains the
#' reference.
#'
#' @inheritParams abc2_from_mask
#' @return Numeric. Maximal thickness in mm (0 if the label is absent).
#' @export
#' @examples
#' # A slab 7 voxels thick at 1 mm in-plane resolution
#' mask <- array(0L, c(30, 30, 3))
#' mask[5:11, 3:28, 1:3] <- 2L
#' lesion_thickness(mask, label = 2, pixdim = c(1, 1, 5))
lesion_thickness <- function(mask, label = 1L, pixdim = NULL) {
  img <- resolve_image(mask, pixdim)
  in_label <- !is.na(img$data) & img$data == label
  if (!any(in_label)) {
    return(0)
  }
  pix <- img$pixdim[1:2]
  best <- 0
  for (k in which(apply(in_label, 3, any))) {
    sl <- in_label[, , k]
    padded <- matrix(FALSE, nrow(sl) + 2L, ncol(sl) + 2L)
    padded[2:(nrow(sl) + 1L), 2:(ncol(sl) + 1L)] <- sl
    inside <- which(padded, arr.ind = TRUE)
    outside <- which(!padded, arr.ind = TRUE)
    # Only background pixels next to the lesion can be nearest.
    near <- outside[
      outside[, 1] >= min(inside[, 1]) - 1 & outside[, 1] <= max(inside[, 1]) + 1 &
        outside[, 2] >= min(inside[, 2]) - 1 & outside[, 2] <= max(inside[, 2]) + 1,
      , drop = FALSE
    ]
    border <- near[is_border(near, padded), , drop = FALSE]
    d <- nearest_distance(inside, border, pix)
    best <- max(best, 2 * max(d) - min(pix))
  }
  best
}

# Background pixels with a lesion pixel among their 8 neighbours.
is_border <- function(px, mat) {
  hit <- logical(nrow(px))
  for (di in -1:1) for (dj in -1:1) {
    if (di == 0 && dj == 0) next
    i <- px[, 1] + di
    j <- px[, 2] + dj
    ok <- i >= 1 & i <= nrow(mat) & j >= 1 & j <= ncol(mat)
    hit[ok] <- hit[ok] | mat[cbind(i[ok], j[ok])]
  }
  hit
}

# Distance (mm) from each `from` pixel to its nearest `to` pixel, in chunks.
nearest_distance <- function(from, to, pix) {
  fx <- from[, 1] * pix[1]
  fy <- from[, 2] * pix[2]
  tx <- to[, 1] * pix[1]
  ty <- to[, 2] * pix[2]
  out <- numeric(nrow(from))
  chunk <- max(1L, floor(2e6 / max(1L, nrow(to))))
  for (s in seq(1L, nrow(from), by = chunk)) {
    e <- min(nrow(from), s + chunk - 1L)
    dx <- outer(fx[s:e], tx, `-`)
    dy <- outer(fy[s:e], ty, `-`)
    out[s:e] <- sqrt(apply(dx^2 + dy^2, 1, min))
  }
  out
}
