# Build the synthetic head CT phantoms in inst/extdata/phantom/.
#
# Background: the symmetric MIPLAB elderly NCCT brain atlas (Rajashekar et
# al. 2020, Scientific Data 7:56, doi:10.1038/s41597-020-0379-9), released
# under CC0 on figshare (doi:10.6084/m9.figshare.11510115). The atlas is a
# skull-stripped brain in HU at 1 mm. This script adds CSF space, skull,
# scalp and air, inserts synthetic lesions with known geometry, deforms the
# brain for a known midline shift, resamples to 2 x 2 x 4 mm (a typical
# clinical head CT grid) and writes, per variant:
#   ct_<variant>.nii.gz       the CT in HU (int16)
#   ct_<variant>_mask.nii.gz  the lesion label map (tbi_labels("tbimagR"))
# plus truth.csv (volumes, midline shift, expected scores), landmarks.csv
# and reader.csv (the reading a radiologist would record).
#
# No patient data is used. Run from the package root:
#   Rscript data-raw/make_ct_phantom.R

set.seed(20261210)
devtools::load_all(quiet = TRUE)

atlas_url <- "https://ndownloader.figshare.com/files/20593890"
atlas_file <- file.path(tools::R_user_dir("tbimagR", "cache"),
                        "miplab-ncct_sym_brain.nii.gz")
if (!file.exists(atlas_file)) {
  dir.create(dirname(atlas_file), recursive = TRUE, showWarnings = FALSE)
  utils::download.file(atlas_url, atlas_file, mode = "wb")
}
atlas <- read_image(atlas_file)
hu <- atlas$data
d <- dim(hu)
aff <- atlas$affine

# World coordinates (mm) of every voxel, as arrays.
ii <- array(rep(seq_len(d[1]), times = d[2] * d[3]), d)
jj <- array(rep(rep(seq_len(d[2]), each = d[1]), times = d[3]), d)
kk <- array(rep(seq_len(d[3]), each = d[1] * d[2]), d)
wx <- aff[1, 4] + (ii - 1) * aff[1, 1]
wy <- aff[2, 4] + (jj - 1) * aff[2, 2]
wz <- aff[3, 4] + (kk - 1) * aff[3, 3]

# Shift an array by one voxel along an axis (edges padded with FALSE).
shift_arr <- function(x, axis, by) {
  out <- array(FALSE, dim(x))
  n <- dim(x)[axis]
  src <- if (by > 0) 1:(n - by) else (1 - by):n
  dst <- src + by
  idx_src <- rep(list(TRUE), 3)
  idx_dst <- rep(list(TRUE), 3)
  idx_src[[axis]] <- src
  idx_dst[[axis]] <- dst
  out <- do.call(`[<-`, c(list(out), idx_dst, list(value = do.call(`[`, c(list(x), idx_src)))))
  out
}
dilate <- function(x, times) {
  for (t in seq_len(times)) {
    y <- x
    for (ax in 1:3) for (by in c(-1, 1)) y <- y | shift_arr(x, ax, by)
    x <- y
  }
  x
}

brain <- hu > 0
# Close small holes in the brain mask (sulci at the surface stay CSF).
inner <- dilate(brain, 2)          # inner table of the skull
bone <- dilate(inner, 6) & !inner  # 6 mm of skull
head <- dilate(inner, 9)           # 3 mm of scalp outside the bone

base_ct <- array(-1000, d)
base_ct[head] <- 35
base_ct[bone] <- 900
base_ct[inner & !brain] <- 6       # CSF between brain and skull
base_ct[brain] <- hu[brain]

# Ventricles: low-density voxels near the centre of the brain.
csf <- brain & hu < 15 & abs(wx) < 32 & wy > -60 & wy < 35 & wz > -10 & wz < 40
csf_lab <- label_components(csf, 6)
sizes <- tabulate(csf_lab[csf_lab > 0])
ventricles <- csf_lab %in% order(sizes, decreasing = TRUE)[1:2]
dim(ventricles) <- d

# Septum pellucidum: midline at the level of the foramen of Monro, taken as
# the centre of the ventricles in y and z.
sept_y <- mean(wy[ventricles & abs(wx) < 6])
sept_z <- mean(wz[ventricles & abs(wx) < 6])
inner_mid <- inner & abs(wx) < 1 & abs(wz - sept_z) < 1
mid_ant <- max(wy[inner_mid])
mid_post <- min(wy[inner_mid])
message(sprintf("Septum at y = %.1f, z = %.1f; midline %.1f to %.1f",
                sept_y, sept_z, mid_ant, mid_post))

# Backward-mapping deformation that shifts the supratentorial brain by up to
# `shift` mm along x, largest at the septum.
deform <- function(arr, shift, fill) {
  if (shift == 0) return(arr)
  g <- exp(-(wx^2 / (2 * 55^2) + (wy - sept_y)^2 / (2 * 60^2) +
               (wz - sept_z)^2 / (2 * 35^2)))
  g[wz < sept_z - 45] <- g[wz < sept_z - 45] *
    exp(-((sept_z - 45 - wz[wz < sept_z - 45]) / 10)^2)
  src_i <- round(ii - shift * g)
  src_i[src_i < 1] <- 1
  src_i[src_i > d[1]] <- d[1]
  out <- array(arr[cbind(as.vector(src_i), as.vector(jj), as.vector(kk))], d)
  out
}
ellipsoid <- function(centre, radii) {
  ((wx - centre[1]) / radii[1])^2 + ((wy - centre[2]) / radii[2])^2 +
    ((wz - centre[3]) / radii[3])^2 <= 1
}

make_variant <- function(name, shift, lesions) {
  b <- deform(brain, shift, FALSE) & inner
  v <- deform(ventricles, shift, FALSE)
  ct <- base_ct
  ct[inner] <- 6
  ct[b] <- deform(hu, shift, 0)[b]
  mask <- array(0L, d)
  for (les in lesions) {
    region <- les$region(b, v)
    ct[region] <- les$hu
    mask[region] <- les$label
  }
  ct <- ct + array(stats::rnorm(prod(d), sd = 3), d) * (ct > -500)
  list(name = name, ct = ct, mask = mask,
       septum_x = shift * 1)  # the deformation is maximal at the septum
}

variants <- list(
  make_variant("marshall2", 0, list(
    # right frontal contusion with an oedema rim
    list(label = 6L, hu = 18, region = function(b, v)
      ellipsoid(c(28, 48, 20), c(17, 13, 13)) & b),
    list(label = 3L, hu = 68, region = function(b, v)
      ellipsoid(c(28, 48, 20), c(12, 9, 9)) & b)
  )),
  make_variant("marshall4", 7, list(
    # left convexity acute SDH filling the gap left by the shifted brain
    list(label = 2L, hu = 72, region = function(b, v)
      inner & !b & wx < -20 & wz > sept_z - 5 & wz < sept_z + 40 &
        wy > -50 & wy < 30)
  )),
  make_variant("marshall6", -6, list(
    # right temporoparietal EDH (lens) and blood in the right occipital horn
    list(label = 1L, hu = 78, region = function(b, v)
      ellipsoid(c(80, -15, sept_z), c(34, 44, 40)) & inner & wx > 38),
    list(label = 4L, hu = 58, region = function(b, v)
      v & wx > 0 & wy < sept_y - 15)
  )),
  # Follow-up of marshall2 two days later: the contusion and its oedema
  # have grown (radii x 1.2), and the head lies differently in the scanner
  # (a known rigid movement, applied after downsampling below).
  c(make_variant("marshall2_followup", 0, list(
    list(label = 6L, hu = 18, region = function(b, v)
      ellipsoid(c(28, 48, 20), 1.2 * c(17, 13, 13)) & b),
    list(label = 3L, hu = 68, region = function(b, v)
      ellipsoid(c(28, 48, 20), 1.2 * c(12, 9, 9)) & b)
  )), list(movement = list(angles_deg = c(4, -3, 8),
                           translation_mm = c(6, -9, 5))))
)

# Downsample to 2 x 2 x 4 mm by block averaging (masks: majority vote).
block <- c(2L, 2L, 4L)
nd <- d %/% block
reduce <- function(arr, fun) {
  a <- arr[seq_len(nd[1] * block[1]), seq_len(nd[2] * block[2]),
           seq_len(nd[3] * block[3])]
  dim(a) <- c(block[1], nd[1], block[2], nd[2], block[3], nd[3])
  apply(a, c(2, 4, 6), fun)
}
mode_label <- function(x) {
  t <- tabulate(x + 1L, nbins = 7L)
  if (t[1] >= length(x) / 2) 0L else which.max(t[-1])
}
new_aff <- aff
new_aff[1:3, 1:3] <- aff[1:3, 1:3] %*% diag(block)
new_aff[1:3, 4] <- aff[1:3, 4] + aff[1:3, 1:3] %*% ((block - 1) / 2)

out_dir <- file.path("inst", "extdata", "phantom")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

truth <- list()
landmarks <- list()
movements <- list()
for (v in variants) {
  message("Writing ", v$name)
  ct_small <- round(reduce(v$ct, mean))
  ct_small[ct_small < -1024] <- -1024
  mask_small <- reduce(v$mask, mode_label)
  storage.mode(mask_small) <- "integer"
  img <- as_tbi_image(ct_small, pixdim = c(2, 2, 4), affine = new_aff)
  msk <- as_tbi_image(mask_small, pixdim = c(2, 2, 4), affine = new_aff)
  f_ct <- file.path(out_dir, paste0("ct_", v$name, ".nii.gz"))
  f_mask <- file.path(out_dir, paste0("ct_", v$name, "_mask.nii.gz"))
  nii <- RNifti::asNifti(ct_small)
  RNifti::pixdim(nii) <- c(2, 2, 4)
  RNifti::sform(nii) <- structure(new_aff, code = 2L)
  RNifti::qform(nii) <- structure(new_aff, code = 2L)
  RNifti::writeNifti(nii, f_ct, datatype = "int16")
  m <- RNifti::asNifti(mask_small)
  RNifti::pixdim(m) <- c(2, 2, 4)
  RNifti::sform(m) <- structure(new_aff, code = 2L)
  RNifti::qform(m) <- structure(new_aff, code = 2L)
  RNifti::writeNifti(m, f_mask, datatype = "uint8")
  if (!is.null(v$movement)) {
    # Move the head: resample image and mask with a known rigid transform
    # about the image centre. Shift HU by +1024 so that the area outside the
    # field of view becomes air (-1024) rather than 0.
    mv <- v$movement
    aff_r <- RNiftyReg::buildAffine(
      translation = mv$translation_mm, angles = mv$angles_deg * pi / 180,
      source = nii, target = nii, anchor = "centre"
    )
    shifted <- RNifti::asNifti(as.array(nii) + 1024, reference = nii)
    moved <- RNiftyReg::applyTransform(aff_r, shifted, interpolation = 1L)
    ct_small <- round(as.array(moved)) - 1024
    ct_small[ct_small < -1024] <- -1024
    storage.mode(ct_small) <- "integer"
    mask_small <- array(as.integer(round(as.array(
      RNiftyReg::applyTransform(aff_r, m, interpolation = 0L)))), dim(mask_small))
    nii <- RNifti::asNifti(ct_small, reference = nii)
    m <- RNifti::asNifti(mask_small, reference = m)
    RNifti::writeNifti(nii, f_ct, datatype = "int16")
    RNifti::writeNifti(m, f_mask, datatype = "uint8")
    msk <- as_tbi_image(mask_small, pixdim = c(2, 2, 4), affine = new_aff)
    movements[[v$name]] <- tibble::tibble(
      variant = v$name, reference = "marshall2",
      rot_x_deg = mv$angles_deg[1], rot_y_deg = mv$angles_deg[2],
      rot_z_deg = mv$angles_deg[3], trans_x_mm = mv$translation_mm[1],
      trans_y_mm = mv$translation_mm[2], trans_z_mm = mv$translation_mm[3]
    )
  }

  vols <- lesion_volumes(msk)
  vols$variant <- v$name
  truth[[v$name]] <- vols
  if (!is.null(v$movement)) next
  landmarks[[v$name]] <- tibble::tibble(
    pat_id = v$name, session = "ses-01",
    landmark = c("midline_anterior", "midline_posterior", "septum_pellucidum"),
    x = c(0, 0, v$septum_x), y = c(mid_ant, mid_post, sept_y),
    z = sept_z, space = "world"
  )
}

truth <- dplyr::bind_rows(truth)
landmarks <- dplyr::bind_rows(landmarks)
readr::write_csv(truth, file.path(out_dir, "truth_volumes.csv"))
readr::write_csv(landmarks, file.path(out_dir, "truth_landmarks.csv"))
readr::write_csv(dplyr::bind_rows(movements),
                 file.path(out_dir, "truth_movement.csv"))

# What a radiologist would record for each phantom (template columns of
# inst/templates/reader_scores.csv). mass_ml is the volume of the largest
# high- or mixed-density lesion.
vol <- function(variant, lesion) {
  round(truth$volume_ml[truth$variant == variant & truth$name == lesion], 1)
}
reader <- tibble::tribble(
  ~pat_id, ~cisterns, ~midline_shift_mm, ~edh, ~sdh, ~ich, ~ivh, ~tsah,
  ~evacuated, ~any_pathology, ~convexity_sah_mm, ~basal_sah_mm, ~dai,
  ~bilateral_sdh,
  "marshall2", "present", 0, FALSE, FALSE, TRUE, FALSE, FALSE,
  FALSE, TRUE, 0, 0, FALSE, FALSE,
  "marshall4", "compressed", 7, FALSE, TRUE, FALSE, FALSE, FALSE,
  FALSE, TRUE, 0, 0, FALSE, FALSE,
  "marshall6", "compressed", 6, TRUE, FALSE, FALSE, TRUE, FALSE,
  FALSE, TRUE, 0, 0, FALSE, FALSE
)
reader$mass_ml <- c(vol("marshall2", "IPH"), vol("marshall4", "SDH"),
                    vol("marshall6", "EDH"))
reader <- tibble::add_column(reader, session = "ses-01", reader_id = "R1",
                             read_type = "central", .after = "pat_id")
reader$notes <- c("Right frontal contusion with oedema",
                  "Left acute SDH, shift to the right",
                  "Right EDH, blood in the right occipital horn, shift to the left")
readr::write_csv(reader, file.path(out_dir, "truth_reader.csv"))

# Expected scores, worked out by hand from the published definitions (see
# the documentation of each score_*() function).
scores <- tibble::tibble(
  pat_id = c("marshall2", "marshall4", "marshall6"),
  session = "ses-01",
  marshall = c("II", "IV", "VI"),
  rotterdam = c(2L, 4L, 4L),
  helsinki = c(2L, 3L, 3L),
  stockholm_tsah = c(0L, 0L, 2L),
  stockholm = c(1, 1.7, 1.6)
)
readr::write_csv(scores, file.path(out_dir, "truth_scores.csv"))
print(truth[truth$volume_ml > 0, ])
print(landmarks)
message("Total size: ",
        round(sum(file.size(list.files(out_dir, full.names = TRUE))) / 1e6, 2),
        " MB")
