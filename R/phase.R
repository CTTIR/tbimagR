#' Classify the TBI Phase from the Time Since Trauma
#'
#' Assigns each scan to a phase of traumatic brain injury (TBI) from the
#' hours between injury and imaging:
#' - less than 6 hours: hyperacute
#' - 6 hours to 7 days: acute
#' - 7 to 90 days: subacute
#' - more than 90 days: chronic
#'
#' These are the defaults of `tbimagR`, chosen to separate the admission CT
#' (often within hours), the early follow-up CT, the subacute MRI and the
#' chronic follow-up MRI. They are not a consensus definition; change them
#' with `breaks_hours`. Each phase starts at its lower limit, so a scan at
#' exactly 6 hours is "acute".
#'
#' @param hours Numeric vector. Hours since trauma. Negative values (an
#'   imaging time before the trauma) give `NA` with a warning.
#' @param breaks_hours Numeric vector of length 3, increasing. The lower
#'   limits, in hours, of the acute, subacute and chronic phases. Default
#'   `c(6, 168, 2160)` (6 hours, 7 days, 90 days).
#' @return Ordered factor with 4 levels: hyperacute < acute < subacute <
#'   chronic.
#' @seealso [phase_from_days()] when only the dates are known.
#' @export
#' @examples
#' classify_phase(c(2, 30, 24 * 20, 24 * 200))
#'
#' # Another definition of the subacute phase
#' classify_phase(24 * 20, breaks_hours = c(6, 72, 2160))
classify_phase <- function(hours, breaks_hours = c(6, 168, 2160)) {
  check_metric_inputs(hours = hours)
  if (!is.numeric(breaks_hours) || length(breaks_hours) != 3L ||
        anyNA(breaks_hours) || is.unsorted(breaks_hours, strictly = TRUE)) {
    cli::cli_abort(
      "{.arg breaks_hours} must be 3 increasing numbers.",
      class = "tbimagR_error_input"
    )
  }

  negative <- !is.na(hours) & hours < 0
  if (any(negative)) {
    cli::cli_warn(
      "Negative hours since trauma are set to NA: {hours[negative]}",
      class = "tbimagR_warning_input"
    )
    hours[negative] <- NA
  }

  levels <- tbi_phases()
  idx <- findInterval(hours, c(0, breaks_hours))
  phase <- levels[idx]
  phase[is.na(hours)] <- NA_character_

  factor(phase, levels = levels, ordered = TRUE)
}

#' Classify the TBI Phase When Only the Dates Are Known
#'
#' With dates but no times, a scan on the day of injury (day 0) can be
#' hyperacute or acute. Such scans get `NA` with a message instead of a
#' guess. Days 1 and later are classified as `classify_phase(days * 24)`.
#'
#' @param days Numeric vector. Whole days between the trauma date and the
#'   study date.
#' @inheritParams classify_phase
#' @return Ordered factor, as for [classify_phase()].
#' @export
#' @examples
#' phase_from_days(c(0, 1, 30, 200))
phase_from_days <- function(days, breaks_hours = c(6, 168, 2160)) {
  check_metric_inputs(days = days)
  same_day <- !is.na(days) & days == 0
  hours <- days * 24
  hours[same_day] <- NA_real_
  if (any(same_day)) {
    cli::cli_inform(
      c(
        "i" = paste(
          "{sum(same_day)} scan{?s} on the day of injury: the phase is NA",
          "because the time of day is needed to tell hyperacute from acute."
        )
      ),
      class = "tbimagR_message_phase"
    )
  }
  classify_phase(hours, breaks_hours = breaks_hours)
}

# The phase levels in clinical order.
tbi_phases <- function() {
  c("hyperacute", "acute", "subacute", "chronic")
}

#' Classify the Image Artefact Grade
#'
#' Maps integer grades 0--4 to an ordered factor:
#' - 0: none
#' - 1: mild
#' - 2: moderate
#' - 3: severe
#' - 4: non-evaluable
#'
#' The grade applies to CT (beam hardening, metal from clips, drains or
#' fixation, motion) and to MRI (motion, susceptibility); record the type of
#' artefact in the QC log.
#'
#' @param grade Integer vector (0--4). Values outside this range, and values
#'   that are not whole numbers, produce `NA` with a warning.
#' @return Ordered factor with 5 levels: none < mild < moderate < severe <
#'   non-evaluable.
#' @export
#' @examples
#' classify_artifact(c(0, 1, 2, 3, 4))
classify_artifact <- function(grade) {
  check_metric_inputs(grade = grade)

  levels <- c("none", "mild", "moderate", "severe", "non-evaluable")
  labels_map <- stats::setNames(levels, as.character(0:4))

  out_of_range <- !is.na(grade) & (grade < 0 | grade > 4)
  if (any(out_of_range)) {
    cli::cli_warn(
      "Artefact grades outside 0-4 will be set to NA: {grade[out_of_range]}",
      class = "tbimagR_warning_input"
    )
  }
  fractional <- !is.na(grade) & !out_of_range & grade != round(grade)
  if (any(fractional)) {
    cli::cli_warn(
      "Artefact grades must be whole numbers; set to NA: {grade[fractional]}",
      class = "tbimagR_warning_input"
    )
  }
  out_of_range <- out_of_range | fractional

  result <- labels_map[as.character(grade)]
  result[out_of_range] <- NA_character_

  factor(result, levels = levels, ordered = TRUE)
}
