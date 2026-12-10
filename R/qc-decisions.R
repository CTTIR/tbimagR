#' Apply Explicit Segmentation QC Decisions to a Registry
#'
#' Matches one decision per patient/session for a selected segmentation and
#' optional rater. Missing decisions are pending and excluded. Multiple
#' decisions are ambiguous: resolve them or select a rater rather than taking
#' the first row. File or directory existence is never interpreted as acceptance.
#'
#' @param registry Data frame with `pat_id` and `session`.
#' @param qc_log QC table with `pat_id`, `session`, `seg_type` and `quality`.
#' @param seg_type One segmentation type to select.
#' @param accepted Quality values to retain, default `c("good", "acceptable")`.
#' @param rater Optional single rater to select.
#' @return List with `included`, `excluded`, `decisions` and `summary`.
#'   Decisions retain every registry row and add `qc_quality`, `qc_included`
#'   and `qc_reason`; summary gives attempted, included and excluded counts.
#' @export
#' @examples
#' reg <- data.frame(pat_id = c("A", "B"), session = "s1")
#' qc <- data.frame(pat_id = "A", session = "s1", seg_type = "lesion",
#'                  quality = "good")
#' apply_qc(reg, qc, "lesion")$summary
apply_qc <- function(registry, qc_log, seg_type,
                      accepted = c("good", "acceptable"), rater = NULL) {
  check_string(seg_type)
  required <- c("pat_id", "session")
  if (!all(required %in% names(registry)) ||
      !all(c(required, "seg_type", "quality") %in% names(qc_log))) {
    cli::cli_abort("Registry and QC log need their identifier and decision columns.",
                   class = "tbimagR_error_input")
  }
  if (any(c("qc_quality", "qc_included", "qc_reason") %in% names(registry))) {
    cli::cli_abort("The registry already contains QC result columns; supply the original registry.",
                   class = "tbimagR_error_input")
  }
  quality <- c("good", "acceptable", "poor", "failed")
  if (!is.character(accepted) || anyNA(accepted) || !length(accepted) ||
      !all(accepted %in% quality)) {
    cli::cli_abort("{.arg accepted} must name supported QC quality values.",
                   class = "tbimagR_error_input")
  }
  qc <- qc_log[!is.na(qc_log$seg_type) & qc_log$seg_type == seg_type, , drop = FALSE]
  if (!is.null(rater)) {
    check_string(rater)
    if (!"rater" %in% names(qc)) {
      cli::cli_abort("The QC log has no rater column.", class = "tbimagR_error_input")
    }
    qc <- qc[!is.na(qc$rater) & qc$rater == rater, , drop = FALSE]
  }
  for (data in list(registry, qc)) {
    if (any(vapply(data[required], function(x) anyNA(x) || any(!nzchar(trimws(as.character(x)))), logical(1)))) {
      cli::cli_abort("QC identifiers must not be missing or empty.", class = "tbimagR_error_input")
    }
    if (anyDuplicated(data[required])) {
      cli::cli_abort("QC decisions and registry rows must be unique by patient/session; select a rater or resolve duplicates.",
                     class = "tbimagR_error_input")
    }
  }
  if (any(!is.na(qc$quality) & !qc$quality %in% quality)) {
    cli::cli_abort("Unsupported QC quality value.", class = "tbimagR_error_input")
  }
  qc <- qc[, c(required, "quality"), drop = FALSE]
  names(qc)[3] <- "qc_quality"
  decisions <- dplyr::left_join(tibble::as_tibble(registry), qc, by = required)
  decisions$qc_included <- !is.na(decisions$qc_quality) & decisions$qc_quality %in% accepted
  decisions$qc_reason <- ifelse(is.na(decisions$qc_quality), "pending", ifelse(decisions$qc_included, "accepted", "quality_excluded"))
  list(included = decisions[decisions$qc_included, ],
       excluded = decisions[!decisions$qc_included, ], decisions = decisions,
       summary = tibble::tibble(attempted = nrow(decisions), included = sum(decisions$qc_included),
                                excluded = sum(!decisions$qc_included),
                                pending = sum(is.na(decisions$qc_quality))))
}
