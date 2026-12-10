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
#' - `"pct33"`: an increase of at least 33 %.
#' - `"pct33_or_6ml"` and `"pct33_or_12.5ml"`: at least 33 % or at least
#'   6 mL (12.5 mL), the haematoma expansion definitions compared by
#'   Dowlatshahi et al. (2011) for spontaneous intracerebral haemorrhage.
#' - `"abs5"`: an absolute increase of at least 5 mL.
#' - a list with `relative` (fraction, e.g. 0.3), `absolute` (mL), `rule`
#'   (`"either"` or `"both"`) and `strict` (`TRUE` for "more than" instead
#'   of "at least", as some studies define it) for any other definition.
#'
#' A lesion absent on the first scan (`v1 == 0`) and present on the second
#' (a new lesion) counts as progression when the definition has no absolute
#' threshold; with an absolute threshold, its volume must reach that
#' threshold (with `rule = "both"` as well as `"either"`, since the relative
#' increase is unbounded).
#'
#' @param v1,v2 Numeric. Lesion volume (mL) on the first and the second
#'   scan. Values must be finite and nonnegative; missing values propagate.
#' @param definition One of `"any"`, `"pct30"`, `"pct33"`,
#'   `"pct33_or_6ml"`, `"pct33_or_12.5ml"`, `"abs5"`, or a list (see
#'   Details).
#' @return Logical vector with attribute `definition` (a character string
#'   describing the definition used). `lesion_change()` returns a tibble
#'   with `change_ml` and `change_pct` (`NA` when `v1` is 0).
#' @references Dowlatshahi D, Demchuk AM, Flaherty ML, Ali M, Lyden PL,
#'   Smith EE (2011). Defining hematoma expansion in intracerebral
#'   hemorrhage: relationship with patient outcomes. *Neurology*
#'   76:1238--1244. \doi{10.1212/WNL.0b013e3182143317}
#'
#'   Adatia K, Newcombe VFJ, Menon DK (2021). Contusion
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
  check_progression_volumes(v1, v2)
  def <- progression_definition(definition)
  n <- common_length(list(v1, v2))
  v1 <- rep_len(v1, n)
  v2 <- rep_len(v2, n)
  diff <- v2 - v1
  rel <- ifelse(v1 > 0, diff / v1, NA_real_)

  ge <- if (isTRUE(def$strict)) `>` else `>=`
  rel_ok <- if (is.null(def$relative)) NA else ge(rel, def$relative)
  abs_ok <- if (is.null(def$absolute)) NA else ge(diff, def$absolute)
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
  out[new_lesion] <- if (def$type == "rule" && !is.null(def$absolute)) {
    ge(v2[new_lesion], def$absolute)
  } else {
    TRUE
  }
  out[!is.na(v1) & !is.na(v2) & v1 == 0 & v2 == 0] <- FALSE
  out[is.na(v1) | is.na(v2)] <- NA
  structure(out, definition = def$label)
}

#' @rdname contusion_progression
#' @export
lesion_change <- function(v1, v2) {
  check_progression_volumes(v1, v2)
  n <- common_length(list(v1, v2))
  v1 <- rep_len(v1, n)
  v2 <- rep_len(v2, n)
  tibble::tibble(
    change_ml = v2 - v1,
    change_pct = ifelse(v1 > 0, 100 * (v2 - v1) / v1, NA_real_)
  )
}

progression_definition <- function(definition, call = rlang::caller_env()) {
  if (is.character(definition) && length(definition) == 1L && !is.na(definition)) {
    return(switch(definition,
      any = list(type = "any", label = "any increase in volume"),
      pct30 = list(type = "rule", relative = 0.3, absolute = NULL,
                   rule = "either",
                   label = "increase of at least 30% of the first volume"),
      pct33 = list(type = "rule", relative = 0.33, absolute = NULL,
                   rule = "either",
                   label = "increase of at least 33% of the first volume"),
      pct33_or_6ml = list(type = "rule", relative = 0.33, absolute = 6,
                          rule = "either",
                          label = "increase of at least 33% or at least 6 mL"),
      pct33_or_12.5ml = list(type = "rule", relative = 0.33, absolute = 12.5,
                             rule = "either",
                             label = "increase of at least 33% or at least 12.5 mL"),
      abs5 = list(type = "rule", relative = NULL, absolute = 5,
                  rule = "either", label = "absolute increase of at least 5 mL"),
      cli::cli_abort(
        "{.arg definition} must be one of {.val {progression_presets}} or a list.",
        class = "tbimagR_error_input", call = call
      )
    ))
  }
  if (is.list(definition)) {
    rel <- definition$relative
    abs <- definition$absolute
    rule <- definition$rule %||% "either"
    strict <- definition$strict %||% FALSE
    if (!is.logical(strict) || length(strict) != 1L || is.na(strict)) {
      cli::cli_abort("{.field strict} must be TRUE or FALSE.",
                     class = "tbimagR_error_input", call = call)
    }
    for (field in c("relative", "absolute")) {
      value <- definition[[field]]
      if (!is.null(value) && (!is.numeric(value) || length(value) != 1L ||
                              !is.finite(value) || value < 0)) {
        cli::cli_abort("{.field {field}} must be one finite nonnegative number.",
                       class = "tbimagR_error_input", call = call)
      }
    }
    if (is.null(rel) && is.null(abs)) {
      cli::cli_abort(
        "A list {.arg definition} needs {.field relative} and/or {.field absolute}.",
        class = "tbimagR_error_input", call = call
      )
    }
    if (!is.character(rule) || length(rule) != 1L || is.na(rule) ||
          !rule %in% c("either", "both")) {
      cli::cli_abort("{.field rule} must be {.val either} or {.val both}.",
                     class = "tbimagR_error_input", call = call)
    }
    op <- if (strict) ">" else ">="
    parts <- c(
      if (!is.null(rel)) sprintf("relative increase %s %g%%", op, 100 * rel),
      if (!is.null(abs)) sprintf("absolute increase %s %g mL", op, abs)
    )
    joiner <- if (rule == "both") " and " else " or "
    return(list(type = "rule", relative = rel, absolute = abs, rule = rule,
                strict = strict, label = paste(parts, collapse = joiner)))
  }
  cli::cli_abort(
    "{.arg definition} must be one of {.val {progression_presets}} or a list.",
    class = "tbimagR_error_input", call = call
  )
}

progression_presets <- c("any", "pct30", "pct33", "pct33_or_6ml",
                         "pct33_or_12.5ml", "abs5")

check_progression_volumes <- function(v1, v2) {
  check_metric_inputs(v1 = v1, v2 = v2)
  for (arg in c("v1", "v2")) {
    x <- get(arg)
    if (any(!is.na(x) & (!is.finite(x) | x < 0))) {
      cli::cli_abort("{.arg {arg}} must contain finite nonnegative volumes or NA.",
                     class = "tbimagR_error_input")
    }
  }
  invisible(TRUE)
}
