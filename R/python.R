#' Optional Python Packages
#'
#' tbimagR runs completely in R. Some steps can optionally use Python
#' software instead, which is never required and is only called as a
#' separate process (no embedded Python). This table lists the Python
#' packages tbimagR connects to, and further packages that are relevant for
#' TBI image analysis in Python, with what they are for.
#'
#' Python is found through the `PYTHON_BIN` environment variable (default
#' `python3`), e.g. a virtual environment:
#' `Sys.setenv(PYTHON_BIN = "~/venvs/tbi/bin/python")`. Command-line tools
#' installed with pip (`TotalSegmentator`, `blast-ct`) are found on the
#' `PATH`.
#'
#' @param check Logical. Test which packages can be imported (starts
#'   Python once per package). Default `FALSE`.
#' @param python Character. Python executable.
#' @return Tibble with `package` (pip name), `module` (import name),
#'   `purpose`, `tbimagR` (the tbimagR functions that use it, or
#'   `"reference only"`), `r_alternative` (what does the job in R), `url`
#'   and, with `check = TRUE`, `installed`.
#' @seealso [tbi_tools()], [check_registration_tools()]
#' @export
#' @examples
#' tbi_python()[, c("package", "tbimagR", "r_alternative")]
tbi_python <- function(check = FALSE,
                       python = Sys.getenv("PYTHON_BIN", "python3")) {
  out <- tibble::tribble(
    ~package, ~module, ~purpose, ~tbimagR, ~r_alternative, ~url,
    "pydicom", "pydicom", "DICOM metadata and anonymisation",
    "extract_dicom_metadata(engine = \"pydicom\"), anonymize_dicom(engine = \"pydicom\")",
    "read_dicom_header(); extract_dicom_metadata(), anonymize_dicom() (default engine)",
    "https://pydicom.github.io",
    "antspyx", "ants", "ANTs registration (rigid, affine, SyN)",
    "register_images(method = \"antspy\"), antspy_register()",
    "register_images() with NiftyReg", "https://github.com/ANTsX/ANTsPy",
    "TotalSegmentator", "totalsegmentator", "CT segmentation: haemorrhage, brain, brain structures",
    "totalseg_bleed(), totalseg_brain(), totalseg_brain_mask()",
    "ct_brain_mask(); manual masks", "https://github.com/wasserth/TotalSegmentator",
    "blast-ct", "blast_ct", "CT lesion segmentation (IPH, extra-axial, oedema, IVH)",
    "blastct_segment()", "manual masks; lesion_volumes()",
    "https://github.com/biomedia-mira/blast-ct",
    "nibabel", "nibabel", "NIfTI and other neuroimaging formats",
    "reference only", "read_image(), write_image() (RNifti)", "https://nipy.org/nibabel/",
    "SimpleITK", "SimpleITK", "Image processing and registration (ITK)",
    "reference only", "register_images(), ct_brain_mask()",
    "https://simpleitk.org",
    "dicom2nifti", "dicom2nifti", "DICOM to NIfTI conversion",
    "reference only", "convert_dcm2niix()", "https://github.com/icometrix/dicom2nifti",
    "HD-BET", "HD_BET", "Brain extraction for MRI (deep learning)",
    "reference only", "synthstrip_brain(); ct_brain_mask() for CT",
    "https://github.com/MIC-DKFZ/HD-BET",
    "nnunetv2", "nnunetv2", "Training of own segmentation models",
    "reference only", "none (train in Python, measure in R)",
    "https://github.com/MIC-DKFZ/nnUNet",
    "monai", "monai", "Deep learning for medical imaging (PyTorch)",
    "reference only", "none", "https://monai.io",
    "torchio", "torchio", "Augmentation and patch sampling for 3D images",
    "reference only", "none", "https://torchio.readthedocs.io"
  )
  if (isTRUE(check)) {
    out$installed <- vapply(out$module, function(m) python_has_module(python, m),
                            logical(1))
  }
  out
}
