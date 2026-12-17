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
#' `"01"`). Sanitisation collisions are rejected. An entity fingerprint
#' in each sidecar records the exact input identifiers without copying them
#' into the public JSON. It is an integrity check, not an anonymisation method.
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
#' @param overwrite Logical. Replace an existing derivative only when its
#'   sidecar's entity fingerprint matches these inputs. Default `FALSE`.
#'   Older exports without fingerprints cannot be extended or replaced in
#'   the same subject directory automatically; use a separate output dataset.
#' @return Character vector of the files written, invisibly.
#' @details All artifacts are validated and staged before publication. Files
#'   are replaced individually by rename; a caught publication error rolls
#'   back the earlier files. A process or machine crash is not a dataset-wide
#'   transaction. A lock directory prevents concurrent exports to the same
#'   dataset; after an interrupted run, inspect outputs before removing it.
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
                                    definitions = list(), pixdim = NULL,
                                    overwrite = FALSE) {
  rlang::check_installed("jsonlite", "to write the JSON sidecars")
  for (x in list(pat_id, session, out_dir, desc, space)) check_string(x)
  if (!is.logical(overwrite) || length(overwrite) != 1L || is.na(overwrite)) {
    cli::cli_abort("{.arg overwrite} must be TRUE or FALSE.",
                   class = "tbimagR_error_input")
  }
  check_labels(labels)
  if (!is.numeric(labels$label) || anyNA(labels$label) ||
      any(!is.finite(labels$label) | labels$label < 0 |
          labels$label != trunc(labels$label)) || anyDuplicated(labels$label)) {
    cli::cli_abort("Label indices must be unique nonnegative finite integers.",
                   class = "tbimagR_error_input")
  }
  if (!is.character(labels$name) || anyNA(labels$name) ||
      any(!nzchar(labels$name) | grepl("[\t\r\n]", labels$name))) {
    cli::cli_abort("Label names must be nonempty strings without tabs or newlines.",
                   class = "tbimagR_error_input")
  }
  if (!is.null(source)) check_string(source)
  if (!is.list(generated_by) || is.null(generated_by$Name)) {
    cli::cli_abort("{.arg generated_by} must be a named list with Name.",
                   class = "tbimagR_error_input")
  }
  check_string(generated_by$Name)
  if (!nzchar(generated_by$Name)) {
    cli::cli_abort("GeneratedBy Name must be nonempty.", class = "tbimagR_error_input")
  }
  reserved <- c("Sources", "GeneratedBy", "EntityFingerprint", "EntityFingerprints")
  if (!is.list(definitions) || (length(definitions) &&
      (is.null(names(definitions)) || anyNA(names(definitions)) ||
       any(!nzchar(names(definitions))) || anyDuplicated(names(definitions)) ||
       any(names(definitions) %in% reserved)))) {
    cli::cli_abort("{.arg definitions} must have unique nonempty names and cannot replace reserved sidecar fields.",
                   class = "tbimagR_error_input")
  }
  img <- resolve_image(mask, pixdim)
  values <- unique(as.vector(img$data))
  if (anyNA(values) || any(!is.finite(values)) || any(values < 0 | values != trunc(values)) ||
      any(!values %in% c(0, labels$label))) {
    cli::cli_abort("Mask values must be finite nonnegative integer labels covered by the label table.",
                   class = "tbimagR_error_input")
  }
  subject <- bids_label(pat_id)
  ses_input <- sub("^ses-", "", session)
  ses <- bids_label(ses_input)
  fingerprint <- bids_entity_fingerprint(c(pat_id, ses_input, space, desc))
  entity_fingerprints <- list(subject = bids_entity_fingerprint(pat_id),
                              session = bids_entity_fingerprint(ses_input))
  anat <- file.path(out_dir, paste0("sub-", subject), paste0("ses-", ses), "anat")
  stem <- sprintf("sub-%s_ses-%s_space-%s_desc-%s_dseg", subject, ses,
                  bids_label(space), bids_label(desc))
  targets <- file.path(anat, paste0(stem, c(".nii.gz", ".tsv", ".json")))
  sidecar <- c(list(Sources = if (is.null(source)) list() else list(source),
                   GeneratedBy = list(generated_by), EntityFingerprint = fingerprint,
                   EntityFingerprints = entity_fingerprints),
               definitions)
  # Serialise before any output is written: malformed metadata cannot leave
  # a NIfTI file with an absent or stale sidecar.
  encoded <- jsonlite::toJSON(sidecar, auto_unbox = TRUE, pretty = TRUE)
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  lock <- file.path(out_dir, ".tbimagr-export.lock")
  if (!dir.create(lock, showWarnings = FALSE)) {
    cli::cli_abort("The derivative dataset is locked by another or interrupted export.",
                   class = "tbimagR_error_input")
  }
  on.exit(unlink(lock, recursive = TRUE), add = TRUE)
  if (any(file.exists(targets))) {
    if (!overwrite) {
      cli::cli_abort("A derivative already exists; choose a different ID/description or overwrite = TRUE.",
                     class = "tbimagR_error_input")
    }
    old <- tryCatch(jsonlite::read_json(targets[3]), error = function(e) NULL)
    if (is.null(old) || !identical(old$EntityFingerprint, fingerprint)) {
      cli::cli_abort("Identifier collision or unverified older export: the existing sidecar does not match these inputs.",
                     class = "tbimagR_error_input")
    }
  }
  # Distinct descriptions/spaces must not merge two patients or sessions
  # whose punctuation happens to collapse to the same BIDS entity.
  subject_dir <- file.path(out_dir, paste0("sub-", subject))
  previous <- list.files(subject_dir, pattern = "_dseg\\.json$",
                          recursive = TRUE, full.names = TRUE)
  for (file in previous) {
    old <- tryCatch(jsonlite::read_json(file), error = function(e) NULL)
    same_session <- identical(
      normalizePath(dirname(file), winslash = "/", mustWork = TRUE),
      normalizePath(anat, winslash = "/", mustWork = FALSE)
    )
    if (is.null(old) ||
        !identical(old$EntityFingerprints$subject, entity_fingerprints$subject) ||
        (same_session &&
         !identical(old$EntityFingerprints$session, entity_fingerprints$session))) {
      cli::cli_abort("Identifier collision or unverified older export in this subject/session directory.",
                     class = "tbimagR_error_input")
    }
  }
  desc_file <- file.path(out_dir, "dataset_description.json")
  if (file.exists(desc_file)) {
    metadata <- tryCatch(jsonlite::read_json(desc_file), error = function(e) NULL)
    if (is.null(metadata) || !identical(metadata$DatasetType, "derivative") ||
        !is.character(metadata$Name) || length(metadata$Name) != 1L ||
        !is.character(metadata$BIDSVersion) || length(metadata$BIDSVersion) != 1L) {
      cli::cli_abort("Existing dataset_description.json is not a valid derivative description.",
                     class = "tbimagR_error_input")
    }
  }
  stage <- tempfile(".tbimagr-stage-", tmpdir = out_dir)
  dir.create(stage)
  on.exit(unlink(stage, recursive = TRUE), add = TRUE)
  staged <- file.path(stage, basename(targets))
  write_image(img, staged[1])
  utils::write.table(data.frame(index = labels$label, name = labels$name),
                     staged[2], sep = "\t", quote = FALSE, row.names = FALSE)
  writeLines(encoded, staged[3], useBytes = TRUE)
  desc_file <- file.path(out_dir, "dataset_description.json")
  if (!file.exists(desc_file)) {
    desc_stage <- file.path(stage, "dataset_description.json")
    jsonlite::write_json(list(Name = "tbimagR lesion derivatives", BIDSVersion = "1.10.0",
      DatasetType = "derivative", GeneratedBy = list(list(Name = "tbimagR",
      Version = as.character(utils::packageVersion("tbimagR"))))),
      desc_stage, auto_unbox = TRUE, pretty = TRUE)
    targets <- c(targets, desc_file)
    staged <- c(staged, desc_stage)
  }
  bids_publish(staged, targets, stage)
  invisible(targets)
}

bids_entity_fingerprint <- function(entities) {
  file <- tempfile()
  on.exit(unlink(file), add = TRUE)
  writeBin(serialize(entities, NULL, version = 2), file)
  paste0("md5:", unname(tools::md5sum(file)))
}

bids_publish <- function(staged, targets, stage) {
  backups <- file.path(stage, paste0("backup-", seq_along(targets)))
  existed <- file.exists(targets)
  if (any(existed) && !all(file.copy(targets[existed], backups[existed]))) {
    cli::cli_abort("Could not preserve the previous derivative before replacement.",
                   class = "tbimagR_error_input")
  }
  published <- integer()
  tryCatch({
    for (i in seq_along(targets)) {
      dir.create(dirname(targets[i]), recursive = TRUE, showWarnings = FALSE)
      if (!file.rename(staged[i], targets[i])) stop("Could not publish derivative file.")
      published <- c(published, i)
    }
  }, error = function(e) {
    restored <- logical(length(published))
    for (j in seq_along(published)) {
      i <- published[j]
      restored[j] <- if (existed[i]) file.rename(backups[i], targets[i]) else {
        unlink(targets[i]) == 0L
      }
    }
    if (!all(restored)) {
      # Keep rollback copies available instead of deleting the only prior version.
      recovery <- paste0(stage, "-recovery")
      file.rename(stage, recovery)
      cli::cli_abort("Export failed and rollback was incomplete. Recovery files: {.path {recovery}}.",
                     class = "tbimagR_error_input", parent = e)
    }
    cli::cli_abort("Export failed; earlier published files were rolled back.",
                   class = "tbimagR_error_input", parent = e)
  })
}

bids_label <- function(x) {
  out <- gsub("[^A-Za-z0-9]", "", x)
  if (!nzchar(out)) {
    cli::cli_abort("{.val {x}} has no letters or digits for a BIDS label.",
                   class = "tbimagR_error_input")
  }
  out
}
