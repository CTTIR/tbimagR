#' Brain Mask and Skull Stripping for Head CT
#'
#' `ct_brain_mask()` finds the intracranial space on a non-contrast head CT
#' with Hounsfield-unit thresholds and morphology, without external tools.
#' `skull_strip()` applies a brain mask to an image. For MRI, or as a
#' learned alternative on CT, use [synthstrip_brain()] (FreeSurfer).
#'
#' The method uses the 0 to 100 HU brain window of Muschelli et al. (2015);
#' their validated pipeline then smooths the image and runs FSL BET, while
#' the morphological steps below are tbimagR's own. They were validated
#' against the expert brain masks of Seg-CQ500 (51 scans: median Dice
#' 0.983, haemorrhage coverage 1.000; see the package's `validation/`
#' folder on GitHub). The steps:
#'
#' 1. The image is reduced to a coarse grid (`grid_mm`, default 2 mm) by
#'    block averaging, which makes the steps below fast and robust to noise.
#' 2. Bone is everything at or above `bone_hu` (default 300 HU). The head
#'    is the largest connected part above -500 HU.
#' 3. Candidate tissue is head tissue in `brain_hu` (default 0 to 100 HU:
#'    CSF, brain, oedema and fresh blood) that is not bone.
#' 4. Opening: the candidate is eroded by `erode_mm` (default 4 mm) to cut
#'    the thin bridges through the skull base and orbits; the largest
#'    connected part is kept, together with other large parts that lie
#'    inside the bone ring (thin slabs can split the brain), and the result
#'    is dilated back and limited to the candidate again.
#' 5. The result grows by up to `extra_mm` (default 6 mm) through
#'    candidate tissue only, so it reaches the inner table of the skull and
#'    includes thin extra-axial collections without crossing bone.
#' 6. Holes are filled (e.g. calcified choroid plexus) and the mask is taken
#'    back to the full grid, where bone voxels are removed once more.
#' 7. At full resolution the mask grows by up to one coarse block through
#'    tissue, so it ends at the inner table rather than up to one block
#'    short of it. On 51 Seg-CQ500 scans this raised the median Dice with
#'    the reference brain mask from 0.965 to 0.983, and it keeps thin
#'    subdural and epidural collections inside the mask.
#'
#' Extra-axial haematomas lie inside the skull and are part of the mask;
#' that is intended, so that lesion masks stay inside it. Check every mask
#' visually, e.g. `plot_slice(ct, mask)`: images with large skull defects
#' (craniectomy), strong metal artefacts or a cut-off field of view can fail.
#'
#' @param img A head CT in Hounsfield units: a `tbi_image`, a NIfTI path, or
#'   an array (then `pixdim` is needed).
#' @param brain_hu Numeric vector of length 2. HU range of intracranial
#'   tissue. Default `c(0, 100)`.
#' @param bone_hu Numeric. HU at or above which a voxel is bone. Default 300.
#' @param erode_mm Numeric. Radius (mm) of the opening that separates the
#'   brain from extracranial soft tissue. Default 4.
#' @param extra_mm Numeric. Distance (mm) the mask may grow through
#'   candidate tissue after the opening. Default 6.
#' @param grid_mm Numeric. Spacing (mm) of the coarse working grid. Default
#'   2. Use the voxel size or less to work on the full grid (slower).
#' @param pixdim Numeric vector of length 3 (mm), for plain arrays.
#' @return `ct_brain_mask()`: a `tbi_image` with 1 inside the brain mask and
#'   0 outside, in the grid of `img`.
#' @references Muschelli J, Ullman NL, Mould WA, et al. (2015). Validated
#'   automatic brain extraction of head CT images. *NeuroImage*
#'   114:379--385. \doi{10.1016/j.neuroimage.2015.03.074}
#' @seealso [synthstrip_brain()], [register_images()]
#' @export
#' @examples
#' ct <- read_image(tbi_example("ct_marshall6"))
#' brain <- ct_brain_mask(ct)
#' sum(brain$data) * prod(brain$pixdim) / 1000   # mL
#' stripped <- skull_strip(ct, brain)
#' plot_slice(stripped)
ct_brain_mask <- function(img, brain_hu = c(0, 100), bone_hu = 300,
                          erode_mm = 4, extra_mm = 6, grid_mm = 2,
                          pixdim = NULL) {
  img <- resolve_image(img, pixdim)
  check_metric_inputs(erode_mm = erode_mm, extra_mm = extra_mm,
                      grid_mm = grid_mm, bone_hu = bone_hu)
  if (!is.numeric(brain_hu) || length(brain_hu) != 2L ||
        brain_hu[1] >= brain_hu[2]) {
    cli::cli_abort("{.arg brain_hu} must be two increasing numbers.",
                   class = "tbimagR_error_input")
  }
  x <- img$data
  x[is.na(x)] <- -1024
  d <- dim(x)
  block <- pmax(1L, as.integer(floor(grid_mm / img$pixdim)))
  small <- block_reduce(x, block)
  pd <- img$pixdim * block

  head <- small > -500
  head <- largest_component(head)
  bone <- small >= bone_hu
  cand <- head & small >= brain_hu[1] & small <= brain_hu[2] & !bone

  r <- pmax(1L, as.integer(round(erode_mm / pd)))
  core <- erode_mask(cand, r)
  if (!any(core)) {
    cli::cli_warn(
      "No brain found: check that the image is a head CT in HU.",
      class = "tbimagR_warning_mask"
    )
    return(new_tbi_image(array(0L, d), img$pixdim, img$affine, NA_character_))
  }
  core <- intracranial_components(core, bone)
  brain <- dilate_mask(core, r) & cand
  # Geodesic growth through non-bone tissue reaches the inner table, so
  # that thin extra-axial collections are included.
  # Each axis gets its own budget of steps so that the growth stays within
  # `extra_mm` also along thick slices.
  budget <- as.integer(floor(extra_mm / pd + 1e-9))
  n_grow <- max(1L, max(budget))
  for (i in seq_len(n_grow)) {
    grown <- dilate_mask(brain, as.integer(budget >= i)) & cand
    if (identical(grown, brain)) break
    brain <- grown
  }
  brain <- fill_holes(brain)

  full <- block_expand(brain, block, d)
  tissue <- x < bone_hu & x > brain_hu[1] - 50
  full <- full & tissue
  # The coarse grid ends up to one block short of the inner table; grow at
  # full resolution, through tissue only, by up to one block.
  full <- refine_to_tissue(full, tissue, brain, block)
  out <- array(as.integer(full), d)
  new_tbi_image(out, img$pixdim, img$affine, NA_character_)
}

#' @rdname ct_brain_mask
#' @param mask A brain mask in the grid of `img` (non-zero = brain), e.g.
#'   from `ct_brain_mask()` or [synthstrip_brain()].
#' @param fill Value for voxels outside the mask. Default `NA`; use e.g.
#'   `-1024` to keep a valid CT.
#' @return `skull_strip()`: `img` with voxels outside the mask set to
#'   `fill`.
#' @export
skull_strip <- function(img, mask, fill = NA, pixdim = NULL) {
  img <- resolve_image(img, pixdim)
  mask <- resolve_image(mask, img$pixdim)
  if (!identical(dim(mask$data), dim(img$data))) {
    cli::cli_abort("{.arg mask} must have the dimensions of {.arg img}.",
                   class = "tbimagR_error_input")
  }
  out <- img$data
  if (is.na(fill) && is.integer(out)) storage.mode(out) <- "double"
  out[is.na(mask$data) | mask$data == 0] <- fill
  new_tbi_image(out, img$pixdim, img$affine, NA_character_)
}

# --- morphology helpers (logical 3D arrays) ---------------------------------

# Shift a logical array by `by` voxels along `axis`, padding with FALSE.
shift_mask <- function(x, axis, by) {
  d <- dim(x)
  out <- array(FALSE, d)
  if (abs(by) >= d[axis]) return(out)
  src <- seq_len(d[axis] - abs(by)) + max(0L, -by)
  dst <- seq_len(d[axis] - abs(by)) + max(0L, by)
  idx_src <- rep(list(TRUE), 3L)
  idx_dst <- rep(list(TRUE), 3L)
  idx_src[[axis]] <- src
  idx_dst[[axis]] <- dst
  out <- do.call(`[<-`, c(list(out), idx_dst,
                          list(value = do.call(`[`, c(list(x), idx_src,
                                                      list(drop = FALSE))))))
  out
}

# Dilation with a box of half-widths r (voxels per axis); separable.
dilate_mask <- function(x, r) {
  for (axis in 1:3) {
    if (r[axis] < 1L) next
    acc <- x
    for (k in seq_len(r[axis])) {
      acc <- acc | shift_mask(x, axis, k) | shift_mask(x, axis, -k)
    }
    x <- acc
  }
  x
}

erode_mask <- function(x, r) !dilate_mask(!x, r)

largest_component <- function(x) {
  if (!any(x)) return(x)
  comp <- label_components(x, connectivity = 6L)
  sizes <- tabulate(comp[comp > 0])
  comp == which.max(sizes)
}

# The largest connected part of the eroded brain candidate, plus other
# large parts (at least 1 % of it) that lie mostly inside the skull, i.e.
# in the area that the bone encloses on each axial slice. Thin slabs and
# deep sulci can split the brain after erosion; face and neck tissue lies
# outside the bone ring and stays out.
intracranial_components <- function(core, bone) {
  if (!any(core)) return(core)
  comp <- label_components(core, connectivity = 6L)
  sizes <- tabulate(comp[comp > 0])
  big <- which.max(sizes)
  other <- setdiff(which(sizes >= 0.01 * sizes[big]), big)
  if (!length(other)) return(comp == big)
  inside <- array(FALSE, dim(bone))
  for (k in seq_len(dim(bone)[3])) {
    sl <- bone[, , k]
    if (any(sl)) inside[, , k] <- fill_holes_2d(sl) & !sl
  }
  keep <- c(big, other[vapply(other, function(i) {
    mean(inside[comp == i]) >= 0.5
  }, logical(1))])
  array(comp %in% keep, dim(core))
}

# Grow a full-resolution mask through `tissue` by up to `block[axis]`
# voxels along each axis with block > 1 (6-neighbour steps). Only voxels in
# the band one coarse block around the coarse mask can be reached, so the
# work is done on those voxels alone instead of on whole-array shifts.
refine_to_tissue <- function(full, tissue, coarse, block) {
  if (!any(block > 1L)) return(full)
  d <- dim(full)
  band <- block_expand(dilate_mask(coarse, as.integer(block > 1L)), block, d)
  idx <- which(band & tissue & !full)
  if (!length(idx)) return(full)
  ijk <- arrayInd(idx, d)
  stride <- c(1, d[1], d[1] * d[2])
  for (i in seq_len(max(block))) {
    hit <- logical(length(idx))
    for (a in which(block > 1L & i <= block)) {
      up <- ijk[, a] < d[a]
      dn <- ijk[, a] > 1L
      hit[up] <- hit[up] | full[idx[up] + stride[a]]
      hit[dn] <- hit[dn] | full[idx[dn] - stride[a]]
    }
    new <- hit & !full[idx]
    if (!any(new)) break
    full[idx[new]] <- TRUE
  }
  full
}

# 2D version for one slice: background parts not touching the slice edge.
fill_holes_2d <- function(x) {
  bg <- label_components(!x, connectivity = 6L)
  dim(bg) <- dim(x)
  border <- unique(c(bg[c(1, nrow(x)), ], bg[, c(1, ncol(x))]))
  x | (bg > 0 & !bg %in% border)
}

# Fill enclosed holes: background parts that do not touch the array border.
fill_holes <- function(x) {
  bg <- label_components(!x, connectivity = 6L)
  border <- unique(c(bg[c(1, dim(x)[1]), , ], bg[, c(1, dim(x)[2]), ],
                     bg[, , c(1, dim(x)[3])]))
  x | (bg > 0 & !bg %in% border)
}

# Block averaging to a coarser grid (partial blocks at the edge included).
block_reduce <- function(x, block) {
  if (all(block == 1L)) return(x)
  d <- dim(x)
  nd <- ceiling(d / block)
  idx <- lapply(1:3, function(a) (seq_len(d[a]) - 1L) %/% block[a] + 1L)
  g <- idx[[1]] + (rep(idx[[2]], each = d[1]) - 1L) * nd[1]
  g <- rep(g, times = d[3]) +
    (rep(idx[[3]], each = d[1] * d[2]) - 1L) * nd[1] * nd[2]
  s <- tabulate(g, nbins = prod(nd))
  # Every coarse voxel gets at least one fine voxel, so rowsum() returns
  # all prod(nd) groups in order.
  sums <- rowsum(as.numeric(x), g, reorder = TRUE)[, 1]
  array(sums / pmax(s, 1L), nd)
}

# Nearest-neighbour expansion of a coarse array back to dimensions d.
block_expand <- function(x, block, d) {
  idx <- lapply(1:3, function(a) (seq_len(d[a]) - 1L) %/% block[a] + 1L)
  x[idx[[1]], idx[[2]], idx[[3]], drop = FALSE]
}
