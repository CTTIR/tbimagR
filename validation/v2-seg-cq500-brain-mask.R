# V2: CT brain mask (ct_brain_mask()) against the brain masks of Seg-CQ500
# (Spahr et al. 2023, Front Neuroimaging, doi:10.3389/fnimg.2023.1157565;
# Zenodo 8063221), and how much of the expert haemorrhage mask lies inside
# the brain mask.
#
# The CQ500 CT images (Chilamkurthy et al. 2018) are licensed CC BY-NC-SA
# 4.0 and are used here for non-commercial academic validation only. They
# are not part of the package. Each scan is extracted to a temporary folder
# and deleted right after use; only summary numbers with anonymised ids are
# written to a new validation/local/<run-id>/ directory.
#
#   TBIMAGR_SEGCQ500_ZIP=/path/to/Seg-CQ500.zip \
#     Rscript validation/v2-seg-cq500-brain-mask.R
# Set TBIMAGR_VALIDATION_OUTPUT to select a new/empty output directory.
# Existing published validation/results files are never replaced by default.
library(tbimagR)

zip <- Sys.getenv("TBIMAGR_SEGCQ500_ZIP")
if (!nzchar(zip) || !file.exists(zip)) {
  stop("Set TBIMAGR_SEGCQ500_ZIP to Seg-CQ500.zip (Zenodo record 8063221).")
}
members <- utils::unzip(zip, list = TRUE)$Name
cases <- sub("/CT\\.nii$", "",
             members[grepl("^Seg-CQ500/data/volumes/[^/]+/CT\\.nii$", members)])
if (length(cases) != 51L) warning("Archive inventory differs from the expected 51 scans.")

one <- function(case) {
  tmp <- tempfile("segcq500-")
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  files <- paste0(case, c("/CT.nii", "/brain.nii.gz", "/ICH_mask.nii.gz"))
  tbimagR:::check_validation_members(files)
  utils::unzip(zip, files = files, exdir = tmp)
  p <- file.path(tmp, files)
  t0 <- proc.time()[["elapsed"]]
  ct <- read_image(p[1])
  ours <- ct_brain_mask(ct)$data == 1
  secs <- proc.time()[["elapsed"]] - t0
  ref_img <- read_image(p[2])
  ich_img <- read_image(p[3])
  tbimagR:::assert_same_grid(ct, ref_img, "reference brain mask")
  tbimagR:::assert_same_grid(ct, ich_img, "haemorrhage mask")
  ref <- ref_img$data > 0
  ich <- ich_img$data > 0
  vox <- abs(det(ct$affine[1:3, 1:3])) / 1000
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
run <- tbimagR:::run_validation_cases(
  cases, one, zip, "Seg-CQ500 / Zenodo 8063221", "validation/v2-seg-cq500-brain-mask.R",
  "v2-segcq500", expected_cases = 51L,
  output_dir = if (nzchar(Sys.getenv("TBIMAGR_VALIDATION_OUTPUT"))) Sys.getenv("TBIMAGR_VALIDATION_OUTPUT") else NULL)
res <- run$data
if (!nrow(res)) stop("No evaluable scans; inspect the saved case manifest.")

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
  n = vapply(res[c("dice", "ours_ml", "ref_ml", "ref_inside", "ours_outside_ref_ml",
                    "ich_covered", "ich_covered_by_ref", "seconds")],
             function(x) sum(is.finite(x)), integer(1)),
  n_scans = nrow(res)
)
out <- run$output_dir
utils::write.csv(summary_tab,
                 file.path(out, "v2-seg-cq500-brain-mask-summary.csv"),
                 row.names = FALSE)
utils::write.csv(res[, c("id", setdiff(names(res), "id"))],
                 file.path(out, "v2-seg-cq500-brain-mask-per-scan.csv"),
                 row.names = FALSE)
print(summary_tab)

print(run$receipt$counts)

tbimagR:::finish_validation_run(run)
