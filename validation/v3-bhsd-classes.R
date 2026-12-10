# V3: haemorrhage classes on BHSD (Wu et al. 2023, MLMI 2023, LNCS 14348,
# doi:10.1007/978-3-031-45673-2_15): 192 head CTs with 5-class masks
# (epidural, intraparenchymal, intraventricular, subarachnoid, subdural).
#
# 1. Does ct_brain_mask() keep each haemorrhage class, in particular the
#    extra-axial epidural and subdural haematomas next to the skull?
# 2. ABC/2 (with and without Kothari weights) against the voxel volume of
#    the largest component, per class (extends V1 to EDH and SDH).
# 3. clean_lesion_mask(): how much volume do components < 0.01 mL hold?
#
# BHSD is used for non-commercial academic validation only, unmodified;
# it is not part of the package. Each scan is extracted to a temporary
# folder and deleted right after use; only summary numbers with anonymised
# ids are written to a new validation/local/<run-id>/ directory.
#
#   TBIMAGR_BHSD_ZIP=/path/to/label_192.zip Rscript validation/v3-bhsd-classes.R
# Set TBIMAGR_VALIDATION_OUTPUT to select a new/empty output directory.
# Existing published validation/results files are never replaced by default.
library(tbimagR)

zip <- Sys.getenv("TBIMAGR_BHSD_ZIP")
if (!nzchar(zip) || !file.exists(zip)) {
  stop("Set TBIMAGR_BHSD_ZIP to label_192.zip (BHSD, Hugging Face Wendy-Fly/BHSD).")
}
members <- utils::unzip(zip, list = TRUE)$Name
gts <- members[grepl("ground truths/.+\\.nii\\.gz$", members)]
if (length(gts) != 192L) warning("Archive inventory differs from the expected 192 scans.")
classes <- tibble::tibble(label = 1:5, name = c("EDH", "IPH", "IVH", "SAH", "SDH"))

one <- function(g) {
  tmp <- tempfile("bhsd-")
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  im <- sub("ground truths", "images", g, fixed = TRUE)
  tbimagR:::check_validation_members(c(g, im))
  utils::unzip(zip, files = c(g, im), exdir = tmp)
  ct <- read_image(file.path(tmp, im))
  m <- read_image(file.path(tmp, g))
  tbimagR:::assert_same_grid(ct, m, "haemorrhage mask")
  t0 <- proc.time()[["elapsed"]]
  brain <- ct_brain_mask(ct)$data == 1
  secs <- proc.time()[["elapsed"]] - t0
  cleaned <- clean_lesion_mask(m, min_ml = 0.01, labels = classes)
  vox <- abs(det(m$affine[1:3, 1:3])) / 1000
  rows <- lapply(classes$label, function(l) {
    sel <- m$data == l
    n <- sum(sel)
    if (n == 0) return(NULL)
    comp <- label_components(sel)
    sizes <- tabulate(comp[comp > 0])
    big <- array(as.integer(comp == which.max(sizes)), dim(sel))
    big_img <- as_tbi_image(big, affine = m$affine)
    w <- abc2_from_mask(big_img, label = 1L, weights = TRUE)
    u <- abc2_from_mask(big_img, label = 1L, weights = FALSE)
    data.frame(
      class = classes$name[l], ml = n * vox, components = length(sizes),
      covered = sum(sel & brain) / n,
      largest_ml = max(sizes) * vox, abc2_w = w$abc2_ml, abc2_u = u$abc2_ml,
      small_removed_ml = with(attr(cleaned, "removed"),
                              sum(volume_removed_ml[label == l])),
      slice_mm = m$pixdim[3]
    )
  })
  out <- do.call(rbind, rows)
  if (!is.null(out)) {
    out$brain_ml <- sum(brain) * abs(det(ct$affine[1:3, 1:3])) / 1000
    out$seconds <- secs
  }
  out
}

run <- tbimagR:::run_validation_cases(
  gts, one, zip, "BHSD / MLMI 2023 / label_192", "validation/v3-bhsd-classes.R",
  "v3-bhsd", expected_cases = 192L,
  output_dir = if (nzchar(Sys.getenv("TBIMAGR_VALIDATION_OUTPUT"))) Sys.getenv("TBIMAGR_VALIDATION_OUTPUT") else NULL)
res <- run$data
if (!nrow(res)) stop("No evaluable lesions; inspect the saved case manifest.")

q <- function(x) {
  sprintf("%.3f [%.3f, %.3f]", stats::median(x, na.rm = TRUE),
          stats::quantile(x, 0.25, na.rm = TRUE),
          stats::quantile(x, 0.75, na.rm = TRUE))
}
summary_tab <- do.call(rbind, lapply(split(res, res$class), function(d) {
  data.frame(
    class = d$class[1], n = nrow(d),
    volume_ml = q(d$ml),
    covered_by_brain_mask = q(d$covered),
    fully_covered_pct = round(100 * mean(d$covered >= 0.99), 1),
    min_covered = round(min(d$covered), 3),
    ratio_abc2_weighted = q(d$abc2_w / d$largest_ml),
    ratio_abc2_unweighted = q(d$abc2_u / d$largest_ml),
    spearman_weighted = round(tbimagR:::validation_spearman(d$abc2_w, d$largest_ml), 3),
    small_parts_pct_volume = round(100 * sum(d$small_removed_ml) / sum(d$ml), 2)
  )
}))
scans <- unique(res[, c("id", "brain_ml", "seconds")])
out <- run$output_dir
utils::write.csv(summary_tab, file.path(out, "v3-bhsd-classes-summary.csv"),
                 row.names = FALSE)
utils::write.csv(res[, c("id", setdiff(names(res), "id"))],
                 file.path(out, "v3-bhsd-classes-per-lesion.csv"),
                 row.names = FALSE)
print(summary_tab)
cat(sprintf("\nScans: %d; brain volume %s mL; seconds per scan %s\n",
            nrow(scans), q(scans$brain_ml), q(scans$seconds)))

print(run$receipt$counts)

tbimagR:::finish_validation_run(run)
