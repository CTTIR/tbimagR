#' Haemorrhagic Progression of Contusion
#'
#' Classifies whether a contusion (or another haemorrhagic lesion) has
#' progressed between two scans, from its volume on each.
#'
#' There is no agreed definition of haemorrhagic progression of contusion
#' (HPC). Studies have used any increase in volume, relative increases from
#' 5 % to 50 %, absolute increases, and combinations; the reported
#' incidence depends strongly on the choice. `definition` therefore has no
#' default, and the definition used is stored with the result:
#'
#' - `"any"`: any increase in volume.
#' - `"pct30"`: an increase of at least 30 % of the first volume, a common
#'   choice in the literature.
#' - a list with `relative` (fraction, e.g. 0.3), `absolute` (mL) and
#'   `rule` (`"either"` or `"both"`) for any other definition.
#'
#' A lesion absent on the first scan (`v1 == 0`) and present on the second
#' counts as progression under every definition (a new lesion).
#'
#' @param v1,v2 Numeric. Lesion volume (mL) on the first and the second
#'   scan.
#' @param definition `"any"`, `"pct30"` or a list (see Details).
#' @return Logical vector with attribute `definition` (a character string
#'   describing the definition used). `lesion_change()` returns a tibble
#'   with `change_ml` and `change_pct` (`NA` when `v1` is 0).
#' @references Adatia K, Newcombe VFJ, Menon DK (2021). Contusion
#'   progression following traumatic brain injury: a review of clinical and
#'   radiological predictors, and influence on outcome. *Neurocritical Care*
#'   34:312--324. \doi{10.1007/s12028-020-00994-4}
#' @export
#' @examples
#' contusion_progression(v1 = c(10, 10, 0), v2 = c(13, 12.9, 2),
#'                       definition = "pct30")
#' contusion_progression(10, 14,
#'   definition = list(relative = 0.3, absolute = 5, rule = "both"))
#' lesion_change(10, 13)
contusion_progression <- function(v1, v2, definition) {
  rlang::check_required(definition)
  check_metric_inputs(v1 = v1, v2 = v2)
  def <- progression_definition(definition)
  n <- common_length(list(v1, v2))
  v1 <- rep_len(v1, n)
  v2 <- rep_len(v2, n)
  diff <- v2 - v1
  rel <- ifelse(v1 > 0, diff / v1, NA_real_)

  rel_ok <- if (is.null(def$relative)) NA else rel >= def$relative
  abs_ok <- if (is.null(def$absolute)) NA else diff >= def$absolute
  out <- switch(def$type,
    any = diff > 0,
    rule = {
      if (is.null(def$relative)) {
        abs_ok
      } else if (is.null(def$absolute)) {
        rel_ok
      } else if (def$rule == "both") {
        rel_ok & abs_ok
      } else {
        rel_ok | abs_ok
      }
    }
  )
  new_lesion <- !is.na(v1) & !is.na(v2) & v1 == 0 & v2 > 0
  out[new_lesion] <- TRUE
  out[!is.na(v1) & !is.na(v2) & v1 == 0 & v2 == 0] <- FALSE
  out[is.na(v1) | is.na(v2)] <- NA
  structure(out, definition = def$label)
}

#' @rdname contusion_progression
#' @export
lesion_change <- function(v1, v2) {
  check_metric_inputs(v1 = v1, v2 = v2)
  tibble::tibble(
    change_ml = v2 - v1,
    change_pct = ifelse(v1 > 0, 100 * (v2 - v1) / v1, NA_real_)
  )
}

progression_definition <- function(definition, call = rlang::caller_env()) {
  if (is.character(definition) && length(definition) == 1L) {
    return(switch(definition,
      any = list(type = "any", label = "any increase in volume"),
      pct30 = list(type = "rule", relative = 0.3, absolute = NULL,
                   rule = "either",
                   label = "increase of at least 30% of the first volume"),
      cli::cli_abort(
        "{.arg definition} must be {.val any}, {.val pct30} or a list.",
        class = "tbimagR_error_input", call = call
      )
    ))
  }
  if (is.list(definition)) {
    rel <- definition$relative
    abs <- definition$absolute
    rule <- definition$rule %||% "either"
    if (is.null(rel) && is.null(abs)) {
      cli::cli_abort(
        "A list {.arg definition} needs {.field relative} and/or {.field absolute}.",
        class = "tbimagR_error_input", call = call
      )
    }
    if (!rule %in% c("either", "both")) {
      cli::cli_abort("{.field rule} must be {.val either} or {.val both}.",
                     class = "tbimagR_error_input", call = call)
    }
    parts <- c(
      if (!is.null(rel)) sprintf("relative increase >= %g%%", 100 * rel),
      if (!is.null(abs)) sprintf("absolute increase >= %g mL", abs)
    )
    joiner <- if (rule == "both") " and " else " or "
    return(list(type = "rule", relative = rel, absolute = abs, rule = rule,
                label = paste(parts, collapse = joiner)))
  }
  cli::cli_abort(
    "{.arg definition} must be {.val any}, {.val pct30} or a list.",
    class = "tbimagR_error_input", call = call
  )
}
