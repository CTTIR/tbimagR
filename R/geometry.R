#' Midline Shift from Landmarks
#'
#' Computes the midline shift as the perpendicular distance of the septum
#' pellucidum from the ideal midline, on the axial slice at the level of
#' the foramen of Monro. The ideal midline is the line through the
#' anterior and posterior attachments of the falx cerebri (or the midpoints
#' of the inner table in front and behind). It is the same quantity as the
#' A/2 - B measurement of the Brain Trauma Foundation guidelines used in
#' CENTER-TBI (Meeuws et al. 2020); the NINDS TBI Common Data Elements
#' (Duhaime et al. 2010) record it in mm with its direction. A shift of more
#' than 5 mm counts in the Marshall and Rotterdam scores.
#'
#' Points are taken in world coordinates (mm, RAS) or in voxel indices of
#' `img`. The distance is measured in the axial (x-y) plane, so points
#' marked on slightly different slices do not distort it.
#'
#' @param anterior,posterior,septum Numeric vector of length 3 or a matrix
#'   with 3 columns (one row per measurement): the anterior and posterior
#'   midline points and the septum pellucidum.
#' @param img A `tbi_image` (or a NIfTI path). Needed when `space =
#'   "voxel"`.
#' @param space Character. `"world"` (mm, the default) or `"voxel"`
#'   (1-based voxel indices of `img`).
#' @return Numeric vector, the signed shift in mm: positive when the septum
#'   lies to the patient's right of the ideal midline, negative to the left.
#'   Use `abs()` for the Marshall and Rotterdam thresholds.
#' @references Duhaime AC, Gean AD, Haacke EM, et al. (2010). Common data
#'   elements in radiologic imaging of traumatic brain injury. *Archives of
#'   Physical Medicine and Rehabilitation* 91(11):1661--1666.
#'   \doi{10.1016/j.apmr.2010.07.238}
#'
#'   Meeuws S, Yue JK, Huijben JA, et al. (2020). Common data elements:
#'   critical assessment of harmonization between current multi-center
#'   traumatic brain injury studies. *Journal of Neurotrauma*
#'   37(11):1283--1290. \doi{10.1089/neu.2019.6867}
#' @seealso [midline_shift_from_landmarks()] for a landmark table.
#' @export
#' @examples
#' compute_midline_shift(anterior = c(0, 90, 10), posterior = c(0, -100, 10),
#'                       septum = c(-7, 5, 12))
compute_midline_shift <- function(anterior, posterior, septum, img = NULL,
                                  space = c("world", "voxel")) {
  space <- rlang::arg_match(space)
  a <- as_points(anterior)
  p <- as_points(posterior)
  s <- as_points(septum)
  n <- common_length(list(a[, 1], p[, 1], s[, 1]))
  check_lengths(list(anterior = a[, 1], posterior = p[, 1], septum = s[, 1]))
  if (space == "voxel") {
    if (is.null(img)) {
      cli::cli_abort("{.arg img} is needed for voxel coordinates.",
                     class = "tbimagR_error_input")
    }
    img <- resolve_image(img)
    a <- voxel_to_world(img, a)
    p <- voxel_to_world(img, p)
    s <- voxel_to_world(img, s)
  }
  rows <- function(m) m[rep_len(seq_len(nrow(m)), n), , drop = FALSE]
  a <- rows(a)
  p <- rows(p)
  s <- rows(s)
  ax <- a[, 1] - p[, 1]
  ay <- a[, 2] - p[, 2]
  len <- sqrt(ax^2 + ay^2)
  out <- ((s[, 1] - p[, 1]) * ay - (s[, 2] - p[, 2]) * ax) / len
  out[!is.na(len) & len == 0] <- NA_real_
  unname(out)
}

#' Landmarks Table
#'
#' `landmarks_template()` returns an empty landmark table with the columns
#' `tbimagR` expects. `midline_shift_from_landmarks()` computes the midline
#' shift for every patient and session in such a table.
#'
#' Landmark names for the midline shift: `"midline_anterior"`,
#' `"midline_posterior"` and `"septum_pellucidum"`. Coordinates are in
#' `space` `"world"` (mm) or `"voxel"`; voxel coordinates need the images,
#' given as a named list of `tbi_image`s or paths, named
#' `"<pat_id>/<session>"`.
#'
#' @param landmarks Data frame with columns `pat_id`, `session`,
#'   `landmark`, `x`, `y`, `z` and `space`.
#' @param images Named list of images for voxel coordinates, or `NULL`.
#' @return `landmarks_template()`: an empty tibble.
#'   `midline_shift_from_landmarks()`: tibble with `pat_id`, `session` and
#'   `midline_shift_mm` (signed, see [compute_midline_shift()]).
#' @export
#' @examples
#' lm <- tibble::tribble(
#'   ~pat_id, ~session, ~landmark, ~x, ~y, ~z, ~space,
#'   "TBI001", "ses-01", "midline_anterior", 0, 90, 10, "world",
#'   "TBI001", "ses-01", "midline_posterior", 0, -100, 10, "world",
#'   "TBI001", "ses-01", "septum_pellucidum", -7, 5, 12, "world"
#' )
#' midline_shift_from_landmarks(lm)
landmarks_template <- function() {
  tibble::tibble(
    pat_id = character(), session = character(), landmark = character(),
    x = numeric(), y = numeric(), z = numeric(), space = character()
  )
}

#' @rdname landmarks_template
#' @export
midline_shift_from_landmarks <- function(landmarks, images = NULL) {
  needed <- c("pat_id", "session", "landmark", "x", "y", "z")
  missing <- setdiff(needed, names(landmarks))
  if (length(missing) > 0) {
    cli::cli_abort("{.arg landmarks} lacks columns {.field {missing}}.",
                   class = "tbimagR_error_input")
  }
  lm <- tibble::as_tibble(landmarks)
  if (!"space" %in% names(lm)) lm$space <- "world"
  keys <- unique(lm[c("pat_id", "session")])
  shift <- vapply(seq_len(nrow(keys)), function(i) {
    sub <- lm[lm$pat_id == keys$pat_id[i] & lm$session == keys$session[i], ]
    pt <- function(name) {
      row <- sub[sub$landmark == name, ]
      if (nrow(row) != 1L) {
        return(NULL)
      }
      c(row$x, row$y, row$z)
    }
    a <- pt("midline_anterior")
    p <- pt("midline_posterior")
    s <- pt("septum_pellucidum")
    if (is.null(a) || is.null(p) || is.null(s)) {
      return(NA_real_)
    }
    space <- unique(sub$space)
    if (length(space) != 1L || !space %in% c("world", "voxel")) {
      cli::cli_abort(
        "Landmarks of {keys$pat_id[i]}/{keys$session[i]} mix or lack {.field space}.",
        class = "tbimagR_error_input"
      )
    }
    img <- NULL
    if (space == "voxel") {
      key <- paste0(keys$pat_id[i], "/", keys$session[i])
      img <- images[[key]]
      if (is.null(img)) {
        cli::cli_abort("No image {.val {key}} in {.arg images}.",
                       class = "tbimagR_error_input")
      }
    }
    compute_midline_shift(a, p, s, img = img, space = space)
  }, numeric(1))
  tibble::tibble(pat_id = keys$pat_id, session = keys$session,
                 midline_shift_mm = shift)
}

#' Ventricular Indices
#'
#' Linear indices of ventricular size, used to screen for post-traumatic
#' ventriculomegaly and hydrocephalus.
#'
#' - **Evans index**: maximal width of the frontal horns divided by the
#'   maximal internal diameter of the skull on the same axial slice (Evans
#'   1942). Values above 0.3 are usually taken as ventriculomegaly.
#' - **Bicaudate index**: minimal distance between the caudate nuclei
#'   divided by the distance between the outer tables of the skull at the
#'   same level (Barr et al. 1978). Interpret it with age-specific
#'   reference values.
#'
#' @param frontal_horn_mm Numeric. Maximal width of the frontal horns (mm).
#' @param inner_skull_mm Numeric. Maximal internal skull diameter (mm).
#' @param intercaudate_mm Numeric. Minimal intercaudate distance (mm).
#' @param width_mm Numeric. Distance between the outer tables of the skull
#'   at that level (mm).
#' @return Numeric vector of ratios (`NA` where the denominator is not
#'   positive).
#' @references Barr AN, Heinze WJ, Dobben GD, Valvassori GE, Sugar O
#'   (1978). Bicaudate index in computerized tomography of Huntington
#'   disease and cerebral atrophy. *Neurology* 28(11):1196.
#'   \doi{10.1212/WNL.28.11.1196}
#'
#'   Evans WA (1942). An encephalographic ratio for estimating
#'   ventricular enlargement and cerebral atrophy. *Archives of Neurology
#'   and Psychiatry* 47(6):931--937.
#'   \doi{10.1001/archneurpsyc.1942.02290060069004}
#' @export
#' @examples
#' compute_evans_index(frontal_horn_mm = 38, inner_skull_mm = 125)
#' compute_bicaudate_index(intercaudate_mm = 15, width_mm = 120)
compute_evans_index <- function(frontal_horn_mm, inner_skull_mm) {
  check_metric_inputs(frontal_horn_mm = frontal_horn_mm,
                      inner_skull_mm = inner_skull_mm)
  ratio_or_na(frontal_horn_mm, inner_skull_mm)
}

#' @rdname compute_evans_index
#' @export
compute_bicaudate_index <- function(intercaudate_mm, width_mm) {
  check_metric_inputs(intercaudate_mm = intercaudate_mm, width_mm = width_mm)
  ratio_or_na(intercaudate_mm, width_mm)
}

ratio_or_na <- function(num, den) {
  out <- as.double(num / den)
  out[rep_len(!is.na(den) & den <= 0, length(out))] <- NA_real_
  out
}
