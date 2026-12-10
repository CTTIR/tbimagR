#' Export a Lesion Mask as a BIDS Derivative
#'
#' Writes a lesion label map in the layout of the Brain Imaging Data
#' Structure (BIDS) for derivatives, so that segmentations from different
#' tools and readers can be shared and found again:
#'
#' - `sub-<id>/ses-<ses>/anat/sub-<id>_ses-<ses>_space-<space>_desc-<desc>_dseg.nii.gz`
#' - the same name with `.tsv`: the label lookup table (`index`, `name`)
#' - the same name with `.json`: a sidecar with `Sources`, `GeneratedBy`
#'   and any definitions used (e.g. the contusion-progression definition)
#' - `dataset_description.json` in `out_dir` (written once)
#'
#' Patient and session IDs are reduced to letters and digits, as BIDS
#' labels require (`"TBI-001"` becomes `"TBI001"`, `"ses-01"` becomes
#' `"01"`).
#'
#' @param mask A label map: a `tbi_image`, a NIfTI path, or an array (then
#'   `pixdim` is needed).
#' @param pat_id,session Character. Patient and session identifiers.
#' @param out_dir Character. Root folder of the derivative dataset.
#' @param labels Tibble with `label` and `name`. Default
#'   `tbi_labels("tbimagR")`.
#' @param desc Character. The `desc` entity. Default `"lesion"`.
#' @param space Character. The `space` entity. Default `"orig"` (the space
#'   of the source image).
#' @param source Character or `NULL`. The source image, recorded in
#'   `Sources`.
#' @param generated_by List with `Name`, `Version` and optionally
#'   `Description`, e.g. `list(Name = "BLAST-CT", Version = "2.1.0")`.
#' @param definitions Named list of further information for the sidecar.
#' @param pixdim Numeric vector of length 3 (mm). Only for a plain array.
#' @return Character vector of the files written, invisibly.
#' @references Gorgolewski KJ, Auer T, Calhoun VD, et al. (2016). The brain
#'   imaging data structure, a format for organizing and describing outputs
#'   of neuroimaging experiments. *Scientific Data* 3:160044.
#'   \doi{10.1038/sdata.2016.44}
#' @export
#' @examplesIf requireNamespace("jsonlite", quietly = TRUE)
#' out <- file.path(tempdir(), "derivatives-example")
#' files <- export_bids_derivatives(
#'   tbi_example("ct_marshall6", "mask"), pat_id = "TBI-001",
#'   session = "ses-01", out_dir = out,
#'   generated_by = list(Name = "manual", Version = "1")
#' )
#' basename(files)
#' unlink(out, recursive = TRUE)
export_bids_derivatives <- function(mask, pat_id, session, out_dir,
                                    labels = tbi_labels("tbimagR"),
                                    desc = "lesion", space = "orig",
                                    source = NULL,
                                    generated_by = list(Name = "tbimagR"),
                                    definitions = list(), pixdim = NULL) {
  rlang::check_installed("jsonlite", "to write the JSON sidecars")
  check_string(pat_id)
  check_string(session)
  check_string(out_dir)
  check_labels(labels)
  img <- resolve_image(mask, pixdim)
  sub <- bids_label(pat_id)
  ses <- bids_label(sub("^ses-", "", session))
  anat <- file.path(out_dir, paste0("sub-", sub), paste0("ses-", ses), "anat")
  dir.create(anat, recursive = TRUE, showWarnings = FALSE)
  stem <- sprintf("sub-%s_ses-%s_space-%s_desc-%s_dseg", sub, ses,
                  bids_label(space), bids_label(desc))
  f_nii <- file.path(anat, paste0(stem, ".nii.gz"))
  f_tsv <- file.path(anat, paste0(stem, ".tsv"))
  f_json <- file.path(anat, paste0(stem, ".json"))

  write_image(img, f_nii)
  utils::write.table(
    data.frame(index = labels$label, name = labels$name),
    f_tsv, sep = "\t", quote = FALSE, row.names = FALSE
  )
  sidecar <- c(
    list(
      Sources = if (is.null(source)) list() else list(source),
      GeneratedBy = list(generated_by)
    ),
    definitions
  )
  jsonlite::write_json(sidecar, f_json, auto_unbox = TRUE, pretty = TRUE)

  desc_file <- file.path(out_dir, "dataset_description.json")
  written <- c(f_nii, f_tsv, f_json)
  if (!file.exists(desc_file)) {
    jsonlite::write_json(
      list(Name = "tbimagR lesion derivatives", BIDSVersion = "1.10.0",
           DatasetType = "derivative",
           GeneratedBy = list(list(
             Name = "tbimagR",
             Version = as.character(utils::packageVersion("tbimagR"))
           ))),
      desc_file, auto_unbox = TRUE, pretty = TRUE
    )
    written <- c(written, desc_file)
  }
  invisible(written)
}

bids_label <- function(x) {
  out <- gsub("[^A-Za-z0-9]", "", x)
  if (!nzchar(out)) {
    cli::cli_abort("{.val {x}} has no letters or digits for a BIDS label.",
                   class = "tbimagR_error_input")
  }
  out
}
