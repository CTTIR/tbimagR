#' Imaging Datasets for TBI Research and Teaching
#'
#' A catalogue of CT and MRI datasets that are useful for developing,
#' validating and teaching TBI image analysis: haemorrhage segmentation sets,
#' TBI cohorts, open TBI MRI on OpenNeuro, normative controls and other
#' lesion benchmarks. It records for each dataset the modality, size,
#' labels, clinical variables, how to get access and the licence.
#'
#' Two columns help to decide what a dataset can be used for:
#' `use_academic` (research and teaching at an academic institution is
#' allowed, possibly after registration or an agreement) and
#' `redistributable` (the licence allows sharing copies, e.g. in course
#' material; `TRUE` only for CC0 and CC BY). Always read the licence on the
#' dataset's page: the catalogue summarises it as of December 2026.
#'
#' @param modality Character or `NULL`. Keep datasets whose `modality`
#'   contains this text (case-insensitive), e.g. `"CT"` or `"DTI"`.
#' @param open_only Logical. Keep only datasets that can be downloaded
#'   without registration. Default `FALSE`.
#' @return Tibble with columns `id`, `name`, `modality`, `n`, `labels`,
#'   `clinical`, `access`, `licence`, `use_academic`, `redistributable`,
#'   `url`, `doi`, `download_url`, `download_size_mb` and `notes`.
#' @seealso [download_dataset()]
#' @export
#' @examples
#' tbi_datasets()
#' tbi_datasets(modality = "NCCT")[, c("id", "n", "licence")]
#' tbi_datasets(open_only = TRUE)$id
tbi_datasets <- function(modality = NULL, open_only = FALSE) {
  file <- system.file("extdata", "datasets.csv", package = "tbimagR",
                      mustWork = TRUE)
  out <- readr::read_csv(file, show_col_types = FALSE,
                         col_types = readr::cols(.default = "c"))
  out$use_academic <- as.logical(out$use_academic)
  out$redistributable <- as.logical(out$redistributable)
  out$download_size_mb <- as.numeric(out$download_size_mb)
  if (!is.null(modality)) {
    out <- out[grepl(modality, out$modality, ignore.case = TRUE), ]
  }
  if (isTRUE(open_only)) {
    out <- out[grepl("^open", out$access), ]
  }
  out
}

#' Download an Open Dataset
#'
#' Downloads a dataset of [tbi_datasets()] that can be fetched without
#' registration, into a cache folder. For datasets that need registration,
#' an agreement or an application, it prints how to get access and returns
#' `NA`: `tbimagR` never downloads data on the user's behalf that requires
#' accepting terms.
#'
#' OpenNeuro datasets are folders of many files; `download_dataset()` prints
#' the command to fetch them with the OpenNeuro or AWS command-line tools
#' instead of downloading them itself.
#'
#' Downloads can be large (see `download_size_mb`); for patient data,
#' store them where your institution's data protection rules allow.
#'
#' @param id Character. Dataset `id` from [tbi_datasets()].
#' @param dest Character. Folder to download into. Default
#'   [tbi_cache_dir()].
#' @param overwrite Logical. Download again if the file exists. Default
#'   `FALSE`.
#' @return The path of the downloaded file, or `NA` (invisibly) when the
#'   dataset cannot be downloaded directly.
#' @export
#' @examples
#' # Datasets with an application process only print how to get access:
#' download_dataset("center-tbi")
#'
#' \dontrun{
#' # About 1 MB: the CC0 CT atlas
#' download_dataset("miplab-ncct-atlas")
#' }
download_dataset <- function(id, dest = tbi_cache_dir(), overwrite = FALSE) {
  check_string(id)
  cat <- tbi_datasets()
  row <- cat[cat$id == id, ]
  if (nrow(row) != 1L) {
    cli::cli_abort(
      c("Unknown dataset {.val {id}}.", "i" = "See {.fn tbi_datasets}."),
      class = "tbimagR_error_input"
    )
  }
  url <- row$download_url
  if (is.na(url) || !nzchar(url)) {
    cli::cli_inform(c(
      "i" = "{row$name} cannot be downloaded directly.",
      " " = "Access: {row$access}.",
      " " = "Licence: {row$licence}.",
      " " = "See {.url {row$url}}."
    ))
    return(invisible(NA_character_))
  }
  if (startsWith(url, "openneuro:")) {
    ds <- sub("^openneuro:", "", url)
    target <- file.path(dest, ds)
    cli::cli_inform(c(
      "i" = "{row$name} is a folder of many files (about {row$download_size_mb} MB).",
      " " = "Download it with one of:",
      " " = "{.code openneuro-py download --dataset {ds} --target-dir {target}}",
      " " = "{.code aws s3 sync --no-sign-request s3://openneuro.org/{ds} {target}}"
    ))
    return(invisible(NA_character_))
  }
  dir.create(dest, recursive = TRUE, showWarnings = FALSE)
  file <- file.path(dest, download_file_name(id, url))
  if (file.exists(file) && !overwrite) {
    cli::cli_alert_info("Already downloaded: {.path {file}}")
    return(file)
  }
  cli::cli_inform(c("i" = "Downloading {row$name} ({row$licence}) to {.path {file}}"))
  ok <- fetch_file(url, file)
  if (!ok) {
    cli::cli_warn("Download of {.val {id}} failed.",
                  class = "tbimagR_warning_download")
    return(invisible(NA_character_))
  }
  file
}

#' Cache Folder of tbimagR
#'
#' The folder where [download_dataset()] puts downloads by default:
#' `tools::R_user_dir("tbimagR", "cache")`.
#'
#' @return Character. Path of the folder (it may not exist yet).
#' @export
#' @examples
#' tbi_cache_dir()
tbi_cache_dir <- function() {
  tools::R_user_dir("tbimagR", "cache")
}

download_file_name <- function(id, url) {
  ext <- if (grepl("\\.zip", url)) ".zip" else if (grepl("figshare", url)) {
    ".nii.gz"
  } else {
    ""
  }
  if (identical(id, "miplab-ncct-atlas")) {
    return("miplab-ncct_sym_brain.nii.gz")
  }
  paste0(id, ext)
}

# Download one file; returns TRUE on success. A separate function so the
# tests can replace it.
fetch_file <- function(url, file) {
  old <- options(timeout = max(3600, getOption("timeout")))
  on.exit(options(old), add = TRUE)
  res <- tryCatch(
    utils::download.file(url, file, mode = "wb", quiet = TRUE),
    error = function(e) 1L
  )
  identical(as.integer(res), 0L) && file.exists(file)
}
