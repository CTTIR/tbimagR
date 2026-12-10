#' Map tbimagR Columns to TBI Common Data Element Concepts
#'
#' The NINDS Common Data Elements (CDEs) for TBI neuroimaging define the
#' pathoanatomic findings and measurements that studies should record
#' (Duhaime et al. 2010; Haacke et al. 2010). This table maps the column
#' names `tbimagR` uses in reader tables and results to those concepts, so
#' that data can be renamed or checked against a study's CDE case report
#' form.
#'
#' The CDE element identifiers and variable names change between NINDS
#' releases and are not included: take them from the current release at
#' <https://www.commondataelements.ninds.nih.gov> (column `cde_id` is
#' provided empty for that purpose).
#'
#' @return Tibble with `name` (the `tbimagR` column), `cde_concept`,
#'   `unit`, `cde_source` and `cde_id` (empty).
#' @references Duhaime AC, Gean AD, Haacke EM, et al. (2010). Common data
#'   elements in radiologic imaging of traumatic brain injury. *Archives of
#'   Physical Medicine and Rehabilitation* 91(11):1661--1666.
#'   \doi{10.1016/j.apmr.2010.07.238}
#'
#'   Haacke EM, Duhaime AC, Gean AD, et al. (2010). Common data elements in
#'   radiologic imaging of traumatic brain injury. *Journal of Magnetic
#'   Resonance Imaging* 32(3):516--543. \doi{10.1002/jmri.22259}
#' @export
#' @examples
#' cde_dictionary()
cde_dictionary <- function() {
  tibble::tribble(
    ~name, ~cde_concept, ~unit,
    "edh", "Epidural hematoma", "present/absent",
    "sdh", "Subdural hematoma (acute)", "present/absent",
    "ich", "Contusion / intracerebral hematoma", "present/absent",
    "ivh", "Intraventricular hemorrhage", "present/absent",
    "tsah", "Traumatic subarachnoid hemorrhage", "present/absent",
    "dai", "Traumatic axonal injury", "present/absent",
    "cisterns", "Cisternal compression", "present/compressed/absent",
    "midline_shift_mm", "Midline shift (supratentorial)", "mm",
    "mass_ml", "Volume of the largest mass lesion", "mL",
    "evacuated", "Surgical evacuation of a mass lesion", "yes/no",
    "bilateral_sdh", "Subdural hematoma, bilateral", "yes/no",
    "convexity_sah_mm", "Traumatic subarachnoid hemorrhage, convexity thickness", "mm",
    "basal_sah_mm", "Traumatic subarachnoid hemorrhage, basal cistern thickness", "mm",
    "volume_ml", "Lesion volume", "mL"
  ) |>
    dplyr::mutate(
      cde_source = "Duhaime et al. 2010",
      cde_id = NA_character_
    )
}
