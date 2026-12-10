# Tests that run the bundled Python scripts on the bundled synthetic DICOM
# files. They need Python 3 with 'pydicom' (set PYTHON_BIN to choose the
# interpreter) and are skipped otherwise.

skip_without_pydicom <- function() {
  skip_on_cran()
  skip_if_not(check_pydicom(verbose = FALSE)$available, "pydicom not available")
}

copy_example_dicom <- function(envir = parent.frame()) {
  work <- withr::local_tempdir(.local_envir = envir)
  file.copy(system.file("extdata", "dicom", package = "tbimagR"), work,
            recursive = TRUE)
  file.path(work, "dicom")
}

test_that("the bundled DICOM fixture has the documented layout", {
  root <- system.file("extdata", "dicom", package = "tbimagR")
  files <- list.files(root, recursive = TRUE)
  expect_equal(files, c("TBI001/ses-01/IM0001.dcm", "TBI001/ses-02/IM0001.dcm"))
})

test_that("extract_dicom_metadata takes pat_id from the folder name", {
  skip_without_pydicom()
  root <- system.file("extdata", "dicom", package = "tbimagR")
  csv <- file.path(withr::local_tempdir(), "meta.csv")
  expect_invisible(suppressMessages(extract_dicom_metadata(root, csv, engine = "pydicom")))
  meta <- utils::read.csv(csv, stringsAsFactors = FALSE)
  expect_equal(meta$pat_id, c("TBI001", "TBI001"))
  expect_equal(meta$session, c("ses-01", "ses-02"))
  expect_equal(meta$study_date, c("2024-01-20", "2024-03-15"))
  expect_equal(meta$modality, c("MR", "MR"))
  # The PatientID header of the fixture must not leak into the CSV
  expect_false(any(grepl("SYNTH-0001", readLines(csv))))
})

test_that("metadata from extract_dicom_metadata() gives a valid registry", {
  skip_without_pydicom()
  root <- system.file("extdata", "dicom", package = "tbimagR")
  csv <- file.path(withr::local_tempdir(), "meta.csv")
  suppressMessages(extract_dicom_metadata(root, csv, engine = "pydicom"))
  reg <- suppressMessages(create_registry(csv, c(TBI001 = "2024-01-15")))
  expect_equal(reg$modality, c("MRT", "MRT"))
  expect_equal(reg$days_post_trauma, c(5L, 60L))
  expect_no_error(suppressMessages(validate_registry(reg)))
})

test_that("anonymize_dicom empties identifying tags and writes the mapping", {
  skip_without_pydicom()
  root <- copy_example_dicom()
  mapping <- file.path(withr::local_tempdir(), "secure", "map.csv")
  suppressMessages(anonymize_dicom(root, mapping, prefix = "ANON", engine = "pydicom"))
  map <- utils::read.csv(mapping, stringsAsFactors = FALSE)
  expect_equal(map, data.frame(original_id = "TBI001", anon_id = "ANON001"))

  py <- check_pydicom(verbose = FALSE)$path
  dcm <- file.path(root, "TBI001", "ses-01", "IM0001.dcm")
  code <- paste(
    "import sys, pydicom",
    "ds = pydicom.dcmread(sys.argv[1])",
    "print(ds.PatientID)",
    "print(repr(str(ds.PatientName)))",
    "print(repr(str(ds.InstitutionName)))",
    "print(ds.PatientBirthDate == '')",
    sep = "\n"
  )
  out <- system2(py, c("-c", shQuote(code), shQuote(dcm)), stdout = TRUE)
  expect_equal(out, c("ANON001", "''", "''", "True"))
})

test_that("the R and pydicom engines write the same metadata", {
  skip_without_pydicom()
  root <- system.file("extdata", "dicom", package = "tbimagR")
  dir <- withr::local_tempdir()
  suppressMessages({
    extract_dicom_metadata(root, file.path(dir, "py.csv"), engine = "pydicom")
    extract_dicom_metadata(root, file.path(dir, "r.csv"), engine = "r")
  })
  py <- utils::read.csv(file.path(dir, "py.csv"), colClasses = "character")
  r <- utils::read.csv(file.path(dir, "r.csv"), colClasses = "character")
  expect_equal(r, py)
})

test_that("files anonymised in R read correctly with pydicom", {
  skip_without_pydicom()
  root <- copy_example_dicom()
  mapping <- file.path(withr::local_tempdir(), "map.csv")
  suppressMessages(anonymize_dicom(root, mapping, prefix = "ANON"))
  py <- check_pydicom(verbose = FALSE)$path
  dcm <- file.path(root, "TBI001", "ses-01", "IM0001.dcm")
  code <- paste(
    "import sys, pydicom",
    "ds = pydicom.dcmread(sys.argv[1])",
    "print(ds.PatientID)",
    "print(repr(str(ds.PatientName)))",
    "print(ds.pixel_array.shape)",
    sep = "\n"
  )
  out <- system2(py, c("-c", shQuote(code), shQuote(dcm)), stdout = TRUE)
  expect_equal(out, c("ANON001", "''", "(8, 8)"))
})
