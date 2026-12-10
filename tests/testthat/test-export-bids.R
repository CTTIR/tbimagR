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
