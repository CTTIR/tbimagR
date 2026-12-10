#' Anonymise DICOM Files
#'
#' Replaces identifying header fields and removes private tags in every file
#' below `dicom_dir`. By default this is done in R; `engine = "pydicom"`
#' uses the bundled Python script and 'pydicom' instead. Each
#' patient folder (`<dicom_dir>/<folder>/`) gets a new ID `<prefix>001`,
#' `<prefix>002`, ... in alphabetical folder order; the mapping from folder
#' name to new ID is saved to `mapping_csv`.
#'
#' @param dicom_dir Character. Root DICOM directory.
#' @param mapping_csv Character. Path for ID mapping output. **Store securely!**
#' @param prefix Character. Anonymised ID prefix. Default `"TBI"`.
#' @param engine Character. `"r"` (default, no external software) or
#'   `"pydicom"` (Python 3 with 'pydicom').
#' @param python Character. Python executable for `engine = "pydicom"`.
#'   Default uses `PYTHON_BIN` environment variable or `"python3"`.
#' @return Exit code (invisible; 0 on success).
#' @export
#'
#' @details
#' **WARNING:** This modifies DICOM files in-place. Create a backup first.
#' The mapping CSV must NOT be stored in the project directory.
#'
#' What is changed: `PatientID` is set to the new ID; `PatientName`,
#' `PatientBirthDate`, `PatientAddress`, `PatientTelephoneNumbers`,
#' `ReferringPhysicianName`, `InstitutionName`, `InstitutionAddress`,
#' `InstitutionalDepartmentName`, `PhysiciansOfRecord`,
#' `PerformingPhysicianName` and `OperatorsName` are emptied, and all
#' private tags are removed (the R engine removes those at the top level of
#' the header; 'pydicom' also inside sequences). Everything else is kept, including dates,
#' `PatientSex`, `PatientAge`, `AccessionNumber`, UIDs and burned-in
#' annotations in the pixel data. The folder names are not changed either,
#' so rename folders that carry names or hospital numbers yourself. This is
#' a minimal de-identification, not the DICOM PS3.15 Basic Application
#' Level Confidentiality Profile; check it against your data protection
#' requirements before sharing data.
#'
#' @examples
#' # Works on a copy of the bundled synthetic DICOM files, because the
#' # files are changed in place.
#' work <- file.path(tempdir(), "anon-example")
#' dir.create(work, showWarnings = FALSE)
#' file.copy(system.file("extdata", "dicom", package = "tbimagR"), work,
#'           recursive = TRUE)
#' mapping <- file.path(tempdir(), "secure", "id_mapping.csv")
#' anonymize_dicom(file.path(work, "dicom"), mapping)
#' utils::read.csv(mapping)
#' f <- file.path(work, "dicom", "TBI001", "ses-01", "IM0001.dcm")
#' dicom_value(read_dicom_header(f), "PatientID")
#' unlink(c(work, dirname(mapping)), recursive = TRUE)
anonymize_dicom <- function(dicom_dir,
                            mapping_csv,
                            prefix = "TBI",
                            engine = c("r", "pydicom"),
                            python = Sys.getenv("PYTHON_BIN", "python3")) {
  rlang::check_required(dicom_dir)
  rlang::check_required(mapping_csv)
  engine <- rlang::arg_match(engine)

  if (!dir.exists(dicom_dir)) {
    cli::cli_abort("DICOM directory not found: {.path {dicom_dir}}")
  }
  if (engine == "r") {
    return(invisible(dicom_anonymize_r(dicom_dir, mapping_csv, prefix)))
  }

  pydicom_check <- check_pydicom(python = python, verbose = FALSE)
  if (!pydicom_check$available) {
    cli::cli_abort(c(
      "pydicom is required for DICOM anonymisation.",
      "i" = "Install with: {.code pip install pydicom}"
    ))
  }

  script <- system.file("python", "anonymize_dicom.py", package = "tbimagR")
  if (!nzchar(script)) {
    cli::cli_abort(
      "Bundled Python script not found. Is tbimagR installed correctly?"
    )
  }

  mapping_dir <- dirname(mapping_csv)
  if (!dir.exists(mapping_dir)) {
    dir.create(mapping_dir, recursive = TRUE)
  }

  cli::cli_alert_warning(
    "This will modify DICOM files in-place. Ensure you have a backup!"
  )

  exit_code <- system2(
    command = python,
    args = c(
      shQuote(script),
      shQuote(dicom_dir),
      shQuote(mapping_csv),
      shQuote(prefix)
    ),
    stdout = "", stderr = ""
  )

  if (exit_code != 0L) {
    cli::cli_abort("DICOM anonymisation failed with exit code {exit_code}.")
  }

  cli::cli_alert_success(
    "DICOM anonymisation complete. Mapping: {.path {mapping_csv}}"
  )
  invisible(exit_code)
}

# Keywords emptied and replaced by anonymize_dicom().
dicom_anon_remove <- c(
  "PatientName", "PatientBirthDate", "PatientAddress",
  "PatientTelephoneNumbers", "ReferringPhysicianName", "InstitutionName",
  "InstitutionAddress", "InstitutionalDepartmentName", "PhysiciansOfRecord",
  "PerformingPhysicianName", "OperatorsName"
)

# R engine of anonymize_dicom(): same changes as the Python script.
dicom_anonymize_r <- function(dicom_dir, mapping_csv, prefix) {
  dir.create(dirname(mapping_csv), recursive = TRUE, showWarnings = FALSE)
  cli::cli_alert_warning(
    "This will modify DICOM files in-place. Ensure you have a backup!"
  )
  pats <- sort_c(list.dirs(dicom_dir, recursive = FALSE))
  anon <- sprintf("%s%03d", prefix, seq_along(pats))
  failed <- character()
  for (i in seq_along(pats)) {
    cli::cli_inform("Anonymising {basename(pats[i])} -> {anon[i]}")
    for (f in list.files(pats[i], recursive = TRUE, full.names = TRUE)) {
      ok <- tryCatch({
        dicom_anonymize_file(f, anon[i])
        TRUE
      }, error = function(e) FALSE)
      if (!ok) failed <- c(failed, f)
    }
  }
  if (length(failed)) {
    cli::cli_warn(c(
      "{length(failed)} file{?s} could not be read and {?was/were} NOT anonymised.",
      "i" = "Not DICOM, or big-endian/deflated: try {.code engine = \"pydicom\"}.",
      "x" = "{.path {utils::head(failed, 5)}}"
    ), class = "tbimagR_warning_dicom")
  }
  utils::write.csv(data.frame(original_id = basename(pats), anon_id = anon),
                   mapping_csv, row.names = FALSE)
  cli::cli_alert_success(
    "DICOM anonymisation complete. Mapping: {.path {mapping_csv}}"
  )
  0L
}

dicom_anonymize_file <- function(file, anon_id) {
  p <- dicom_parse(file)
  b <- p$bytes
  els <- p$elements
  remove_tags <- dicom_dict$tag[match(dicom_anon_remove, dicom_dict$keyword)]
  id_tag <- dicom_dict$tag[dicom_dict$keyword == "PatientID"]
  pieces <- list(b[seq_len(p$meta_end)])
  body <- els[els$start > p$meta_end, , drop = FALSE]
  for (i in seq_len(nrow(body))) {
    e <- body[i, ]
    group <- strtoi(substr(e$tag, 2, 5), 16L)
    if (group %% 2L == 1L) next  # private tag
    new_value <- if (e$tag %in% remove_tags) "" else
      if (e$tag == id_tag) anon_id
    pieces[[length(pieces) + 1L]] <- if (is.null(new_value)) {
      b[e$start:e$end]
    } else {
      dicom_encode_text(e$tag, e$vr, new_value, p$explicit)
    }
  }
  writeBin(unlist(pieces, use.names = FALSE), file)
  invisible(file)
}
