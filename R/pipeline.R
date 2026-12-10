#' Plan the TBI Analysis Pipeline
#'
#' Checks a project created with [tbi_create_project()] and returns the plan
#' of processing steps, each with the function that performs it:
#' 1. DICOM metadata extraction ([extract_dicom_metadata()])
#' 2. Anonymisation, if requested ([anonymize_dicom()])
#' 3. DICOM to NIfTI conversion ([convert_batch()])
#' 4. Imaging registry with time since trauma and phase
#'    ([create_registry()], [validate_registry()])
#' 5. Skull stripping ([synthstrip_brain()])
#' 6. CT lesion segmentation ([blastct_segment()] or [totalseg_bleed()]),
#'    followed by a visual check of every mask ([plot_slice()], QC log)
#' 7. Lesion volumes ([lesion_volumes()], [abc2_from_mask()])
#' 8. Reader scores and landmarks ([score_all()],
#'    [midline_shift_from_landmarks()])
#' 9. Merge and export ([export_bids_derivatives()], [save_table()])
#'
#' `tbi_run_pipeline()` is a planner, not a runner. It does not call any
#' external tool, does not read or write images, and does not look at which
#' outputs exist: every requested step is reported as `"pending"` (step 2
#' as `"skipped"` unless `anonymize = TRUE`). Run the function named in each
#' row to perform the step, and use [tbi_pipeline_status()] to see which
#' outputs exist.
#'
#' @param project_dir Character. Path to the project root.
#' @param steps Integer vector. Which steps (1--9) to include. Default
#'   `1:9`. Other values are skipped with a warning.
#' @param anonymize Logical. Include the anonymisation step. Default
#'   `FALSE`.
#' @param verbose Logical. Print the plan. Default `TRUE`.
#' @return Tibble with one row per requested step: `step`, `name`,
#'   `status` (`"pending"` or `"skipped"`) and `message` (the function to
#'   run, or the reason for skipping).
#' @export
#' @examples
#' proj <- file.path(tempdir(), "pipeline-study")
#' tbi_create_project(proj, open = FALSE)
#' tbi_run_pipeline(proj, steps = 1:4)
#' unlink(proj, recursive = TRUE)
tbi_run_pipeline <- function(project_dir, steps = 1:9, anonymize = FALSE,
                             verbose = TRUE) {
  rlang::check_required(project_dir)
  if (!dir.exists(project_dir)) {
    cli::cli_abort("Project directory not found: {.path {project_dir}}",
                   class = "tbimagR_error_input")
  }
  config_file <- file.path(project_dir, "code", "00-config.R")
  if (!file.exists(config_file)) {
    cli::cli_abort(c(
      "Config file not found: {.path {config_file}}.",
      "i" = "Did you create this project with {.fn tbi_create_project}?"
    ), class = "tbimagR_error_input")
  }

  plan <- pipeline_steps()
  out <- list()
  for (s in steps) {
    if (!s %in% plan$step) {
      cli::cli_warn("Skipping invalid step: {s}",
                    class = "tbimagR_warning_input")
      next
    }
    row <- plan[plan$step == s, ]
    if (s == 2 && !anonymize) {
      if (verbose) {
        cli::cli_inform("Step 2 (Anonymisation): skipped (anonymize = FALSE)")
      }
      out[[length(out) + 1L]] <- tibble::tibble(
        step = 2L, name = row$name, status = "skipped",
        message = "anonymize = FALSE"
      )
      next
    }
    if (verbose) {
      cli::cli_h2("Step {s}: {row$name}")
      cli::cli_alert_info("Run {.code {row$fun}} for this step.")
      if (s == 6) {
        cli::cli_alert_warning(
          "QC PAUSE: look at every lesion mask before steps 7-9."
        )
      }
    }
    out[[length(out) + 1L]] <- tibble::tibble(
      step = as.integer(s), name = row$name, status = "pending",
      message = paste("run", row$fun)
    )
  }
  res <- if (length(out)) dplyr::bind_rows(out) else
    tibble::tibble(step = integer(), name = character(), status = character(),
                   message = character())
  if (verbose) {
    cli::cli_h2("Pipeline Summary")
    cli::cli_inform("{sum(res$status == 'pending')} pending, {sum(res$status == 'skipped')} skipped")
  }
  res
}

#' @rdname tbi_run_pipeline
#' @export
tbi_plan_pipeline <- function(project_dir, steps = 1:9, anonymize = FALSE,
                              verbose = TRUE) {
  tbi_run_pipeline(project_dir, steps, anonymize, verbose)
}

pipeline_steps <- function() {
  tibble::tibble(
    step = 1:9,
    name = c(
      "DICOM metadata extraction", "Anonymisation",
      "DICOM to NIfTI conversion", "Imaging registry", "Skull stripping",
      "CT lesion segmentation", "Lesion volumes",
      "Reader scores and landmarks", "Merge and export"
    ),
    fun = c(
      "extract_dicom_metadata()", "anonymize_dicom()", "convert_batch()",
      "create_registry() and validate_registry()", "synthstrip_brain()",
      "blastct_segment() or totalseg_bleed()",
      "lesion_volumes() and abc2_from_mask()",
      "score_all() and midline_shift_from_landmarks()",
      "export_bids_derivatives() and save_table()"
    )
  )
}

#' Get Pipeline Status
#'
#' Scans `data/nifti/<pat_id>/<session>/` of the project and reports which
#' outputs exist for each patient and session:
#' * `converted`: any `.nii` or `.nii.gz` file;
#' * `brain`: a skull-stripped image, `*_brain.nii(.gz)`;
#' * `lesion_seg`: a lesion mask from BLAST-CT (`*_blastct.nii.gz`),
#'   TotalSegmentator (a `*_totalseg_*` folder) or a manual mask
#'   (`*_lesion.nii(.gz)` or `*_dseg.nii(.gz)`);
#' * `qc_done`: a `qc/` folder in the session folder;
#' * `volumes`: a `.csv` file.
#'
#' @param project_dir Character. Path to the project root.
#' @return Tibble with one row per session: `pat_id`, `session`,
#'   `converted`, `brain`, `lesion_seg`, `qc_done` and `volumes` (zero rows
#'   if no session folder exists).
#' @export
#' @examples
#' proj <- file.path(tempdir(), "status-study")
#' tbi_create_project(proj, open = FALSE)
#' tbi_pipeline_status(proj)
#' unlink(proj, recursive = TRUE)
tbi_pipeline_status <- function(project_dir) {
  rlang::check_required(project_dir)
  if (!dir.exists(project_dir)) {
    cli::cli_abort("Project directory not found: {.path {project_dir}}",
                   class = "tbimagR_error_input")
  }
  nifti_root <- file.path(project_dir, "data", "nifti")
  if (!dir.exists(nifti_root)) {
    cli::cli_inform("No NIfTI directory found. Pipeline has not been started.")
    return(empty_pipeline_status())
  }
  results <- list()
  for (pid in list.dirs(nifti_root, recursive = FALSE, full.names = FALSE)) {
    for (ses in list.dirs(file.path(nifti_root, pid), recursive = FALSE,
                          full.names = FALSE)) {
      ses_dir <- file.path(nifti_root, pid, ses)
      files <- list.files(ses_dir)
      nii <- grep("\\.nii(\\.gz)?$", files, value = TRUE)
      results[[length(results) + 1L]] <- tibble::tibble(
        pat_id = pid,
        session = ses,
        converted = length(nii) > 0,
        brain = any(grepl("_brain\\.nii(\\.gz)?$", nii)),
        lesion_seg = any(grepl("(_blastct|_lesion|_dseg)\\.nii(\\.gz)?$", nii)) ||
          any(dir.exists(file.path(ses_dir, grep("_totalseg_", files,
                                                 value = TRUE)))),
        qc_done = dir.exists(file.path(ses_dir, "qc")),
        volumes = any(grepl("\\.csv$", files))
      )
    }
  }
  if (length(results) == 0L) {
    return(empty_pipeline_status())
  }
  dplyr::bind_rows(results)
}

empty_pipeline_status <- function() {
  tibble::tibble(
    pat_id = character(), session = character(), converted = logical(),
    brain = logical(), lesion_seg = logical(), qc_done = logical(),
    volumes = logical()
  )
}
