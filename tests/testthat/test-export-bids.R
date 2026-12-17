test_that("export_bids_derivatives() writes the BIDS files", {
  skip_if_not_installed("jsonlite")
  out <- withr::local_tempdir()
  files <- export_bids_derivatives(
    tbi_example("ct_marshall6", "mask"), pat_id = "TBI-001",
    session = "ses-01", out_dir = out, source = "sub-TBI001_ct.nii.gz",
    generated_by = list(Name = "manual", Version = "1"),
    definitions = list(ContusionProgression = "pct30")
  )
  expect_equal(basename(files), c(
    "sub-TBI001_ses-01_space-orig_desc-lesion_dseg.nii.gz",
    "sub-TBI001_ses-01_space-orig_desc-lesion_dseg.tsv",
    "sub-TBI001_ses-01_space-orig_desc-lesion_dseg.json",
    "dataset_description.json"
  ))
  expect_true(all(file.exists(files)))
  tsv <- utils::read.delim(files[2])
  expect_equal(tsv$name, tbi_labels()$name)
  side <- jsonlite::read_json(files[3])
  expect_equal(side$GeneratedBy[[1]]$Name, "manual")
  expect_equal(side$ContusionProgression, "pct30")
  back <- read_image(files[1])
  expect_equal(sum(back$data == 1), sum(read_image(
    tbi_example("ct_marshall6", "mask"))$data == 1))
  again <- export_bids_derivatives(
    tbi_example("ct_marshall2", "mask"), "TBI-002", "ses-01", out
  )
  expect_length(again, 3L)
  expect_error(export_bids_derivatives(tbi_example("ct_marshall2", "mask"),
                                       "---", "ses-01", out),
               class = "tbimagR_error_input")
})

test_that("BIDS export refuses collisions and stages replacements", {
  skip_if_not_installed("jsonlite")
  out <- withr::local_tempdir()
  mask <- as_tbi_image(array(1L, c(2, 2, 2)))
  files <- export_bids_derivatives(mask, "TBI-001", "ses-01", out)
  before <- tools::md5sum(files)
  expect_error(export_bids_derivatives(mask, "TBI001", "ses-01", out),
               class = "tbimagR_error_input")
  expect_error(export_bids_derivatives(mask, "TBI001", "ses-01", out,
                                       overwrite = TRUE),
               class = "tbimagR_error_input")
  expect_identical(tools::md5sum(files), before)
  expect_error(export_bids_derivatives(mask, "TBI-001", "ses-01", out),
               class = "tbimagR_error_input")
  mask$data[] <- 0L
  export_bids_derivatives(mask, "TBI-001", "ses-01", out, overwrite = TRUE)
  expect_equal(sum(read_image(files[1])$data), 0)
})

test_that("invalid derivative metadata cannot partially replace an export", {
  skip_if_not_installed("jsonlite")
  out <- withr::local_tempdir()
  mask <- as_tbi_image(array(1L, c(2, 2, 2)))
  files <- export_bids_derivatives(mask, "P1", "1", out)
  before <- tools::md5sum(files)
  expect_error(export_bids_derivatives(mask, "P1", "1", out,
    definitions = list(Sources = "different.nii.gz"), overwrite = TRUE),
    class = "tbimagR_error_input")
  expect_error(export_bids_derivatives(mask, "P1", "1", out,
    labels = data.frame(label = 1, name = "bad\tlabel"), overwrite = TRUE),
    class = "tbimagR_error_input")
  expect_identical(tools::md5sum(files), before)
})

test_that("a publication failure restores every previous derivative", {
  skip_if_not_installed("jsonlite")
  out <- withr::local_tempdir()
  mask <- as_tbi_image(array(1L, c(2, 2, 2)))
  files <- export_bids_derivatives(mask, "P1", "1", out)
  before <- tools::md5sum(files)
  rename <- base::file.rename
  local_mocked_bindings(file.rename = function(from, to) {
    if (grepl("\\.tsv$", to)) return(FALSE)
    rename(from, to)
  }, .package = "base")
  mask$data[] <- 0L
  expect_error(export_bids_derivatives(mask, "P1", "1", out, overwrite = TRUE),
               "rolled back")
  expect_identical(tools::md5sum(files), before)
})

test_that("label tables cover the exported mask without ambiguous indices", {
  skip_if_not_installed("jsonlite")
  out <- withr::local_tempdir()
  mask <- as_tbi_image(array(99L, c(2, 2, 2)))
  expect_error(export_bids_derivatives(mask, "P1", "1", out), "covered")
  mask$data[] <- 1L
  expect_error(export_bids_derivatives(mask, "P1", "1", out,
    labels = data.frame(label = c(1, 1), name = c("a", "b"))), "unique")
  expect_length(list.files(out, recursive = TRUE), 0L)
})

test_that("different descriptions cannot merge colliding subjects or sessions", {
  skip_if_not_installed("jsonlite")
  out <- withr::local_tempdir()
  mask <- as_tbi_image(array(1L, c(2, 2, 2)))
  export_bids_derivatives(mask, "TBI-001", "follow-up", out)
  expect_error(export_bids_derivatives(mask, "TBI001", "follow-up", out,
                                       desc = "reader2"), "collision")
  expect_error(export_bids_derivatives(mask, "TBI-001", "followup", out,
                                       desc = "reader2"), "collision")
  expect_no_error(export_bids_derivatives(mask, "TBI-001", "follow-up", out,
                                          desc = "reader2"))
})

test_that("malformed dataset descriptions are rejected before writing derivatives", {
  skip_if_not_installed("jsonlite")
  out <- withr::local_tempdir()
  writeLines("not json", file.path(out, "dataset_description.json"))
  mask <- as_tbi_image(array(1L, c(2, 2, 2)))
  expect_error(export_bids_derivatives(mask, "P1", "1", out), "dataset_description")
  expect_false(dir.exists(file.path(out, "sub-P1")))
})

test_that("directory spelling cannot hide a session identifier collision", {
  skip_if_not_installed("jsonlite")
  out <- file.path(withr::local_tempdir(), ".")
  list_files <- base::list.files
  local_mocked_bindings(list.files = function(...) {
    normalizePath(list_files(...), winslash = "/", mustWork = TRUE)
  }, .package = "base")
  mask <- as_tbi_image(array(1L, c(2, 2, 2)))
  export_bids_derivatives(mask, "TBI-001", "follow-up", out)
  expect_error(export_bids_derivatives(mask, "TBI-001", "followup", out,
                                       desc = "reader2"), "collision")
  expect_no_error(export_bids_derivatives(mask, "TBI-001", "follow-up", out,
                                          desc = "reader2"))
})
