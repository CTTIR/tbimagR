# V2: CT brain mask (ct_brain_mask()) against the brain masks of Seg-CQ500
# (Spahr et al. 2023, Front Neuroimaging, doi:10.3389/fnimg.2023.1157565;
# Zenodo 8063221), and how much of the expert haemorrhage mask lies inside
# the brain mask.
#
# The CQ500 CT images (Chilamkurthy et al. 2018) are licensed CC BY-NC-SA
# 4.0 and are used here for non-commercial academic validation only. They
# are not part of the package. Each scan is extracted to a temporary folder
# and deleted right after use; only summary numbers with anonymised ids are
# written to validation/results/.
#
#   TBIMAGR_SEGCQ500_ZIP=/path/to/Seg-CQ500.zip \
#     Rscript validation/v2-seg-cq500-brain-mask.R
library(tbimagR)

zip <- Sys.getenv("TBIMAGR_SEGCQ500_ZIP")
if (!nzchar(zip) || !file.exists(zip)) {
  stop("Set TBIMAGR_SEGCQ500_ZIP to Seg-CQ500.zip (Zenodo record 8063221).")
}
members <- utils::unzip(zip, list = TRUE)$Name
cases <- sub("/CT\\.nii$", "",
             members[grepl("^Seg-CQ500/data/volumes/[^/]+/CT\\.nii$", members)])
stopifnot(length(cases) == 51L)

one <- function(case) {
  tmp <- tempfile("segcq500-")
  files <- paste0(case, c("/CT.nii", "/brain.nii.gz", "/ICH_mask.nii.gz"))
  utils::unzip(zip, files = files, exdir = tmp)
  p <- file.path(tmp, files)
  t0 <- proc.time()[["elapsed"]]
  ct <- read_image(p[1])
  ours <- ct_brain_mask(ct)$data == 1
  secs <- proc.time()[["elapsed"]] - t0
  ref <- read_image(p[2])$data > 0
  ich <- read_image(p[3])$data > 0
  unlink(tmp, recursive = TRUE)
  stopifnot(identical(dim(ours), dim(ref)), identical(dim(ours), dim(ich)))
  vox <- prod(ct$pixdim) / 1000
  data.frame(
    dice = 2 * sum(ours & ref) / (sum(ours) + sum(ref)),
    ours_ml = sum(ours) * vox, ref_ml = sum(ref) * vox,
    ref_inside = sum(ours & ref) / sum(ref),
    ours_outside_ref_ml = sum(ours & !ref) * vox,
    ich_ml = sum(ich) * vox,
    ich_covered = if (any(ich)) sum(ours & ich) / sum(ich) else NA_real_,
    ich_covered_by_ref = if (any(ich)) sum(ref & ich) / sum(ich) else NA_real_,
    slice_mm = ct$pixdim[3], seconds = secs
  )
}
res <- do.call(rbind, lapply(seq_along(cases), function(i) {
  message(sprintf("%02d/%d", i, length(cases)))
  out <- one(cases[i])
  out$id <- sprintf("scan%02d", i)   # no source identifiers
  out
}))

q <- function(x) {
  sprintf("%.3f [%.3f, %.3f]", stats::median(x, na.rm = TRUE),
          stats::quantile(x, 0.25, na.rm = TRUE),
          stats::quantile(x, 0.75, na.rm = TRUE))
}
summary_tab <- data.frame(
  measure = c("Dice with the Seg-CQ500 brain mask",
              "Brain volume, ct_brain_mask() (mL)",
              "Brain volume, Seg-CQ500 mask (mL)",
              "Share of the Seg-CQ500 mask inside ct_brain_mask()",
              "Volume in ct_brain_mask() outside the Seg-CQ500 mask (mL)",
              "Share of haemorrhage voxels inside ct_brain_mask()",
              "Share of haemorrhage voxels inside the Seg-CQ500 mask",
              "Seconds per scan"),
  median_iqr = c(q(res$dice), q(res$ours_ml), q(res$ref_ml),
                 q(res$ref_inside), q(res$ours_outside_ref_ml),
                 q(res$ich_covered), q(res$ich_covered_by_ref),
                 q(res$seconds)),
  n = nrow(res)
)
dir.create("validation/results", showWarnings = FALSE)
utils::write.csv(summary_tab,
                 "validation/results/v2-seg-cq500-brain-mask-summary.csv",
                 row.names = FALSE)
utils::write.csv(res[, c("id", setdiff(names(res), "id"))],
                 "validation/results/v2-seg-cq500-brain-mask-per-scan.csv",
                 row.names = FALSE)
print(summary_tab)
