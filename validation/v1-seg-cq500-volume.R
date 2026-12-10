# V1: haemorrhage volume by voxel count against the ABC/2 rule on the expert
# masks of Seg-CQ500 (Spahr et al. 2023, Front Neuroimaging,
# doi:10.3389/fnimg.2023.1157565; masks CC BY 4.0, Zenodo 8063221).
#
# The data are not part of the package. Set TBIMAGR_SEGCQ500_ZIP to the
# release zip downloaded from https://doi.org/10.5281/zenodo.8063221. Only summary numbers are written to a new validation/local/<run-id>/ directory.
#
#   Rscript validation/v1-seg-cq500-volume.R
# Set TBIMAGR_VALIDATION_OUTPUT to select a new/empty output directory.
# Existing published validation/results files are never replaced by default.
library(tbimagR)

zip <- Sys.getenv("TBIMAGR_SEGCQ500_ZIP")
if (!nzchar(zip) || !file.exists(zip)) {
  stop("Set TBIMAGR_SEGCQ500_ZIP to Seg-CQ500.zip (Zenodo record 8063221).")
}
# Extract only the expert masks (not the CQ500 CT images) to a temporary
# folder removed even if a case fails.
members <- utils::unzip(zip, list = TRUE)$Name
members <- members[grepl("^Seg-CQ500/data/volumes/.*/ICH_mask\\.nii\\.gz$", members)]
if (length(members) != 51L) warning("Archive inventory differs from the expected 51 masks.")

one <- function(f) {
  tmp <- tempfile("segcq500-")
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  tbimagR:::check_validation_members(f)
  utils::unzip(zip, files = f, exdir = tmp)
  m <- read_image(file.path(tmp, f))
  m$data <- array(as.integer(m$data > 0), dim(m$data))
  if (sum(m$data) == 0) {
    return(data.frame(n_voxels = 0, voxel_ml = 0, abc2_w = 0, abc2_u = 0,
                      largest_ml = 0, largest_abc2_w = 0, largest_abc2_u = 0,
                      slice_mm = m$pixdim[3], n_components = 0))
  }
  v <- lesion_volumes(m, labels = tibble::tibble(label = 1L, name = "ICH"))
  w <- abc2_from_mask(m, label = 1)
  u <- abc2_from_mask(m, label = 1, weights = FALSE)
  # ABC/2 is defined for one haematoma: repeat on the largest component.
  comp <- label_components(m$data)
  big <- which.max(tabulate(comp[comp > 0]))
  lc <- m
  lc$data <- array(as.integer(comp == big), dim(m$data))
  lv <- lesion_volumes(lc, labels = tibble::tibble(label = 1L, name = "ICH"))
  lw <- abc2_from_mask(lc, label = 1)
  lu <- abc2_from_mask(lc, label = 1, weights = FALSE)
  data.frame(n_voxels = v$n_voxels, voxel_ml = v$volume_ml,
             abc2_w = w$abc2_ml, abc2_u = u$abc2_ml,
             largest_ml = lv$volume_ml, largest_abc2_w = lw$abc2_ml,
             largest_abc2_u = lu$abc2_ml,
             slice_mm = m$pixdim[3], n_components = v$n_components)
}
run <- tbimagR:::run_validation_cases(
  members, one, zip, "Seg-CQ500 / Zenodo 8063221", "validation/v1-seg-cq500-volume.R",
  "v1-segcq500", expected_cases = 51L,
  output_dir = if (nzchar(Sys.getenv("TBIMAGR_VALIDATION_OUTPUT"))) Sys.getenv("TBIMAGR_VALIDATION_OUTPUT") else NULL)
res <- run$data
if (!nrow(res)) stop("No evaluable masks; inspect the saved case manifest.")

pos <- res[res$voxel_ml > 0, ]
ba <- function(est, ref) {
  if (!length(est)) return(c(bias_ml = NA_real_, loa_low = NA_real_, loa_high = NA_real_, median_ratio = NA_real_))
  d <- est - ref
  c(bias_ml = mean(d), loa_low = mean(d) - 1.96 * sd(d),
    loa_high = mean(d) + 1.96 * sd(d),
    median_ratio = stats::median(est / ref))
}
summary_tab <- rbind(
  data.frame(target = "whole mask", method = "ABC/2 with Kothari slice weights",
             t(ba(pos$abc2_w, pos$voxel_ml))),
  data.frame(target = "whole mask", method = "ABC/2 without slice weights",
             t(ba(pos$abc2_u, pos$voxel_ml))),
  data.frame(target = "largest component", method = "ABC/2 with Kothari slice weights",
             t(ba(pos$largest_abc2_w, pos$largest_ml))),
  data.frame(target = "largest component", method = "ABC/2 without slice weights",
             t(ba(pos$largest_abc2_u, pos$largest_ml)))
)
summary_tab$spearman <- c(
  tbimagR:::validation_spearman(pos$abc2_w, pos$voxel_ml),
  tbimagR:::validation_spearman(pos$abc2_u, pos$voxel_ml),
  tbimagR:::validation_spearman(pos$largest_abc2_w, pos$largest_ml),
  tbimagR:::validation_spearman(pos$largest_abc2_u, pos$largest_ml)
)
summary_tab$n_masks <- nrow(pos)
summary_tab$n_empty <- sum(res$voxel_ml == 0)
summary_tab$median_voxel_ml <- stats::median(pos$voxel_ml)
summary_tab$median_components <- stats::median(pos$n_components)
print(summary_tab, digits = 3)

out <- run$output_dir
dir.create(out, showWarnings = FALSE)
utils::write.csv(summary_tab, file.path(out, "v1-seg-cq500-volume-summary.csv"),
                 row.names = FALSE)
utils::write.csv(res[, c("id", "voxel_ml", "abc2_w", "abc2_u", "largest_ml",
                         "largest_abc2_w", "largest_abc2_u", "slice_mm",
                         "n_components")],
                 file.path(out, "v1-seg-cq500-volume-per-mask.csv"),
                 row.names = FALSE)

print(run$receipt$counts)

tbimagR:::finish_validation_run(run)
