#' Reader Scores: Template, Validation and All CT Scores at Once
#'
#' Most CT scores in TBI are read by a radiologist. `tbimagR` keeps these
#' readings in a table with one row per patient, session and reader:
#'
#' | Column | Content |
#' |---|---|
#' | `pat_id`, `session` | identifiers |
#' | `reader_id`, `read_type` | who read it; `"central"`, `"local"` or `"automated"` |
#' | `cisterns` | basal cisterns `"present"`, `"compressed"` or `"absent"` |
#' | `suprasellar` | optional: suprasellar cistern for the Helsinki score (same levels); if absent, `cisterns` is used |
#' | `midline_shift_mm` | midline shift in mm (magnitude) |
#' | `edh`, `sdh`, `ich`, `ivh`, `tsah` | lesion types present (`TRUE`/`FALSE`) |
#' | `mass_ml` | volume of the largest high- or mixed-density lesion (mL) |
#' | `evacuated` | a mass lesion was surgically evacuated |
#' | `any_pathology` | any acute intracranial finding |
#' | `convexity_sah_mm`, `basal_sah_mm` | thickness of tSAH over the convexity and in the basal cisterns (mm; 0 if none) |
#' | `dai` | signs of diffuse axonal injury in basal ganglia, splenium or brainstem (Stockholm score) |
#' | `bilateral_sdh` | subdural haematomas on both sides |
#' | `notes` | free text |
#'
#' Storing `reader_id` and `read_type` matters: agreement between local and
#' central readers in CENTER-TBI differed between findings (Vande Vyvere et
#' al. 2019), so results should say who read the scans.
#'
#' - `reader_template()` returns an empty table with these columns (also in
#'   `inst/templates/reader_scores.csv`).
#' - `validate_reader_scores()` checks columns, levels and ranges.
#' - `score_all()` adds the Marshall, Rotterdam, Helsinki and Stockholm
#'   scores computed from each row.
#'
#' @param df Data frame of reader scores.
#' @param strict Logical. Stop on problems (`TRUE`, the default) or warn.
#' @return `reader_template()`: empty tibble. `validate_reader_scores()`:
#'   `df` as a tibble, invisibly. `score_all()`: `df` with the columns
#'   `marshall`, `rotterdam`, `helsinki`, `stockholm_tsah` and `stockholm`
#'   added.
#' @references Vande Vyvere T, Wilms G, Claes L, et al. (2019). Central
#'   versus local radiological reading of acute computed tomography
#'   characteristics in multi-center traumatic brain injury research.
#'   *Journal of Neurotrauma* 36(7):1080--1092. \doi{10.1089/neu.2018.6061}
#' @export
#' @examples
#' reader <- tbi_example_truth("reader")
#' validate_reader_scores(reader)
#' score_all(reader)[, c("pat_id", "marshall", "rotterdam", "helsinki",
#'                       "stockholm")]
reader_template <- function() {
  tibble::tibble(
    pat_id = character(), session = character(), reader_id = character(),
    read_type = character(), cisterns = character(),
    midline_shift_mm = numeric(), edh = logical(), sdh = logical(),
    ich = logical(), ivh = logical(), tsah = logical(), mass_ml = numeric(),
    evacuated = logical(), any_pathology = logical(),
    convexity_sah_mm = numeric(), basal_sah_mm = numeric(),
    dai = logical(), bilateral_sdh = logical(), notes = character()
  )
}

#' @rdname reader_template
#' @export
validate_reader_scores <- function(df, strict = TRUE) {
  df <- tibble::as_tibble(df)
  tmpl <- reader_template()
  issues <- character()
  missing <- setdiff(setdiff(names(tmpl), "notes"), names(df))
  if (length(missing) > 0) {
    issues <- c(issues, paste("Missing columns:", paste(missing, collapse = ", ")))
  }
  check_in <- function(col, allowed) {
    if (col %in% names(df)) {
      bad <- !is.na(df[[col]]) & !tolower(df[[col]]) %in% allowed
      if (any(bad)) {
        issues <<- c(issues, sprintf(
          "%s: %d value(s) not in %s", col, sum(bad),
          paste(allowed, collapse = "/")
        ))
      }
    }
  }
  check_in("cisterns", cistern_levels())
  check_in("read_type", c("central", "local", "automated"))
  for (col in c("edh", "sdh", "ich", "ivh", "tsah", "evacuated",
                "any_pathology", "dai", "bilateral_sdh")) {
    if (col %in% names(df) && !is.logical(df[[col]]) &&
          !all(df[[col]][!is.na(df[[col]])] %in% c(0, 1))) {
      issues <- c(issues, sprintf("%s must be TRUE/FALSE or 0/1", col))
    }
  }
  for (col in c("midline_shift_mm", "mass_ml", "convexity_sah_mm",
                "basal_sah_mm")) {
    if (col %in% names(df)) {
      x <- df[[col]]
      if (!is.numeric(x) || any(x < 0, na.rm = TRUE)) {
        issues <- c(issues, sprintf("%s must be numbers >= 0", col))
      }
    }
  }
  if (all(c("pat_id", "session", "reader_id") %in% names(df))) {
    dup <- duplicated(df[c("pat_id", "session", "reader_id")])
    if (any(dup)) {
      issues <- c(issues, sprintf("%d duplicated pat_id x session x reader_id rows",
                                  sum(dup)))
    }
  }
  if (length(issues) > 0) {
    msg <- c("Reader scores failed validation:",
             stats::setNames(issues, rep("x", length(issues))))
    if (strict) {
      cli::cli_abort(msg, class = "tbimagR_error_input")
    }
    cli::cli_warn(msg, class = "tbimagR_warning_input")
  }
  invisible(df)
}

#' @rdname reader_template
#' @export
score_all <- function(df) {
  df <- validate_reader_scores(df)
  flag <- function(x) as.logical(x)
  ivh <- flag(df$ivh)
  tsah <- flag(df$tsah)
  df$marshall <- score_marshall(
    midline_shift_mm = df$midline_shift_mm, cisterns = df$cisterns,
    mass_ml = df$mass_ml, evacuated = flag(df$evacuated),
    any_pathology = flag(df$any_pathology)
  )
  df$rotterdam <- score_rotterdam(
    cisterns = df$cisterns, midline_shift_mm = df$midline_shift_mm,
    edh = flag(df$edh), ivh_or_tsah = ivh | tsah
  )
  df$helsinki <- score_helsinki(
    sdh = flag(df$sdh), ich = flag(df$ich), edh = flag(df$edh),
    mass_gt25 = df$mass_ml > 25, ivh = ivh,
    cisterns = if ("suprasellar" %in% names(df)) df$suprasellar else df$cisterns
  )
  df$stockholm_tsah <- stockholm_tsah_score(
    convexity_mm = df$convexity_sah_mm, basal_mm = df$basal_sah_mm, ivh = ivh
  )
  df$stockholm <- score_stockholm(
    midline_shift_mm = df$midline_shift_mm, tsah_score = df$stockholm_tsah,
    edh = flag(df$edh), dai = flag(df$dai),
    bilateral_sdh = flag(df$bilateral_sdh)
  )
  df
}

#' Agreement Between Readers
#'
#' Agreement of two or more readers on one item of the reader table:
#'
#' - `"kappa_weighted"`: Cohen's kappa with quadratic weights for two
#'   readers and an ordinal item (e.g. `cisterns`, `marshall`).
#' - `"icc"`: ICC(2,1), two-way random effects, absolute agreement, single
#'   rater (Shrout and Fleiss 1979), for a numeric item (e.g.
#'   `midline_shift_mm`, `mass_ml`) and two or more readers.
#'
#' Only patients and sessions read by all readers are used.
#'
#' @param df Reader table with `pat_id`, `session`, `reader_id` and `item`.
#' @param item Character. Column to compare.
#' @param method Character. `"kappa_weighted"` or `"icc"`.
#' @param levels Character. For `"kappa_weighted"`: the ordered categories.
#'   Default: the factor levels of the item; for numeric scores the values
#'   in numeric order (so that -1 < 2 < 10); else the sorted unique values.
#' @return Tibble with `item`, `method`, `estimate`, `n_subjects` and
#'   `n_readers`.
#' @references Shrout PE, Fleiss JL (1979). Intraclass correlations: uses in
#'   assessing rater reliability. *Psychological Bulletin* 86(2):420--428.
#'   \doi{10.1037/0033-2909.86.2.420}
#' @export
#' @examples
#' reads <- data.frame(
#'   pat_id = rep(c("A", "B", "C", "D"), times = 2), session = "s1",
#'   reader_id = rep(c("R1", "R2"), each = 4),
#'   cisterns = c("present", "compressed", "absent", "present",
#'                "present", "compressed", "compressed", "present"),
#'   midline_shift_mm = c(0, 6, 11, 2, 0, 5, 12, 3)
#' )
#' reader_agreement(reads, "cisterns", "kappa_weighted",
#'                  levels = c("present", "compressed", "absent"))
#' reader_agreement(reads, "midline_shift_mm", "icc")
reader_agreement <- function(df, item, method = c("kappa_weighted", "icc"),
                             levels = NULL) {
  method <- rlang::arg_match(method)
  check_string(item)
  needed <- c("pat_id", "session", "reader_id", item)
  if (!all(needed %in% names(df))) {
    cli::cli_abort("{.arg df} needs columns {.field {needed}}.",
                   class = "tbimagR_error_input")
  }
  key <- paste(df$pat_id, df$session, sep = "\r")
  readers <- unique(df$reader_id)
  wide <- tapply(seq_len(nrow(df)), list(key, df$reader_id), function(i) i[1])
  idx <- wide[stats::complete.cases(wide), , drop = FALSE]
  vals <- df[[item]]
  n_sub <- nrow(idx)

  if (method == "kappa_weighted") {
    if (length(readers) != 2L) {
      cli::cli_abort("Weighted kappa needs exactly 2 readers.",
                     class = "tbimagR_error_input")
    }
    levels <- levels %||%
      if (is.factor(vals)) {
        levels(vals)
      } else if (is.numeric(vals)) {
        as.character(sort(unique(vals[!is.na(vals)])))   # numeric order
      } else {
        sort(unique(as.character(vals)))
      }
    r1 <- factor(as.character(vals[idx[, 1]]), levels = levels)
    r2 <- factor(as.character(vals[idx[, 2]]), levels = levels)
    est <- kappa_quadratic(r1, r2)
  } else {
    m <- matrix(as.numeric(vals[idx]), nrow = n_sub)
    est <- icc_2_1(m)
  }
  tibble::tibble(item = item, method = method, estimate = est,
                 n_subjects = n_sub, n_readers = length(readers))
}

kappa_quadratic <- function(r1, r2) {
  k <- nlevels(r1)
  ok <- !is.na(r1) & !is.na(r2)
  if (sum(ok) == 0L || k < 2L) return(NA_real_)
  o <- table(r1[ok], r2[ok]) / sum(ok)
  e <- outer(rowSums(o), colSums(o))
  w <- 1 - outer(seq_len(k), seq_len(k), function(i, j) (i - j)^2) / (k - 1)^2
  pe <- sum(w * e)
  if (isTRUE(all.equal(pe, 1))) return(NA_real_)
  (sum(w * o) - pe) / (1 - pe)
}

icc_2_1 <- function(m) {
  m <- m[stats::complete.cases(m), , drop = FALSE]
  n <- nrow(m)
  k <- ncol(m)
  if (n < 2L || k < 2L) return(NA_real_)
  grand <- mean(m)
  ssr <- k * sum((rowMeans(m) - grand)^2)
  ssc <- n * sum((colMeans(m) - grand)^2)
  sst <- sum((m - grand)^2)
  sse <- sst - ssr - ssc
  msr <- ssr / (n - 1)
  msc <- ssc / (k - 1)
  mse <- sse / ((n - 1) * (k - 1))
  (msr - mse) / (msr + (k - 1) * mse + k * (msc - mse) / n)
}
