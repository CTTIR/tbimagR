#' Example Head CT Phantoms
#'
#' `tbimagR` ships four synthetic head CTs for teaching and examples. Each
#' is a real elderly head CT atlas (the CC0 MIPLAB NCCT atlas of Rajashekar
#' et al. 2020) with synthetic skull, scalp and lesions of known size, on a
#' 2 x 2 x 4 mm grid. No patient data is included.
#'
#' | Name | Findings | Marshall class |
#' |---|---|---|
#' | `ct_marshall2` | right frontal contusion with oedema; no shift | II |
#' | `ct_marshall4` | left acute subdural haematoma under 25 mL; 7 mm midline shift | IV |
#' | `ct_marshall6` | right epidural haematoma over 25 mL; intraventricular blood; 6 mm shift | VI |
#' | `ct_marshall2_followup` | follow-up of `ct_marshall2`: the contusion has grown, the head lies differently | II |
#'
#' The follow-up phantom is for registration and progression exercises: its
#' head was moved by a known rigid transform (`tbi_example_truth("movement")`),
#' so [register_longitudinal()] has to undo that movement before the masks
#' can be compared voxel by voxel.
#'
#' `tbi_example_truth()` gives the ground truth: lesion volumes, landmarks,
#' a reader table as a radiologist would fill it in, and the expected
#' scores. The scripts that build the phantoms are in the package source
#' (`data-raw/make_ct_phantom.R`).
#'
#' @param name Character. Phantom name: `"ct_marshall2"`,
#'   `"ct_marshall2_followup"`, `"ct_marshall4"` or `"ct_marshall6"`.
#' @param what Character. `"image"` (the CT in HU) or `"mask"` (the lesion
#'   label map, see [tbi_labels()]).
#' @param table Character. `"volumes"`, `"landmarks"`, `"reader"`,
#'   `"scores"` or `"movement"` (the head movement of the follow-up
#'   phantom).
#' @return `tbi_example()`: path to a NIfTI file. `tbi_example_truth()`: a
#'   tibble.
#' @references Rajashekar D, Wilms M, MacDonald ME, et al. (2020).
#'   High-resolution T2-FLAIR and non-contrast CT brain atlas of the
#'   elderly. *Scientific Data* 7:56. \doi{10.1038/s41597-020-0379-9}
#' @export
#' @examples
#' ct <- tbi_example("ct_marshall6")
#' read_image(ct)
#' tbi_example_truth("reader")
#' tbi_example_truth("scores")
tbi_example <- function(name = c("ct_marshall2", "ct_marshall2_followup",
                                 "ct_marshall4", "ct_marshall6"),
                        what = c("image", "mask")) {
  name <- rlang::arg_match(name)
  what <- rlang::arg_match(what)
  file <- paste0(name, if (what == "mask") "_mask", ".nii.gz")
  system.file("extdata", "phantom", file, package = "tbimagR",
              mustWork = TRUE)
}

#' @rdname tbi_example
#' @export
tbi_example_truth <- function(table = c("volumes", "landmarks", "reader",
                                        "scores", "movement")) {
  table <- rlang::arg_match(table)
  file <- system.file("extdata", "phantom", paste0("truth_", table, ".csv"),
                      package = "tbimagR", mustWork = TRUE)
  readr::read_csv(file, show_col_types = FALSE)
}
