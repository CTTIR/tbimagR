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
# ids are written to validation/results/.
#
#   TBIMAGR_BHSD_ZIP=/path/to/label_192.zip Rscript validation/v3-bhsd-classes.R
library(tbimagR)

zip <- Sys.getenv("TBIMAGR_BHSD_ZIP")
if (!nzchar(zip) || !file.exists(zip)) {
  stop("Set TBIMAGR_BHSD_ZIP to label_192.zip (BHSD, Hugging Face Wendy-Fly/BHSD).")
}
members <- utils::unzip(zip, list = TRUE)$Name
gts <- members[grepl("ground truths/.+\\.nii\\.gz$", members)]
stopifnot(length(gts) == 192L)
classes <- tibble::tibble(label = 1:5, name = c("EDH", "IPH", "IVH", "SAH", "SDH"))

one <- function(g) {
  tmp <- tempfile("bhsd-")
  im <- sub("ground truths", "images", g, fixed = TRUE)
  utils::unzip(zip, files = c(g, im), exdir = tmp)
  ct <- read_image(file.path(tmp, im))
  m <- read_image(file.path(tmp, g))
  t0 <- proc.time()[["elapsed"]]
  brain <- ct_brain_mask(ct)$data == 1
  secs <- proc.time()[["elapsed"]] - t0
  cleaned <- clean_lesion_mask(m, min_ml = 0.01, labels = classes)
  unlink(tmp, recursive = TRUE)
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

res <- do.call(rbind, lapply(seq_along(gts), function(i) {
  message(sprintf("%03d/%d", i, length(gts)))
  out <- tryCatch(one(gts[i]), error = function(e) {
    message("  failed: ", conditionMessage(e)); NULL
  })
  if (!is.null(out)) out$id <- sprintf("scan%03d", i)   # no source identifiers
  out
}))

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
    spearman_weighted = round(stats::cor(d$abc2_w, d$largest_ml, method = "spearman"), 3),
    small_parts_pct_volume = round(100 * sum(d$small_removed_ml) / sum(d$ml), 2)
  )
}))
scans <- unique(res[, c("id", "brain_ml", "seconds")])
dir.create("validation/results", showWarnings = FALSE)
utils::write.csv(summary_tab, "validation/results/v3-bhsd-classes-summary.csv",
                 row.names = FALSE)
utils::write.csv(res[, c("id", setdiff(names(res), "id"))],
                 "validation/results/v3-bhsd-classes-per-lesion.csv",
                 row.names = FALSE)
print(summary_tab)
cat(sprintf("\nScans: %d; brain volume %s mL; seconds per scan %s\n",
            nrow(scans), q(scans$brain_ml), q(scans$seconds)))
