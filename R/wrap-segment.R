#' Segment TBI Lesions on Head CT with BLAST-CT
#'
#' Runs BLAST-CT (Monteiro et al. 2020), a deep-learning model trained on
#' CENTER-TBI head CT, on one non-contrast head CT. The output is a label
#' map in the space of the input with four classes:
#' 1 intraparenchymal haemorrhage (IPH), 2 extra-axial haemorrhage,
#' 3 perilesional oedema, 4 intraventricular haemorrhage (IVH). Use
#' [lesion_volumes()] with `labels = tbi_labels("blastct")` for the volume
#' of each class.
#'
#' BLAST-CT is a research tool and not intended for clinical use. Its
#' single-image command works in the fixed folder `/tmp/blast_ct`, so do
#' not run two BLAST-CT jobs at the same time on one machine. On a CPU one
#' image can take up to an hour.
#'
#' @param input Character. Path to the head CT (`.nii` or `.nii.gz`).
#' @param output Character. Path of the label map; must end in `.nii.gz`.
#'   Default: `<input>_blastct.nii.gz` in `output_dir`.
#' @param output_dir Character. Folder for the default output. Default: the
#'   folder of `input`.
#' @param device Character or integer. `"cpu"` or the index of a CUDA GPU.
#' @param ensemble Logical. Use the ensemble of models (more accurate,
#'   slower). Default `FALSE`.
#' @param overwrite Logical. Run again if the output exists? Default `FALSE`,
#'   so only outputs with matching complete run receipts are reused. Existing
#'   outputs without a receipt, changed inputs/parameters, or missing sidecars
#'   require a new output path or explicit `overwrite = TRUE`. Each successful
#'   run writes `<output>.tbimagr-run.rds` with command, tool identity,
#'   package version and input/output checksums.
#'   Replacement runs preserve the previous files until every requested
#'   artifact is produced; failed runs restore the prior files and receipt.
#'   Output locks prevent concurrent writers to the same artifacts.
#' @param verbose Logical. Print progress. Default `TRUE`.
#' @return Character. Path of the label map, or `NA` with a warning when
#'   BLAST-CT fails or writes no file.
#' @references Monteiro M, Newcombe VFJ, Mathieu F, et al. (2020).
#'   Multiclass semantic segmentation and quantification of traumatic brain
#'   injury lesions on head CT using deep learning: an algorithm development
#'   and multicentre validation study. *The Lancet Digital Health*
#'   2(6):e314--e322. \doi{10.1016/S2589-7500(20)30085-6}
#' @seealso [check_blastct()], [lesion_volumes()]
#' @export
#' @examples
#' \dontrun{
#' blastct_segment("head_ct.nii.gz", output_dir = "derivatives")
#' }
blastct_segment <- function(input, output = NULL, output_dir = NULL,
                            device = "cpu", ensemble = FALSE,
                            overwrite = FALSE, verbose = TRUE) {
  check_nifti_input(input)
  output <- default_output(input, output, output_dir, "_blastct.nii.gz")
  if (!grepl("\\.nii\\.gz$", output)) {
    cli::cli_abort("BLAST-CT writes {.file .nii.gz} only; change {.arg output}.",
                   class = "tbimagR_error_input")
  }

  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  args <- c("--input", input, "--output", output,
            "--device", as.character(device))
  if (isTRUE(ensemble)) {
    args <- c(args, "--ensemble")
  }
  request <- tool_request("blast-ct", args, input, NULL)
  if (reuse_output(output, overwrite, verbose, request)) {
    return(output)
  }
  transaction <- begin_tool_outputs(output, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("blast-ct", args, verbose = verbose)
  tool_result(res, output, "blast-ct", request, transaction)
}

#' Strip the Skull with SynthStrip
#'
#' Runs FreeSurfer's `mri_synthstrip` (Hoopes et al. 2022), which removes
#' non-brain tissue from MRI of any contrast and from CT.
#'
#' @inheritParams blastct_segment
#' @param input Character. Path to the image (`.nii` or `.nii.gz`).
#' @param output Character. Path of the skull-stripped image. Default:
#'   `<input>_brain.nii.gz` in `output_dir`.
#' @param mask Character. Path of the brain mask, or `NULL` (the default)
#'   for `<input>_brainmask.nii.gz` next to `output`. `NA` writes no mask.
#' @return Character. Path of the skull-stripped image (with attribute
#'   `mask`, the mask path), or `NA` with a warning on failure.
#' @references Hoopes A, Mora JS, Dalca AV, Fischl B, Hoffmann M (2022).
#'   SynthStrip: skull-stripping for any brain image. *NeuroImage*
#'   260:119474. \doi{10.1016/j.neuroimage.2022.119474}
#' @export
#' @examples
#' \dontrun{
#' synthstrip_brain("head_ct.nii.gz", output_dir = "derivatives")
#' }
synthstrip_brain <- function(input, output = NULL, mask = NULL,
                             output_dir = NULL, overwrite = FALSE,
                             verbose = TRUE) {
  check_nifti_input(input)
  output <- default_output(input, output, output_dir, "_brain.nii.gz")
  if (is.null(mask)) {
    mask <- file.path(dirname(output),
                      paste0(basename(nii_stem(input)), "_brainmask.nii.gz"))
  }
  expected <- if (is.na(mask)) output else c(output, mask)

  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  args <- c("-i", input, "-o", output)
  if (!is.na(mask)) {
    args <- c(args, "-m", mask)
  }
  request <- tool_request("mri_synthstrip", args, input, "FREESURFER_HOME")
  if (reuse_output(expected, overwrite, verbose, request)) {
    return(structure(output, mask = if (is.na(mask)) NA_character_ else mask))
  }
  transaction <- begin_tool_outputs(expected, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("mri_synthstrip", args, env_var = "FREESURFER_HOME",
                  verbose = verbose)
  expected <- if (is.na(mask)) output else c(output, mask)
  out <- tool_result(res, expected, "mri_synthstrip", request, transaction)
  if (is.na(out)) {
    return(out)
  }
  structure(out, mask = if (is.na(mask)) NA_character_ else mask)
}

#' Segment Brain Structures with SynthSeg
#'
#' Runs FreeSurfer's `mri_synthseg` (Billot et al. 2023), which segments
#' the brain on MRI of any contrast and resolution, and on CT. Use it for
#' ventricle and tissue volumes, for example on follow-up MRI after TBI.
#'
#' @inheritParams blastct_segment
#' @param input Character. Path to the image (`.nii` or `.nii.gz`).
#' @param output Character. Path of the label map. Default:
#'   `<input>_synthseg.nii.gz` in `output_dir`.
#' @param robust Logical. Use the robust model, recommended for clinical
#'   scans and CT. Default `TRUE`.
#' @param parc Logical. Also parcellate the cortex. Default `FALSE`.
#' @param volumes Logical. Write the volume table
#'   `<output>_volumes.csv`. Default `TRUE`.
#' @param threads Integer or `NULL`. Number of CPU threads.
#' @return Character. Path of the label map (with attribute `volumes`, the
#'   CSV path or `NA`), or `NA` with a warning on failure.
#' @references Billot B, Greve DN, Puonti O, et al. (2023). SynthSeg:
#'   segmentation of brain MRI scans of any contrast and resolution without
#'   retraining. *Medical Image Analysis* 86:102789.
#'   \doi{10.1016/j.media.2023.102789}
#' @export
#' @examples
#' \dontrun{
#' synthseg_parcellate("T1w.nii.gz", output_dir = "derivatives")
#' }
synthseg_parcellate <- function(input, output = NULL, output_dir = NULL,
                                robust = TRUE, parc = FALSE, volumes = TRUE,
                                threads = NULL, overwrite = FALSE,
                                verbose = TRUE) {
  check_nifti_input(input)
  output <- default_output(input, output, output_dir, "_synthseg.nii.gz")
  vol_csv <- if (isTRUE(volumes)) {
    paste0(nii_stem(output), "_volumes.csv")
  } else {
    NA_character_
  }
  expected <- if (is.na(vol_csv)) output else c(output, vol_csv)

  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  args <- c("--i", input, "--o", output)
  if (isTRUE(robust)) args <- c(args, "--robust")
  if (isTRUE(parc)) args <- c(args, "--parc")
  if (!is.na(vol_csv)) args <- c(args, "--vol", vol_csv)
  if (!is.null(threads)) args <- c(args, "--threads", as.integer(threads))
  request <- tool_request("mri_synthseg", args, input, "FREESURFER_HOME")
  if (reuse_output(expected, overwrite, verbose, request)) {
    return(structure(output, volumes = vol_csv))
  }
  transaction <- begin_tool_outputs(expected, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("mri_synthseg", args, env_var = "FREESURFER_HOME",
                  verbose = verbose)
  out <- tool_result(res, expected, "mri_synthseg", request, transaction)
  if (is.na(out)) {
    return(out)
  }
  structure(out, volumes = vol_csv)
}

#' Segment Intracerebral Haemorrhage and Brain Structures with
#' TotalSegmentator
#'
#' `totalseg_bleed()` runs the TotalSegmentator task `cerebral_bleed`, an
#' openly licensed (Apache-2.0) model for intracerebral haemorrhage on CT.
#' `totalseg_brain()` runs the task `brain_structures`, which segments CT
#' brain structures used for mass effect: ventricles, septum pellucidum,
#' subarachnoid space, brainstem, lobes and deep grey matter. That task
#' needs a TotalSegmentator licence, free for non-commercial (academic) use
#' and set once with `totalseg_set_license -l <number>`.
#'
#' @inheritParams blastct_segment
#' @param input Character. Path to the head CT (`.nii` or `.nii.gz`).
#' @param output_dir Character. Folder for the TotalSegmentator output.
#'   Default: `<input>_totalseg_<task>` next to the input.
#' @param device Character. `"cpu"`, `"gpu"` or `"gpu:X"`.
#' @param fast Logical. Use the faster low-resolution model where the task
#'   has one. Default `FALSE`.
#' @return `totalseg_bleed()`: path of `intracerebral_hemorrhage.nii.gz`.
#'   `totalseg_brain()`: path of the output folder, with attribute `files`
#'   (one mask per structure). `NA` with a warning on failure.
#' @references Wasserthal J, Breit HC, Meyer MT, et al. (2023).
#'   TotalSegmentator: robust segmentation of 104 anatomic structures in CT
#'   images. *Radiology: Artificial Intelligence* 5(5):e230024.
#'   \doi{10.1148/ryai.230024}
#' @export
#' @examples
#' \dontrun{
#' totalseg_bleed("head_ct.nii.gz", output_dir = "derivatives/bleed")
#' }
totalseg_bleed <- function(input, output_dir = NULL, device = "cpu",
                           overwrite = FALSE, verbose = TRUE) {
  check_nifti_input(input)
  output_dir <- output_dir %||%
    paste0(nii_stem(input), "_totalseg_cerebral_bleed")
  output <- file.path(output_dir, "intracerebral_hemorrhage.nii.gz")

  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  args <- c("-i", input, "-o", output_dir, "-ta", "cerebral_bleed",
            "--device", device)
  request <- tool_request("TotalSegmentator", args, input, NULL)
  if (reuse_output(output, overwrite, verbose, request)) {
    return(output)
  }
  transaction <- begin_tool_outputs(output, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("TotalSegmentator", args, verbose = verbose)
  tool_result(res, output, "TotalSegmentator", request, transaction)
}

#' @rdname totalseg_bleed
#' @export
totalseg_brain <- function(input, output_dir = NULL, device = "cpu",
                           fast = FALSE, overwrite = FALSE, verbose = TRUE) {
  check_nifti_input(input)
  output_dir <- output_dir %||%
    paste0(nii_stem(input), "_totalseg_brain_structures")
  marker <- file.path(output_dir, "ventricle.nii.gz")


  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  args <- c("-i", input, "-o", output_dir, "-ta", "brain_structures",
            "--device", device)
  if (isTRUE(fast)) args <- c(args, "--fast")
  expected <- c(marker, setdiff(list_nifti(output_dir), marker))
  request <- tool_request("TotalSegmentator", args, input, NULL)
  if (reuse_output(expected, overwrite, verbose, request)) {
    return(structure(output_dir, files = list_nifti(output_dir)))
  }
  if (!totalseg_licence_set()) {
    cli::cli_abort(
      c(
        "The TotalSegmentator task {.val brain_structures} needs a licence.",
        "i" = paste(
          "Academic licences are free: {.url",
          "https://backend.totalsegmentator.com/license-academic/}."
        ),
        "i" = "Then run {.code totalseg_set_license -l <number>}."
      ),
      class = "tbimagR_error_licence"
    )
  }
  transaction <- begin_tool_outputs(expected, request, discover = function() list_nifti(output_dir))
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("TotalSegmentator", args, verbose = verbose)
  out <- tool_result(res, unique(c(expected, list_nifti(output_dir))),
                     "TotalSegmentator", request, transaction)
  if (is.na(out)) {
    return(out)
  }
  structure(output_dir, files = list_nifti(output_dir))
}

list_nifti <- function(dir) {
  sort(list.files(dir, pattern = "\\.nii(\\.gz)?$", full.names = TRUE))
}

#' @rdname totalseg_bleed
#' @return `totalseg_brain_mask()`: path of `brain.nii.gz` (a whole-brain
#'   mask from the openly licensed `total` task, restricted to the brain
#'   with `--roi_subset brain`), or `NA` with a warning on failure. It is
#'   a learned alternative to [ct_brain_mask()]; unlike the latter it
#'   leaves out extra-axial collections and CSF spaces outside the brain.
#' @export
totalseg_brain_mask <- function(input, output_dir = NULL, device = "cpu",
                                overwrite = FALSE, verbose = TRUE) {
  check_nifti_input(input)
  output_dir <- output_dir %||% paste0(nii_stem(input), "_totalseg_brain")
  output <- file.path(output_dir, "brain.nii.gz")

  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  args <- c("-i", input, "-o", output_dir, "--roi_subset", "brain",
            "--device", device)
  request <- tool_request("TotalSegmentator", args, input, NULL)
  if (reuse_output(output, overwrite, verbose, request)) {
    return(output)
  }
  transaction <- begin_tool_outputs(output, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("TotalSegmentator", args, verbose = verbose)
  tool_result(res, output, "TotalSegmentator", request, transaction)
}
