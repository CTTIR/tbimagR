#' Check Whether the External Tools Are Installed
#'
#' Each `check_*()` function looks for one tool and reports whether it is
#' available, its version and its path. `tbi_tools()` checks all of them at
#' once. None of the tools is needed for the metrics, scores, registry, QC
#' and plotting functions.
#'
#' | Function | Tool | Used by |
#' |---|---|---|
#' | `check_blastct()` | `blast-ct` (Monteiro et al. 2020) | [blastct_segment()] |
#' | `check_synthseg()` | FreeSurfer `mri_synthseg`, `mri_synthstrip` | [synthseg_parcellate()], [synthstrip_brain()] |
#' | `check_totalseg()` | `TotalSegmentator` | [totalseg_bleed()], [totalseg_brain()] |
#' | `check_dcm2niix()` | `dcm2niix` | [convert_dcm2niix()] |
#' | `check_pydicom()` | Python 3 with 'pydicom' | [extract_dicom_metadata()], [anonymize_dicom()] |
#'
#' FreeSurfer tools are also found in `$FREESURFER_HOME/bin`.
#'
#' @param verbose Logical. Print a status message. Default `TRUE`.
#' @param python Character. Python executable. Default: the `PYTHON_BIN`
#'   environment variable or `"python3"`.
#' @return Named list with `available` (logical), `version` (character or
#'   `NA`) and `path` (character or `NA`). `check_synthseg()` also has
#'   `synthstrip` (logical); `check_totalseg()` also has `licence_set`
#'   (logical; whether a TotalSegmentator licence number is configured,
#'   needed for [totalseg_brain()]). `tbi_tools()` returns a tibble with one
#'   row per tool.
#' @examples
#' # Reports availability; returns `available = FALSE` when not installed.
#' check_blastct(verbose = FALSE)$available
#' tbi_tools(verbose = FALSE)
#' @name check_tools
NULL

#' @rdname check_tools
#' @export
check_blastct <- function(verbose = TRUE) {
  exe <- find_tool("blast-ct")
  out <- tool_status(
    "BLAST-CT", exe, version_args = character(),
    url = "https://github.com/biomedia-mira/blast-ct", verbose = verbose
  )
  # `blast-ct` has no --version flag; ask pip for the installed version.
  if (out$available) {
    out$version <- python_package_version(exe, "blast-ct")
  }
  out
}

#' @rdname check_tools
#' @export
check_synthseg <- function(verbose = TRUE) {
  exe <- find_tool("mri_synthseg", env_var = "FREESURFER_HOME")
  strip <- find_tool("mri_synthstrip", env_var = "FREESURFER_HOME")
  out <- tool_status(
    "SynthSeg", exe, version_args = "--help",
    url = "https://surfer.nmr.mgh.harvard.edu/fswiki/SynthSeg",
    verbose = verbose
  )
  out$version <- freesurfer_version()
  out$synthstrip <- nzchar(strip)
  out
}

#' @rdname check_tools
#' @export
check_totalseg <- function(verbose = TRUE) {
  exe <- find_tool("TotalSegmentator")
  out <- tool_status(
    "TotalSegmentator", exe, version_args = "--version",
    url = "https://github.com/wasserth/TotalSegmentator", verbose = verbose
  )
  out$licence_set <- totalseg_licence_set()
  out
}

#' @rdname check_tools
#' @export
check_dcm2niix <- function(verbose = TRUE) {
  tool_status(
    "dcm2niix", find_tool("dcm2niix"), version_args = "-v",
    url = "https://github.com/rordenlab/dcm2niix", verbose = verbose
  )
}

#' @rdname check_tools
#' @export
check_pydicom <- function(python = Sys.getenv("PYTHON_BIN", "python3"),
                          verbose = TRUE) {
  exe <- unname(Sys.which(python))
  available <- nzchar(exe)

  version <- NA_character_
  if (available) {
    res <- suppressWarnings(tryCatch(
      system2(
        exe,
        args = c("-c", shQuote("import pydicom; print(pydicom.__version__)")),
        stdout = TRUE, stderr = TRUE
      ),
      error = function(e) NA_character_
    ))
    if (!anyNA(res) && length(res) > 0 && !grepl("Error|Traceback", res[1])) {
      version <- res[1]
    } else {
      available <- FALSE
    }
  }

  if (verbose) {
    if (available) {
      cli::cli_alert_success("pydicom found: v{version} via {.path {exe}}")
    } else {
      cli::cli_alert_danger(
        "pydicom not found. Install with: {.code pip install pydicom}"
      )
    }
  }

  list(
    available = available,
    version = version,
    path = if (available) exe else NA_character_
  )
}

#' @rdname check_tools
#' @export
tbi_tools <- function(verbose = TRUE) {
  checks <- list(
    "BLAST-CT" = check_blastct(verbose = FALSE),
    "SynthSeg" = check_synthseg(verbose = FALSE),
    "TotalSegmentator" = check_totalseg(verbose = FALSE),
    "dcm2niix" = check_dcm2niix(verbose = FALSE),
    "pydicom" = check_pydicom(verbose = FALSE),
    "SynthMorph" = tool_status("SynthMorph",
      find_tool("mri_synthmorph", "FREESURFER_HOME"), "-h",
      "https://martinos.org/malte/synthmorph/", verbose = FALSE),
    "ANTs" = tool_status("ANTs",
      find_tool("antsRegistrationSyNQuick.sh", "ANTSPATH"), character(),
      "https://github.com/ANTsX/ANTs", verbose = FALSE),
    "RNiftyReg" = list(
      available = requireNamespace("RNiftyReg", quietly = TRUE),
      version = if (requireNamespace("RNiftyReg", quietly = TRUE))
        as.character(utils::packageVersion("RNiftyReg")) else NA_character_,
      path = NA_character_)
  )
  out <- tibble::tibble(
    tool = names(checks),
    available = vapply(checks, `[[`, logical(1), "available"),
    version = vapply(checks, function(x) as.character(x$version),
                     character(1)),
    path = vapply(checks, function(x) as.character(x$path), character(1)),
    used_for = c(
      "CT lesion segmentation (blastct_segment)",
      "Skull stripping and brain parcellation (synthstrip_brain, synthseg_parcellate)",
      "Haemorrhage and brain structures (totalseg_bleed, totalseg_brain)",
      "DICOM to NIfTI (convert_dcm2niix)",
      "DICOM metadata and anonymisation (optional engine; R is the default)",
      "Registration of CT and MRI (synthmorph_register)",
      "Registration with SyN (ants_register)",
      "Registration in R, default engine (register_images, register_longitudinal)"
    )
  )
  if (verbose) {
    for (i in seq_len(nrow(out))) {
      if (out$available[i]) {
        cli::cli_alert_success("{out$tool[i]}: {out$version[i]}")
      } else {
        cli::cli_alert_danger("{out$tool[i]}: not found")
      }
    }
  }
  out
}

# Internal ----------------------------------------------------------------

# Version of a Python package from the interpreter next to a console script.
python_package_version <- function(exe, package) {
  py <- file.path(dirname(exe), c("python3", "python"))
  py <- py[file.exists(py)]
  if (length(py) == 0L) {
    return(NA_character_)
  }
  code <- sprintf(
    "import importlib.metadata as m; print(m.version('%s'))", package
  )
  tool_version(py[[1L]], c("-c", shQuote(code)))
}

# FreeSurfer version from $FREESURFER_HOME/build-stamp.txt, or NA.
freesurfer_version <- function() {
  home <- Sys.getenv("FREESURFER_HOME", unset = "")
  stamp <- file.path(home, "build-stamp.txt")
  if (nzchar(home) && file.exists(stamp)) {
    readLines(stamp, n = 1L, warn = FALSE)
  } else {
    NA_character_
  }
}

# Whether TotalSegmentator has a licence number in its config.json
# ($TOTALSEG_HOME_DIR or ~/.totalsegmentator).
totalseg_licence_set <- function() {
  home <- Sys.getenv("TOTALSEG_HOME_DIR", unset = "")
  if (!nzchar(home)) {
    home <- file.path(path.expand("~"), ".totalsegmentator")
  }
  cfg <- file.path(home, "config.json")
  if (!file.exists(cfg)) {
    return(FALSE)
  }
  txt <- paste(readLines(cfg, warn = FALSE), collapse = " ")
  grepl('"license_number"\\s*:\\s*"[^"]+"', txt)
}
