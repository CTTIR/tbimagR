#' Registration with External Tools: SynthMorph, ANTs and ANTsPy
#'
#' Low-level wrappers for registration engines outside R. They are optional:
#' [register_images()] works without any of them with its default engine
#' (NiftyReg in R). Each wrapper writes its files into `output_dir` and
#' returns the path of the registered image with the transform as
#' attribute `transform`, or `NA` with a warning when the tool fails.
#'
#' - `synthmorph_register()`: FreeSurfer `mri_synthmorph register`
#'   (Hoffmann et al. 2022). Models `"rigid"`, `"affine"`, `"deform"` and
#'   `"joint"` (affine + deformable). Linear transforms are written as
#'   `.lta`, deformable ones as `.nii.gz`. The developers demonstrate CT by
#'   clipping the HU scale; check the result visually.
#' - `ants_register()`: `antsRegistrationSyNQuick.sh` from ANTs (Avants et
#'   al. 2008). Types `"r"` rigid, `"a"` rigid + affine, `"s"` rigid +
#'   affine + SyN.
#' - `antspy_register()`: the same algorithms from Python with ANTsPy
#'   (`pip install antspyx`), run as a subprocess with the script shipped in
#'   `inst/python/`. Python is never needed by tbimagR itself.
#' - `synthmorph_apply()`, `ants_apply()` and `antspy_apply()` apply saved
#'   transforms to further images, with nearest-neighbour (label)
#'   interpolation for masks.
#'
#' @param moving,fixed Character. Paths of the moving and fixed images
#'   (`.nii` or `.nii.gz`).
#' @param output_dir Character. Folder for the outputs. Default: the folder
#'   of `moving`.
#' @param type Character. Transform type, see Details.
#' @param threads Integer or `NULL`. Number of threads.
#' @param gpu Logical. Use the GPU (SynthMorph only). Default `FALSE`.
#' @param python Character. Python executable for ANTsPy. Default: the
#'   `PYTHON_BIN` environment variable or `"python3"`.
#' @param overwrite Logical. Run again if the output exists. Default
#'   `FALSE`: reuse requires the complete output set and a matching
#'   `<output>.tbimagr-run.rds` receipt. Outputs from older versions without
#'   receipts need a new output directory or explicit `overwrite = TRUE`.
#'   Replacement runs preserve and restore previous outputs on failure;
#'   requested transforms must be produced by the current run. Output locks
#'   prevent concurrent writes to the same artifacts.
#' @param verbose Logical. Show the command. Default `TRUE`.
#' @return The `*_register()` functions: path of the registered image with
#'   attribute `transform` (path or paths of the transform files), or `NA`.
#'   The `*_apply()` functions: path of the output image, or `NA`.
#' @references Hoffmann M, Billot B, Greve DN, et al. (2022). SynthMorph:
#'   learning contrast-invariant registration without acquired images.
#'   *IEEE Transactions on Medical Imaging* 41(3):543--558.
#'   \doi{10.1109/TMI.2021.3116879}
#'
#'   Avants BB, Epstein CL, Grossman M, Gee JC (2008). Symmetric
#'   diffeomorphic image registration with cross-correlation: evaluating
#'   automated labeling of elderly and neurodegenerative brain. *Medical
#'   Image Analysis* 12(1):26--41. \doi{10.1016/j.media.2007.06.004}
#' @seealso [register_images()], [check_registration_tools()]
#' @name registration_tools
#' @examples
#' # These wrappers need the tools; tbi_tools() shows what is installed.
#' check_registration_tools(verbose = FALSE)
NULL

#' @rdname registration_tools
#' @export
synthmorph_register <- function(moving, fixed, output_dir = NULL,
                                type = c("rigid", "affine", "deform", "joint"),
                                threads = NULL, gpu = FALSE,
                                overwrite = FALSE, verbose = TRUE) {
  type <- rlang::arg_match(type)
  check_nifti_input(moving)
  check_nifti_input(fixed)
  output <- default_output(moving, NULL, output_dir, "_synthmorph.nii.gz")
  ext <- if (type %in% c("rigid", "affine")) ".lta" else "_warp.nii.gz"
  transform <- paste0(nii_stem(output), ext)

  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  args <- c("register", "-m", type, "-o", output, "-t", transform)
  if (!is.null(threads)) args <- c(args, "-j", as.character(threads))
  if (isTRUE(gpu)) args <- c(args, "-g")
  args <- c(args, moving, fixed)
  request <- tool_request("mri_synthmorph", args, c(moving, fixed), "FREESURFER_HOME")
  if (reuse_output(c(output, transform), overwrite, verbose, request)) {
    return(structure(output, transform = transform))
  }
  transaction <- begin_tool_outputs(c(output, transform), request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("mri_synthmorph", args, env_var = "FREESURFER_HOME",
                  verbose = verbose)
  out <- tool_result(res, c(output, transform), "mri_synthmorph", request, transaction)
  if (is.na(out[1])) return(NA_character_)
  structure(output, transform = transform)
}

#' @rdname registration_tools
#' @param transform Character. Transform file(s) from a `*_register()`
#'   call.
#' @param image Character. Path of the image to transform.
#' @param output Character. Path of the transformed image.
#' @param interpolation Character. `"linear"` for images, `"nearest"` (or
#'   `"label"`) for masks and label maps.
#' @export
synthmorph_apply <- function(transform, image, output,
                             interpolation = c("linear", "nearest"),
                             verbose = TRUE) {
  interpolation <- rlang::arg_match(interpolation)
  check_nifti_input(image)
  args <- c("apply", "-m", interpolation, transform, image, output)
  request <- tool_request("mri_synthmorph", args, c(image, transform), "FREESURFER_HOME")
  reuse_output(output, overwrite = TRUE, verbose = FALSE, request = request)
  transaction <- begin_tool_outputs(output, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("mri_synthmorph", args, env_var = "FREESURFER_HOME",
                  verbose = verbose)
  tool_result(res, output, "mri_synthmorph", request, transaction)
}

#' @rdname registration_tools
#' @export
ants_register <- function(moving, fixed, output_dir = NULL,
                          type = c("r", "a", "s"), threads = NULL,
                          overwrite = FALSE, verbose = TRUE) {
  type <- rlang::arg_match(type)
  check_nifti_input(moving)
  check_nifti_input(fixed)
  prefix <- paste0(nii_stem(default_output(moving, NULL, output_dir, ".nii")),
                   "_ants_")
  output <- paste0(prefix, "Warped.nii.gz")
  transform <- ants_transform_files(prefix, type)

  dir.create(dirname(prefix), recursive = TRUE, showWarnings = FALSE)
  args <- c("-d", "3", "-f", fixed, "-m", moving, "-o", prefix, "-t", type)
  if (!is.null(threads)) args <- c(args, "-n", as.character(threads))
  request <- tool_request("antsRegistrationSyNQuick.sh", args, c(moving, fixed), "ANTSPATH")
  if (reuse_output(c(output, transform), overwrite, verbose, request)) {
    return(structure(output, transform = transform))
  }
  transaction <- begin_tool_outputs(c(output, transform), request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("antsRegistrationSyNQuick.sh", args, env_var = "ANTSPATH",
                  verbose = verbose)
  out <- tool_result(res, c(output, transform), "antsRegistrationSyNQuick.sh", request, transaction)
  if (is.na(out[1])) return(NA_character_)
  structure(output, transform = transform)
}

#' @rdname registration_tools
#' @param reference Character. Image that defines the output grid (the
#'   fixed image of the registration).
#' @export
ants_apply <- function(image, reference, transform, output,
                       interpolation = c("linear", "label"),
                       verbose = TRUE) {
  interpolation <- rlang::arg_match(interpolation)
  check_nifti_input(image)
  method <- if (interpolation == "label") "GenericLabel" else "Linear"
  # The warp comes before the affine (applied right to left).
  ts <- c(transform[grepl("Warp\\.nii", transform)],
          transform[grepl("GenericAffine\\.mat$", transform)])
  args <- c("-d", "3", "-i", image, "-r", reference, "-o", output,
            "-n", method, as.vector(rbind("-t", ts)))
  request <- tool_request("antsApplyTransforms", args, c(image, reference, transform), "ANTSPATH")
  reuse_output(output, overwrite = TRUE, verbose = FALSE, request = request)
  transaction <- begin_tool_outputs(output, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool("antsApplyTransforms", args, env_var = "ANTSPATH",
                  verbose = verbose)
  tool_result(res, output, "antsApplyTransforms", request, transaction)
}

#' @rdname registration_tools
#' @export
antspy_register <- function(moving, fixed, output_dir = NULL,
                            type = c("Rigid", "Affine", "SyN"),
                            python = Sys.getenv("PYTHON_BIN", "python3"),
                            overwrite = FALSE, verbose = TRUE) {
  type <- rlang::arg_match(type)
  check_nifti_input(moving)
  check_nifti_input(fixed)
  output <- default_output(moving, NULL, output_dir, "_antspy.nii.gz")
  prefix <- paste0(nii_stem(output), "_")
  manifest <- paste0(prefix, "transforms.txt")

  dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
  script <- python_script("register_antspy.py")
  args <- c("-I", script, "--fixed", fixed, "--moving", moving,
            "--type", type, "--output", output, "--prefix", prefix)
  request <- tool_request(python, args, c(moving, fixed, script), NULL)
  expected <- c(output, manifest,
                if (file.exists(manifest)) readLines(manifest, warn = FALSE))
  if (reuse_output(expected, overwrite, verbose, request)) {
    return(structure(output, transform = readLines(manifest, warn = FALSE)))
  }
  transaction <- begin_tool_outputs(expected, request, discover = function() {
    files <- list.files(dirname(output), full.names = TRUE)
    files[!dir.exists(files) & startsWith(basename(files), basename(prefix))]
  })
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool(python, args, verbose = verbose)
  transforms <- if (file.exists(manifest)) readLines(manifest, warn = FALSE) else character()
  expected <- c(output, manifest, transforms)
  if (identical(res$exit_code, 0L) && !length(transforms)) {
    cli::cli_warn("ANTsPy did not list any transform files.", class = "tbimagR_warning_tool")
    return(NA_character_)
  }
  out <- tool_result(res, expected, python, request, transaction)
  if (is.na(out[1])) return(NA_character_)
  structure(output, transform = readLines(manifest))
}

#' @rdname registration_tools
#' @export
antspy_apply <- function(image, reference, transform, output,
                         interpolation = c("linear", "label"),
                         python = Sys.getenv("PYTHON_BIN", "python3"),
                         verbose = TRUE) {
  interpolation <- rlang::arg_match(interpolation)
  check_nifti_input(image)
  script <- python_script("apply_antspy.py")
  args <- c("-I", script, "--image", image, "--reference", reference,
            "--output", output,
            "--interpolation",
            if (interpolation == "label") "genericLabel" else "linear",
            "--transforms", transform)
  request <- tool_request(python, args, c(image, reference, transform, script), NULL)
  reuse_output(output, overwrite = TRUE, verbose = FALSE, request = request)
  transaction <- begin_tool_outputs(output, request)
  on.exit(finish_tool_outputs(transaction), add = TRUE)
  res <- run_tool(python, args, verbose = verbose)
  tool_result(res, output, python, request, transaction)
}

#' Check the Optional Registration Tools
#'
#' Reports which registration engines are installed. NiftyReg (the
#' 'RNiftyReg' R package) is the default engine of [register_images()];
#' the others are optional.
#'
#' @param python Character. Python executable for ANTsPy.
#' @param verbose Logical. Print the result. Default `TRUE`.
#' @return Tibble with `engine`, `available`, `kind` (R package, command
#'   line, Python) and `install` (how to get it).
#' @export
#' @examples
#' check_registration_tools(verbose = FALSE)
check_registration_tools <- function(python = Sys.getenv("PYTHON_BIN",
                                                         "python3"),
                                     verbose = TRUE) {
  out <- tibble::tibble(
    engine = c("niftyreg", "synthmorph", "ants", "antspy"),
    available = c(
      requireNamespace("RNiftyReg", quietly = TRUE),
      nzchar(find_tool("mri_synthmorph", "FREESURFER_HOME")),
      nzchar(find_tool("antsRegistrationSyNQuick.sh", "ANTSPATH")) &&
        nzchar(find_tool("antsApplyTransforms", "ANTSPATH")),
      python_has_module(python, "ants")
    ),
    kind = c("R package", "command line", "command line", "Python"),
    install = c(
      'install.packages("RNiftyReg")',
      "FreeSurfer >= 7.4 <https://surfer.nmr.mgh.harvard.edu>",
      "ANTs <https://github.com/ANTsX/ANTs>",
      "pip install antspyx <https://github.com/ANTsX/ANTsPy>"
    )
  )
  if (verbose) {
    for (i in seq_len(nrow(out))) {
      if (out$available[i]) {
        cli::cli_alert_success("{out$engine[i]} ({out$kind[i]})")
      } else {
        cli::cli_alert_danger("{out$engine[i]} ({out$kind[i]}): {out$install[i]}")
      }
    }
  }
  invisible(out)
}

ants_transform_files <- function(prefix, type) {
  aff <- paste0(prefix, "0GenericAffine.mat")
  if (type == "s") c(paste0(prefix, "1Warp.nii.gz"), aff) else aff
}

python_script <- function(name) {
  system.file("python", name, package = "tbimagR", mustWork = TRUE)
}

# TRUE if `python` can import `module`. Never errors.
python_has_module <- function(python, module) {
  exe <- unname(Sys.which(python))
  if (!nzchar(exe)) return(FALSE)
  res <- suppressWarnings(tryCatch(
    system2(exe, c("-I", "-c", shQuote(paste("import", module))),
            stdout = FALSE, stderr = FALSE),
    error = function(e) 1L
  ))
  identical(as.integer(res), 0L)
}
