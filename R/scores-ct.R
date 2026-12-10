#' Marshall CT Classification
#'
#' Classifies an admission head CT in traumatic brain injury (TBI) into the
#' six Marshall categories (Marshall et al. 1991):
#'
#' | Class | Definition |
#' |---|---|
#' | I | No visible intracranial pathology |
#' | II | Cisterns present, shift 0--5 mm, no dense lesion > 25 mL |
#' | III (swelling) | Cisterns compressed/absent, shift 0--5 mm, none > 25 mL |
#' | IV (shift) | Midline shift > 5 mm, no lesion > 25 mL |
#' | V | Any lesion surgically evacuated |
#' | VI | High- or mixed-density lesion > 25 mL, not surgically evacuated |
#'
#' The rules are applied in the order V, VI, IV, III, II, I. A result needs
#' only the inputs used up to the decision: an evacuated lesion gives "V"
#' whatever the other inputs; otherwise a missing (`NA`) input needed for
#' the decision gives `NA`. There are no partial scores.
#'
#' All arguments are vectorised: each has length 1 or the common length.
#'
#' @param midline_shift_mm Numeric. Midline shift in mm (absolute value is used).
#' @param cisterns Character. Basal cisterns: `"present"` (normal),
#'   `"compressed"` or `"absent"`.
#' @param mass_ml Numeric. Volume in mL of the largest high- or
#'   mixed-density lesion, evacuated or not (with `evacuated = TRUE` the
#'   class is V whatever the volume); 0 if none. The Helsinki score uses
#'   the same value.
#' @param evacuated Logical (or 0/1). Was any lesion surgically evacuated?
#' @param any_pathology Logical (or 0/1). Is any intracranial pathology
#'   visible?
#' @param data Optional data frame. Arguments not given in the call are
#'   taken from the columns of the same name.
#' @return Unordered factor with display levels `"I"`, `"II"`, ..., `"VI"`.
#'   These categories are not a monotonic severity scale; use nominal
#'   agreement and do not infer ordinal contrasts from their display order.
#' @references Marshall LF, Marshall SB, Klauber MR, et al. (1991). A new
#'   classification of head injury based on computerized tomography.
#'   *Journal of Neurosurgery* 75(Suppl):S14--S20.
#'   \doi{10.3171/sup.1991.75.1s.0s14}
#'
#'   Thelin EP, Nelson DW, Vehviläinen J, et al. (2017). Evaluation of novel
#'   computerized tomography scoring systems in human traumatic brain
#'   injury. *PLOS Medicine* 14(8):e1002368.
#'   \doi{10.1371/journal.pmed.1002368}
#' @family CT scores
#' @export
#' @examples
#' score_marshall(midline_shift_mm = 2, cisterns = "present", mass_ml = 0,
#'                evacuated = FALSE, any_pathology = TRUE)
#'
#' # Vectorised, e.g. over a reader table
#' reads <- data.frame(
#'   midline_shift_mm = c(0, 7, 3),
#'   cisterns = c("present", "compressed", "absent"),
#'   mass_ml = c(0, 10, 40),
#'   evacuated = c(FALSE, FALSE, FALSE),
#'   any_pathology = c(FALSE, TRUE, TRUE)
#' )
#' score_marshall(data = reads)
score_marshall <- function(midline_shift_mm, cisterns, mass_ml, evacuated,
                           any_pathology, data = NULL) {
  a <- args_from_data(
    c("midline_shift_mm", "cisterns", "mass_ml", "evacuated", "any_pathology"), data
  )
  check_metric_inputs(midline_shift_mm = a$midline_shift_mm, mass_ml = a$mass_ml)
  cis <- as_level(a$cisterns, cistern_levels(), arg = "cisterns")
  evac <- as_flag(a$evacuated, arg = "evacuated")
  path <- as_flag(a$any_pathology, arg = "any_pathology")
  check_lengths(list(midline_shift_mm = a$midline_shift_mm, cisterns = cis, mass_ml = a$mass_ml,
                     evacuated = evac, any_pathology = path))
  n <- common_length(list(a$midline_shift_mm, cis, a$mass_ml, evac, path))
  mls <- abs(rep_len(a$midline_shift_mm, n))
  cis <- rep_len(cis, n)
  mass <- rep_len(a$mass_ml, n)
  evac <- rep_len(evac, n)
  path <- rep_len(path, n)

  # Rules in order of precedence. A row takes the class of its first TRUE
  # rule; an NA rule before that stops the row with NA.
  rules <- list(
    V = evac,
    VI = mass > 25,
    IV = mls > 5,
    III = ifelse(is.na(cis), NA, cis %in% c("compressed", "absent")),
    II = path
  )
  out <- rep(NA_character_, n)
  todo <- rep(TRUE, n)
  for (cls in names(rules)) {
    cond <- rules[[cls]]
    out[todo & !is.na(cond) & cond] <- cls
    todo <- todo & !is.na(cond) & !cond
  }
  out[todo] <- "I"

  factor(out, levels = c("I", "II", "III", "IV", "V", "VI"), ordered = FALSE)
}

#' Rotterdam CT Score
#'
#' Computes the Rotterdam CT score (Maas et al. 2005), which predicts
#' 6-month mortality after TBI:
#'
#' | Item | Points |
#' |---|---|
#' | Basal cisterns | normal 0, compressed 1, absent 2 |
#' | Midline shift | 0--5 mm 0, > 5 mm 1 |
#' | Epidural mass lesion | **present 0, absent 1** |
#' | Intraventricular blood or traumatic SAH | absent 0, present 1 |
#' | Total | sum + 1 (range 1--6) |
#'
#' Note the epidural item: an epidural haematoma *lowers* the score,
#' because it carries a better prognosis than other mass lesions.
#'
#' @inheritParams score_marshall
#' @param edh Logical (or 0/1). Is an epidural mass lesion present?
#' @param ivh_or_tsah Logical (or 0/1). Is intraventricular blood or
#'   traumatic subarachnoid haemorrhage present?
#' @return Integer vector, 1 to 6; `NA` if any input is `NA`.
#' @references Maas AIR, Hukkelhoven CWPM, Marshall LF, Steyerberg EW
#'   (2005). Prediction of outcome in traumatic brain injury with computed
#'   tomographic characteristics: a comparison between the computed
#'   tomographic classification and combinations of computed tomographic
#'   predictors. *Neurosurgery* 57(6):1173--1182.
#'   \doi{10.1227/01.neu.0000186013.63046.6b}
#' @family CT scores
#' @export
#' @examples
#' # Best case: normal cisterns, no shift, epidural haematoma, no IVH/tSAH
#' score_rotterdam(cisterns = "present", midline_shift_mm = 0, edh = TRUE,
#'                 ivh_or_tsah = FALSE)
#' # Worst case
#' score_rotterdam(cisterns = "absent", midline_shift_mm = 8, edh = FALSE,
#'                 ivh_or_tsah = TRUE)
score_rotterdam <- function(cisterns, midline_shift_mm, edh, ivh_or_tsah,
                            data = NULL) {
  a <- args_from_data(c("cisterns", "midline_shift_mm", "edh", "ivh_or_tsah"), data)
  check_metric_inputs(midline_shift_mm = a$midline_shift_mm)
  cis <- as_level(a$cisterns, cistern_levels(), arg = "cisterns")
  edh <- as_flag(a$edh, arg = "edh")
  ivh <- as_flag(a$ivh_or_tsah, arg = "ivh_or_tsah")
  check_lengths(list(cisterns = cis, midline_shift_mm = a$midline_shift_mm, edh = edh,
                     ivh_or_tsah = ivh))

  cis_pts <- unname(c(present = 0L, compressed = 1L, absent = 2L)[cis])
  as.integer(cis_pts + (abs(a$midline_shift_mm) > 5) + (!edh) + ivh + 1L)
}

#' Helsinki CT Score
#'
#' Computes the Helsinki CT score (Raj et al. 2014), as tabulated by Thelin
#' et al. (2017):
#'
#' | Item | Points |
#' |---|---|
#' | Mass lesion type, if present | SDH 2, ICH/contusion 2, EDH -3 |
#' | Mass lesion size | haematoma volume > 25 mL: 2 |
#' | Intraventricular haemorrhage | present: 3 |
#' | Suprasellar cistern | normal 0, compressed 1, absent 5 |
#' | Total | sum (range -3 to 14) |
#'
#' Raj et al. grade the suprasellar cistern. `cisterns` takes that reading;
#' [score_all()] uses the column `suprasellar` of the reader table when it
#' exists and otherwise the basal-cistern reading (`cisterns`) as a proxy.
#'
#' The points of the lesion types add up when several are present; this is
#' what the published range of -3 to 14 implies (the maximum of 14 needs
#' both a subdural and an intracerebral haematoma).
#'
#' @inheritParams score_marshall
#' @param sdh,ich,edh Logical (or 0/1). Is a subdural haematoma, an
#'   intracerebral haematoma or contusion, or an epidural haematoma present
#'   as a mass lesion?
#' @param mass_gt25 Logical (or 0/1). Is a haematoma larger than 25 mL?
#' @param ivh Logical (or 0/1). Is intraventricular haemorrhage present?
#' @return Integer vector, -3 to 14; `NA` if any input is `NA`.
#' @references Raj R, Siironen J, Skrifvars MB, Hernesniemi J, Kivisaari R
#'   (2014). Predicting outcome in traumatic brain injury: development of a
#'   novel computerized tomography classification system (Helsinki
#'   computerized tomography score). *Neurosurgery* 75(6):632--647.
#'   \doi{10.1227/NEU.0000000000000533}
#'
#'   Thelin EP, Nelson DW, Vehviläinen J, et al. (2017). Evaluation of novel
#'   computerized tomography scoring systems in human traumatic brain
#'   injury: an observational, multicenter study. *PLOS Medicine*
#'   14(8):e1002368. \doi{10.1371/journal.pmed.1002368}
#' @family CT scores
#' @export
#' @examples
#' score_helsinki(sdh = TRUE, ich = FALSE, edh = FALSE, mass_gt25 = TRUE,
#'                ivh = FALSE, cisterns = "compressed")
score_helsinki <- function(sdh, ich, edh, mass_gt25, ivh, cisterns,
                           data = NULL) {
  a <- args_from_data(
    c("sdh", "ich", "edh", "mass_gt25", "ivh", "cisterns"), data
  )
  sdh <- as_flag(a$sdh, arg = "sdh")
  ich <- as_flag(a$ich, arg = "ich")
  edh <- as_flag(a$edh, arg = "edh")
  big <- as_flag(a$mass_gt25, arg = "mass_gt25")
  ivh <- as_flag(a$ivh, arg = "ivh")
  cis <- as_level(a$cisterns, cistern_levels(), arg = "cisterns")
  check_lengths(list(sdh = sdh, ich = ich, edh = edh, mass_gt25 = big,
                     ivh = ivh, cisterns = cis))

  cis_pts <- unname(c(present = 0L, compressed = 1L, absent = 5L)[cis])
  as.integer(2L * sdh + 2L * ich - 3L * edh + 2L * big + 3L * ivh + cis_pts)
}

#' Stockholm CT Score
#'
#' Computes the Stockholm CT score (Nelson et al. 2010), a continuous
#' score, as tabulated by Thelin et al. (2017):
#'
#' \deqn{MLS/10 + tSAH/2 - EDH + DAI + bilateral\ SDH + 1}
#'
#' where MLS is the midline shift in mm, tSAH the traumatic subarachnoid
#' haemorrhage score (0--6, see `stockholm_tsah_score()`), EDH 1 if an
#' epidural haematoma is present, DAI 1 if diffuse axonal injury is seen in
#' the basal ganglia, splenium or brainstem, and bilateral SDH 1 if subdural
#' haematomas are present on both sides.
#'
#' `stockholm_tsah_score()` sums SAH over the convexities (1 if 1--5 mm,
#' 2 if > 5 mm thick), SAH in the basal cisterns (same points) and
#' intraventricular haemorrhage (2 if present). A thickness of 0 means no
#' SAH; any SAH thinner than 1 mm is counted as 1 point here, because the
#' published table does not score it separately.
#'
#' @inheritParams score_marshall
#' @param tsah_score Numeric, 0--6. The tSAH sub-score from
#'   `stockholm_tsah_score()`.
#' @param edh Logical (or 0/1). Is an epidural haematoma present?
#' @param dai Logical (or 0/1). Diffuse axonal injury in the basal ganglia,
#'   splenium or brainstem?
#' @param bilateral_sdh Logical (or 0/1). Subdural haematomas on both
#'   sides?
#' @param convexity_mm,basal_mm Numeric. Maximal thickness in mm of SAH
#'   over the convexities and in the basal cisterns; 0 if none.
#' @param ivh Logical (or 0/1). Is intraventricular haemorrhage present?
#' @return `score_stockholm()`: numeric vector. `stockholm_tsah_score()`:
#'   integer vector, 0--6. `NA` if any input is `NA`.
#' @references Nelson DW, Nyström H, MacCallum RM, et al. (2010). Extended
#'   analysis of early computed tomography scans of traumatic brain injured
#'   patients and relations to outcome. *Journal of Neurotrauma*
#'   27(1):51--64. \doi{10.1089/neu.2009.0986}
#'
#'   Thelin EP, Nelson DW, Vehviläinen J, et al. (2017). Evaluation of novel
#'   computerized tomography scoring systems in human traumatic brain
#'   injury: an observational, multicenter study. *PLOS Medicine*
#'   14(8):e1002368. \doi{10.1371/journal.pmed.1002368}
#' @family CT scores
#' @export
#' @examples
#' tsah <- stockholm_tsah_score(convexity_mm = 3, basal_mm = 6, ivh = TRUE)
#' tsah
#' score_stockholm(midline_shift_mm = 10, tsah_score = tsah, edh = FALSE, dai = TRUE,
#'                 bilateral_sdh = FALSE)
score_stockholm <- function(midline_shift_mm, tsah_score, edh, dai, bilateral_sdh,
                            data = NULL) {
  a <- args_from_data(
    c("midline_shift_mm", "tsah_score", "edh", "dai", "bilateral_sdh"), data
  )
  check_metric_inputs(midline_shift_mm = a$midline_shift_mm, tsah_score = a$tsah_score)
  edh <- as_flag(a$edh, arg = "edh")
  dai <- as_flag(a$dai, arg = "dai")
  bil <- as_flag(a$bilateral_sdh, arg = "bilateral_sdh")
  check_lengths(list(midline_shift_mm = a$midline_shift_mm, tsah_score = a$tsah_score, edh = edh,
                     dai = dai, bilateral_sdh = bil))
  bad <- !is.na(a$tsah_score) & (a$tsah_score < 0 | a$tsah_score > 6)
  if (any(bad)) {
    cli::cli_abort("{.arg tsah_score} must be between 0 and 6.",
                   class = "tbimagR_error_input")
  }
  abs(a$midline_shift_mm) / 10 + a$tsah_score / 2 - edh + dai + bil + 1
}

#' @rdname score_stockholm
#' @export
stockholm_tsah_score <- function(convexity_mm, basal_mm, ivh) {
  check_metric_inputs(convexity_mm = convexity_mm, basal_mm = basal_mm)
  ivh <- as_flag(ivh)
  check_lengths(list(convexity_mm = convexity_mm, basal_mm = basal_mm,
                     ivh = ivh))
  if (any(c(convexity_mm, basal_mm) < 0, na.rm = TRUE)) {
    cli::cli_abort("SAH thickness must not be negative.",
                   class = "tbimagR_error_input")
  }
  pts <- function(mm) (mm > 0) + (mm > 5)
  as.integer(pts(convexity_mm) + pts(basal_mm) + 2L * ivh)
}

#' Fisher and Modified Fisher Grades
#'
#' Grades subarachnoid haemorrhage (SAH) on CT. Both scales were developed
#' for aneurysmal SAH and are also used to describe traumatic SAH.
#'
#' **Original Fisher scale** (Fisher et al. 1980):
#' 1 no blood; 2 diffuse thin SAH (vertical layers < 1 mm); 3 localised clot
#' and/or vertical layers >= 1 mm ("thick"); 4 intracerebral or
#' intraventricular clot with diffuse or no SAH. Thick SAH gives grade 3
#' even with intracerebral or intraventricular blood; otherwise any
#' intracerebral or intraventricular blood gives grade 4.
#'
#' **Modified Fisher scale** (Frontera et al. 2006):
#' 0 no SAH or IVH; 1 thin SAH, no IVH; 2 thin SAH with IVH; 3 thick SAH,
#' no IVH; 4 thick SAH with IVH. Thick means SAH completely filling at least
#' one cistern or fissure. IVH without SAH is graded 2 here. `ich` is not
#' used by the modified scale.
#'
#' @inheritParams score_marshall
#' @param sah Character. `"none"`, `"thin"` or `"thick"`, with the meaning
#'   of the scale chosen by `modified`.
#' @param ivh Logical (or 0/1). Intraventricular blood present?
#' @param ich Logical (or 0/1). Intracerebral clot present? Needed for the
#'   original scale only; may be omitted when `modified = TRUE`.
#' @param modified Logical. Use the modified Fisher scale? Default `FALSE`.
#' @return Integer vector: 1--4 (original) or 0--4 (modified); `NA` if a
#'   needed input is `NA`.
#' @references Fisher CM, Kistler JP, Davis JM (1980). Relation of cerebral
#'   vasospasm to subarachnoid hemorrhage visualized by computerized
#'   tomographic scanning. *Neurosurgery* 6(1):1--9.
#'   \doi{10.1097/00006123-198001000-00001}
#'
#'   Frontera JA, Claassen J, Schmidt JM, et al. (2006). Prediction of
#'   symptomatic vasospasm after subarachnoid hemorrhage: the modified
#'   Fisher scale. *Neurosurgery* 59(1):21--27.
#'   \doi{10.1227/01.NEU.0000218821.34014.1B}
#' @family CT scores
#' @export
#' @examples
#' score_fisher(sah = c("none", "thin", "thick"), ivh = FALSE, ich = FALSE)
#' score_fisher(sah = c("thin", "thick"), ivh = TRUE, modified = TRUE)
score_fisher <- function(sah, ivh, ich = NULL, modified = FALSE,
                         data = NULL) {
  if (!is.logical(modified) || length(modified) != 1L || is.na(modified)) {
    cli::cli_abort("{.arg modified} must be TRUE or FALSE.",
                   class = "tbimagR_error_input")
  }
  needed <- if (modified) c("sah", "ivh") else c("sah", "ivh", "ich")
  a <- args_from_data(needed, data)
  sah <- as_level(a$sah, c("none", "thin", "thick"), arg = "sah")
  ivh <- as_flag(a$ivh, arg = "ivh")

  if (modified) {
    check_lengths(list(sah = sah, ivh = ivh))
    n <- common_length(list(sah, ivh))
    sah <- rep_len(sah, n)
    ivh <- rep_len(ivh, n)
    out <- ifelse(sah == "thick", 3L, ifelse(sah == "thin", 1L, 0L)) +
      ifelse(sah == "none", 2L * ivh, as.integer(ivh))
    out[sah == "none" & !is.na(ivh) & !ivh] <- 0L
    return(as.integer(out))
  }

  ich <- as_flag(a$ich, arg = "ich")
  check_lengths(list(sah = sah, ivh = ivh, ich = ich))
  n <- common_length(list(sah, ivh, ich))
  sah <- rep_len(sah, n)
  clot <- rep_len(ivh, n) | rep_len(ich, n)
  out <- rep(NA_integer_, n)
  out[!is.na(sah) & sah == "thick"] <- 3L
  rest <- is.na(out) & !is.na(sah)
  out[rest & !is.na(clot) & clot] <- 4L
  rest <- is.na(out) & !is.na(sah) & !is.na(clot)
  out[rest & sah == "thin"] <- 2L
  out[rest & sah == "none"] <- 1L
  out
}

#' Graeb and Modified Graeb Scores for Intraventricular Haemorrhage
#'
#' Semi-quantitative scores of intraventricular haemorrhage (IVH) on CT.
#'
#' **Original Graeb score** (Graeb et al. 1982), range 0--12: each lateral
#' ventricle 0--4 (1 trace, 2 less than half filled, 3 more than half
#' filled, 4 filled and expanded); third and fourth ventricle 0--2 each
#' (1 blood present, 2 filled and expanded). Give `lateral_left`,
#' `lateral_right`, `third` and `fourth`.
#'
#' **Modified Graeb score** (Morgan et al. 2013), range 0--32: lateral
#' ventricles 0--4 each, occipital horns 0--2 each, temporal horns 0--2
#' each, third and fourth ventricle 0--4 each, plus 1 for each of these
#' eight compartments that is expanded by clot. Give `lateral_left`,
#' `lateral_right`, `occipital_left`, `occipital_right`, `temporal_left`,
#' `temporal_right`, `third`, `fourth` and `expanded` (the number of
#' expanded compartments, 0--8).
#'
#' @param ... Compartment scores (named numeric vectors, see Details).
#' @param version Character. `"original"` (default) or `"modified"`.
#' @param data Optional data frame with the compartment scores as columns.
#' @return Integer vector; `NA` if any compartment score is `NA`.
#' @references Graeb DA, Robertson WD, Lapointe JS, Nugent RA, Harrison PB
#'   (1982). Computed tomographic diagnosis of intraventricular hemorrhage:
#'   etiology and prognosis. *Radiology* 143(1):91--96.
#'   \doi{10.1148/radiology.143.1.6977795}
#'
#'   Morgan TC, Dawson J, Spengler D, et al. (2013). The modified Graeb
#'   score: an enhanced tool for intraventricular hemorrhage measurement and
#'   prediction of functional outcome. *Stroke* 44(3):635--641.
#'   \doi{10.1161/STROKEAHA.112.670653}
#' @family CT scores
#' @export
#' @examples
#' score_graeb(lateral_left = 2, lateral_right = 1, third = 1, fourth = 0)
#' score_graeb(
#'   lateral_left = 4, lateral_right = 3, occipital_left = 2,
#'   occipital_right = 1, temporal_left = 0, temporal_right = 0,
#'   third = 2, fourth = 1, expanded = 1, version = "modified"
#' )
score_graeb <- function(..., version = c("original", "modified"),
                        data = NULL) {
  version <- rlang::arg_match(version)
  fn_call <- rlang::current_env()
  dots <- list(...)
  spec <- if (version == "original") {
    c(lateral_left = 4, lateral_right = 4, third = 2, fourth = 2)
  } else {
    c(lateral_left = 4, lateral_right = 4, occipital_left = 2,
      occipital_right = 2, temporal_left = 2, temporal_right = 2,
      third = 4, fourth = 4, expanded = 8)
  }
  unknown <- setdiff(names(dots), names(spec))
  allowed <- names(spec)
  if (length(unknown) > 0L || (length(dots) > 0L && is.null(names(dots)))) {
    cli::cli_abort(
      c("Unknown or unnamed compartments for the {version} Graeb score.",
        "i" = "Allowed: {.arg {allowed}}."),
      class = "tbimagR_error_input"
    )
  }
  vals <- lapply(names(spec), function(nm) {
    if (!is.null(dots[[nm]])) {
      dots[[nm]]
    } else if (!is.null(data) && nm %in% names(data)) {
      data[[nm]]
    } else {
      cli::cli_abort("Compartment {.arg {nm}} is missing.",
                     class = "tbimagR_error_input", call = fn_call)
    }
  })
  names(vals) <- names(spec)
  do.call(check_metric_inputs, vals)
  for (nm in names(spec)) {
    v <- vals[[nm]]
    bad <- !is.na(v) & (v < 0 | v > spec[[nm]] | v != round(v))
    if (any(bad)) {
      cli::cli_abort(
        "{.arg {nm}} must be a whole number from 0 to {spec[[nm]]}.",
        class = "tbimagR_error_input"
      )
    }
  }
  as.integer(Reduce(`+`, vals))
}

# Internal ----------------------------------------------------------------

cistern_levels <- function() {
  c("present", "compressed", "absent")
}

# Collect the arguments `names` of the calling function: a value given in
# the call wins, otherwise the column of `data` with the same name. Errors
# if neither is there.
args_from_data <- function(names, data, env = parent.frame(),
                           call = rlang::caller_env()) {
  if (!is.null(data) && !is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame.",
                   class = "tbimagR_error_input", call = call)
  }
  out <- lapply(names, function(nm) {
    # `missing()` must run in the frame of the score function; the call is
    # built from a fixed argument name, never from user data.
    given <- !eval(call("missing", as.name(nm)), envir = env) &&
      !is.null(get(nm, envir = env))
    if (given) {
      get(nm, envir = env)
    } else if (!is.null(data) && nm %in% names(data)) {
      data[[nm]]
    } else {
      cli::cli_abort(
        paste(
          "{.arg {nm}} is missing",
          "(give it or a column {.field {nm}} in {.arg data})."
        ),
        class = "tbimagR_error_input", call = call
      )
    }
  })
  names(out) <- names
  out
}
