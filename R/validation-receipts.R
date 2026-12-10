# Internal support for opt-in dataset validation. Case identifiers are sequential
# labels, never patient/source names. Archive checksums and sorted case order
# allow reconciliation locally without publishing those names.
run_validation_cases <- function(cases, fun, source_file, dataset, script_file,
                                 prefix, expected_cases = length(cases),
                                 output_dir = NULL) {
  check_string(prefix)
  if (!file.exists(source_file)) stop("The source archive does not exist.")
  run_id <- paste0(prefix, "-", format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC"),
                   "-", Sys.getpid())
  output_dir <- output_dir %||% file.path("validation", "local", run_id)
  if (dir.exists(output_dir) && length(list.files(output_dir, all.files = TRUE,
                                                 no.. = TRUE))) {
    stop("Validation output directory must be new or empty; retain previous receipts.")
  }
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  cases <- sort(cases)
  package_code <- list.files(system.file("R", package = "tbimagR"), full.names = TRUE)
  code <- unique(c(script_file, package_code))
  code <- code[file.exists(code) & !dir.exists(code)]
  receipt <- list(schema = 1L, run_id = run_id, dataset = dataset,
                   source_archive = basename(source_file),
                   source_md5 = unname(tools::md5sum(source_file)),
                   source_bytes = unname(file.info(source_file)$size),
                   package_version = as.character(utils::packageVersion("tbimagR")),
                   code_md5 = stats::setNames(unname(tools::md5sum(code)), basename(code)),
                   R = R.version.string, platform = R.version$platform,
                   started_at = format(Sys.time(), tz = "UTC", usetz = TRUE),
                   complete = FALSE)
  empty <- data.frame(id = character(), status = character(), result_rows = integer(),
                      seconds = numeric(), error_class = character())
  checkpoint <- function(records, complete = FALSE) {
    counts <- list(expected = expected_cases, available = length(cases),
                    attempted = nrow(records), succeeded = sum(records$status == "succeeded"),
                    failed = sum(records$status == "failed"), skipped = sum(records$status == "skipped"))
    receipt$counts <- counts
    receipt$complete <- complete
    receipt$all_cases_succeeded <- complete && counts$failed == 0L && counts$skipped == 0L
    receipt$inventory_matches_expected <- counts$available == counts$expected
    receipt$status <- if (!complete) "running" else
      if (counts$failed > 0L || !receipt$inventory_matches_expected) "incomplete" else "complete"
    if (complete) receipt$completed_at <- format(Sys.time(), tz = "UTC", usetz = TRUE)
    write_validation_file(records, file.path(output_dir, "cases.csv"), "csv")
    write_validation_file(as.data.frame(counts), file.path(output_dir, "denominators.csv"), "csv")
    write_validation_file(receipt, file.path(output_dir, "run-receipt.rds"), "rds")
    receipt
  }
  checkpoint(empty)
  values <- vector("list", length(cases))
  records <- vector("list", length(cases))
  for (i in seq_along(cases)) {
    id <- sprintf("case%04d", i)
    message(sprintf("%s: %d/%d", prefix, i, length(cases)))
    start <- proc.time()[["elapsed"]]
    error_class <- NA_character_
    value <- tryCatch({
      value <- fun(cases[[i]])
      if (!is.null(value) && !is.data.frame(value)) stop("A case must return a data frame or NULL.")
      value
    }, error = function(e) {
      error_class <<- class(e)[[1L]]
      message(id, " failed: ", conditionMessage(e))
      NULL
    })
    status <- if (!is.na(error_class)) "failed" else
      if (is.null(value) || !nrow(value)) "skipped" else "succeeded"
    if (status == "succeeded") {
      value$id <- id
      values[[i]] <- value
    }
    records[[i]] <- data.frame(id = id, status = status,
                               result_rows = if (is.null(value)) 0L else nrow(value),
                               seconds = proc.time()[["elapsed"]] - start,
                               error_class = error_class)
    checkpoint(do.call(rbind, records[seq_len(i)]))
  }
  records <- if (length(records)) do.call(rbind, records) else empty
  receipt <- checkpoint(records, complete = TRUE)
  list(data = if (any(lengths(values))) do.call(rbind, values) else data.frame(),
        cases = records, receipt = receipt, output_dir = output_dir)
}

write_validation_file <- function(value, path, format) {
  tmp <- tempfile(".validation-", tmpdir = dirname(path))
  on.exit(unlink(tmp), add = TRUE)
  if (format == "csv") utils::write.csv(value, tmp, row.names = FALSE) else
    saveRDS(value, tmp, version = 2)
  if (!suppressWarnings(file.rename(tmp, path)) && !file.copy(tmp, path, overwrite = TRUE)) {
    stop("Could not save validation checkpoint.")
  }
  invisible(path)
}

finish_validation_run <- function(run) {
  counts <- run$receipt$counts
  if (counts$failed > 0L || counts$available != counts$expected) {
    cli::cli_abort(c(
      "Validation is incomplete: {counts$failed} failed case(s); {counts$available}/{counts$expected} expected cases available.",
      "i" = "Partial results and complete denominators are saved in {.path {run$output_dir}}."
    ), class = "tbimagR_error_validation")
  }
  invisible(run)
}

validation_spearman <- function(x, y) {
  keep <- is.finite(x) & is.finite(y)
  if (sum(keep) < 2L || length(unique(x[keep])) < 2L || length(unique(y[keep])) < 2L) {
    return(NA_real_)
  }
  stats::cor(x[keep], y[keep], method = "spearman")
}

check_validation_members <- function(members) {
  path <- gsub("\\\\", "/", members)
  if (anyNA(path) || any(grepl("^/|^[A-Za-z]:|(^|/)\\.\\.(/|$)", path))) {
    stop("Archive members must be relative paths inside the extraction directory.")
  }
  invisible(members)
}
