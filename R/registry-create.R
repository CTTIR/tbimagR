#' Create an Imaging Registry from DICOM Metadata
#'
#' Takes DICOM metadata (from [extract_dicom_metadata()]) and turns it into
#' an imaging registry: one row per patient and session with the time since
#' trauma, the TBI phase and the scan number.
#'
#' **Time since trauma.** In TBI the admission CT is often taken within
#' hours, so the phase depends on the time of day. When a trauma value
#' carries a time (e.g. `"2024-01-15 14:30"`) and the metadata has a
#' `study_time` column, `hours_post_trauma` is computed and the phase comes
#' from [classify_phase()]. Otherwise `hours_post_trauma` is `NA` and the
#' phase comes from the dates alone with [phase_from_days()], which leaves
#' scans on the day of injury unclassified. Both times are read as clock
#' times without a time zone, so a change to or from summer time between
#' injury and scan shifts the result by one hour.
#'
#' The DICOM modality code `"MR"` is recoded to the registry code `"MRT"`
#' used by [validate_registry()] and the plotting palettes; `"CT"` and
#' `"CT+MRT"` are kept.
#'
#' Trauma and surgery dates are matched to the patients by name, comparing
#' `pat_id` as text, so numeric patient IDs (e.g. folders named `1`, `2`,
#' ...) get their own dates. A CSV is read with `pat_id` and `session` as
#' text.
#'
#' @param dicom_meta Data frame or character path to DICOM metadata CSV.
#' @param trauma_dates Named vector: names = pat_id, values = trauma date or
#'   date and time (`Date`, `POSIXct`, or text such as `"2024-01-15"` or
#'   `"2024-01-15 14:30"`).
#' @param op_dates Named vector: names = pat_id, values = date of surgery
#'   (e.g. craniotomy or decompressive craniectomy). Optional.
#' @param output_csv Character. Path to save registry. Optional.
#' @inheritParams classify_phase
#' @return Tibble with the metadata columns plus `trauma_date`,
#'   `days_post_trauma`, `hours_post_trauma`, `phase` and `scan_number`
#'   (1 for the first scan of a patient), and `op_date` and `days_post_op`
#'   when `op_dates` is given.
#' @export
#' @examples
#' # Metadata as returned by extract_dicom_metadata() (synthetic values).
#' meta <- data.frame(
#'   pat_id = c("TBI001", "TBI001", "TBI001", "TBI002"),
#'   session = c("ses-01", "ses-02", "ses-03", "ses-01"),
#'   study_date = c("2024-01-15", "2024-01-16", "2024-04-20", "2024-02-25"),
#'   study_time = c("16:05:00", "09:30:00", "10:00:00", "08:00:00"),
#'   modality = c("CT", "CT", "MR", "CT"),
#'   series_description = c("CT head", "CT head", "T1w MPRAGE", "CT head")
#' )
#' trauma <- c(TBI001 = "2024-01-15 14:30", TBI002 = "2024-02-24")
#' create_registry(meta, trauma)
create_registry <- function(dicom_meta,
                            trauma_dates,
                            op_dates = NULL,
                            output_csv = NULL,
                            breaks_hours = c(6, 168, 2160)) {
  rlang::check_required(dicom_meta)
  rlang::check_required(trauma_dates)

  if (is.character(dicom_meta) && length(dicom_meta) == 1) {
    dicom_meta <- read_id_csv(dicom_meta)
  }
  dicom_meta <- tibble::as_tibble(dicom_meta)

  required_cols <- c("pat_id", "session", "study_date", "modality")
  missing_cols <- setdiff(required_cols, names(dicom_meta))
  if (length(missing_cols) > 0) {
    cli::cli_abort("DICOM metadata missing columns: {.field {missing_cols}}",
                   class = "tbimagR_error_input")
  }

  trauma <- parse_date_time(trauma_dates)

  # Look dates up by name: indexing a named vector with a numeric patient ID
  # would pick dates by position and silently give patients wrong dates.
  ids <- as.character(dicom_meta$pat_id)
  no_date <- setdiff(unique(ids), names(trauma_dates))
  if (length(no_date) > 0) {
    cli::cli_warn(
      paste(
        "No trauma date for {.val {no_date}};",
        "their time since trauma and phase are NA."
      ),
      class = "tbimagR_warning_input"
    )
  }
  idx <- match(ids, names(trauma_dates))

  study_time <- if ("study_time" %in% names(dicom_meta)) {
    as.character(dicom_meta$study_time)
  } else {
    rep(NA_character_, nrow(dicom_meta))
  }
  study_date <- as.Date(dicom_meta$study_date)
  study_dt <- parse_date_time(
    ifelse(is.na(study_time) | study_time == "",
           NA_character_, paste(study_date, study_time))
  )

  trauma_date <- trauma$date[idx]
  hours <- as.numeric(difftime(study_dt$datetime, trauma$datetime[idx],
                               units = "hours"))
  days <- as.integer(difftime(study_date, trauma_date, units = "days"))

  phase <- phase_from_days(days, breaks_hours = breaks_hours)
  timed <- !is.na(hours)
  if (any(timed)) {
    phase[timed] <- classify_phase(hours[timed], breaks_hours = breaks_hours)
  }

  registry <- dicom_meta |>
    dplyr::mutate(
      modality = dplyr::if_else(
        .data$modality %in% "MR", "MRT", as.character(.data$modality)
      ),
      study_date = .env$study_date,
      trauma_date = .env$trauma_date,
      days_post_trauma = .env$days,
      hours_post_trauma = round(.env$hours, 2),
      phase = .env$phase
    )

  order_key <- order(ids, study_date, study_time, dicom_meta$session)
  scan_number <- integer(nrow(registry))
  scan_number[order_key] <- stats::ave(
    seq_along(order_key), ids[order_key], FUN = seq_along
  )
  registry$scan_number <- scan_number

  if (!is.null(op_dates)) {
    op_dates <- as.Date(op_dates)
    registry <- registry |>
      dplyr::mutate(
        op_date = op_dates[match(ids, names(op_dates))],
        days_post_op = as.integer(
          difftime(.data$study_date, .data$op_date, units = "days")
        )
      )
  }

  if (!is.null(output_csv)) {
    output_dir <- dirname(output_csv)
    if (!dir.exists(output_dir)) {
      dir.create(output_dir, recursive = TRUE)
    }
    readr::write_csv(registry, output_csv)
    cli::cli_alert_success("Registry saved: {.path {output_csv}}")
  }

  registry
}

# Parse dates or date-times given as Date, POSIXct or text. Returns a list
# with `date` (Date) and `datetime` (POSIXct in UTC, NA where no time was
# given). Clock times are read without a time zone.
parse_date_time <- function(x) {
  nm <- names(x)
  if (inherits(x, "POSIXt")) {
    txt <- format(x, "%Y-%m-%d %H:%M:%S")
  } else if (inherits(x, "Date")) {
    txt <- format(x, "%Y-%m-%d")
  } else {
    txt <- trimws(as.character(x))
  }
  has_time <- !is.na(txt) & grepl("[ T]\\d{1,2}:\\d{2}", txt)
  datetime <- rep(as.POSIXct(NA, tz = "UTC"), length(txt))
  if (any(has_time)) {
    clean <- sub("T", " ", txt[has_time])
    clean <- ifelse(grepl("\\d:\\d{2}:\\d{2}", clean), clean,
                    paste0(clean, ":00"))
    datetime[has_time] <- as.POSIXct(clean, tz = "UTC",
                                     format = "%Y-%m-%d %H:%M:%S")
  }
  date <- as.Date(substr(txt, 1, 10))
  names(date) <- nm
  names(datetime) <- nm
  list(date = date, datetime = datetime)
}

#' Validate an Imaging Registry
#'
#' Checks: required columns present, no duplicate `pat_id` x `session`,
#' dates are valid, `days_post_trauma` and `hours_post_trauma` >= 0, `artifact_grade` in 0--4,
#' `modality` in allowed values (`"CT"`, `"MRT"`, `"CT+MRT"`).
#'
#' @param registry Data frame or character path to CSV.
#' @param strict Logical. Stop on errors (`TRUE`) or warn (`FALSE`).
#'   Default `TRUE`.
#' @return Invisibly returns the validated registry tibble.
#' @export
#' @examples
#' reg_file <- system.file("extdata", "example_registry.csv",
#'                         package = "tbimagR")
#' reg <- validate_registry(reg_file)
#' reg
validate_registry <- function(registry, strict = TRUE) {
  if (is.character(registry) && length(registry) == 1) {
    registry <- read_id_csv(registry)
  }
  registry <- tibble::as_tibble(registry)

  issues <- character()

  required_cols <- c("pat_id", "session", "study_date", "modality")
  missing_cols <- setdiff(required_cols, names(registry))
  if (length(missing_cols) > 0) {
    issues <- c(issues, glue::glue(
      "Missing required columns: {paste(missing_cols, collapse = ', ')}"
    ))
  }

  if (all(c("pat_id", "session") %in% names(registry))) {
    dups <- registry |>
      dplyr::count(.data$pat_id, .data$session) |>
      dplyr::filter(.data$n > 1)
    if (nrow(dups) > 0) {
      dup_str <- paste(
        glue::glue("{dups$pat_id}/{dups$session}"),
        collapse = ", "
      )
      issues <- c(issues, glue::glue("Duplicate pat_id x session: {dup_str}"))
    }
  }

  for (field in intersect(c("pat_id", "session"), names(registry))) {
    x <- registry[[field]]
    if (any(is.na(x) | !nzchar(trimws(as.character(x))))) {
      issues <- c(issues, sprintf("%s must contain nonmissing, nonempty identifiers", field))
    }
  }
  for (field in intersect(c("study_date", "trauma_date", "op_date"), names(registry))) {
    x <- registry[[field]]
    txt <- as.character(x)
    parsed <- suppressWarnings(as.Date(txt, format = "%Y-%m-%d"))
    bad <- !is.na(x) & (is.na(parsed) | !grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", txt) |
                         (!is.na(parsed) & format(parsed, "%Y-%m-%d") != txt))
    if (any(bad)) issues <- c(issues, sprintf("%s must contain valid YYYY-MM-DD dates or NA", field))
  }
  for (field in intersect(c("days_post_trauma", "hours_post_trauma"), names(registry))) {
    x <- registry[[field]]
    if (!is.numeric(x) || any(!is.na(x) & !is.finite(x))) {
      issues <- c(issues, sprintf("%s must contain finite numeric values or NA", field))
    } else if (any(x < 0, na.rm = TRUE)) {
      issues <- c(issues, sprintf("%d records have negative %s", sum(x < 0, na.rm = TRUE), field))
    }
  }
  if ("artifact_grade" %in% names(registry)) {
    x <- registry$artifact_grade
    if (!is.numeric(x) || any(!is.na(x) & (!is.finite(x) | x < 0 | x > 4 | x != floor(x)))) {
      issues <- c(issues, "artifact_grade must contain whole numbers from 0 to 4 or NA")
    }
  }

  allowed_modalities <- c("CT", "MRT", "CT+MRT")
  if ("modality" %in% names(registry)) {
    bad_mod <- !is.na(registry$modality) &
      !registry$modality %in% allowed_modalities
    if (any(bad_mod)) {
      bad_vals <- unique(registry$modality[bad_mod])
      issues <- c(
        issues,
        glue::glue(
          "Invalid modality values: {paste(bad_vals, collapse = ', ')}. ",
          "Allowed: {paste(allowed_modalities, collapse = ', ')}"
        )
      )
    }
  }

  if (length(issues) > 0) {
    report_fn <- if (strict) cli::cli_abort else cli::cli_warn
    report_fn(c(
      "Registry validation failed:",
      stats::setNames(issues, rep("x", length(issues)))
    ))
  } else {
    cli::cli_alert_success("Registry validation passed.")
  }

  invisible(registry)
}

# Read a metadata or registry CSV with the patient and session ID columns
# as text, so that IDs such as "12" stay IDs instead of becoming numbers.
read_id_csv <- function(path) {
  header <- names(readr::read_csv(path, n_max = 0, show_col_types = FALSE))
  id_cols <- intersect(c("pat_id", "session"), header)
  id_types <- stats::setNames(
    rep(list(readr::col_character()), length(id_cols)), id_cols
  )
  col_types <- do.call(
    readr::cols, c(id_types, list(.default = readr::col_guess()))
  )
  readr::read_csv(path, col_types = col_types)
}
