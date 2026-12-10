test_that("tbi_run_pipeline() plans the steps without running them", {
  proj <- file.path(withr::local_tempdir(), "proj")
  suppressMessages(tbi_create_project(proj, open = FALSE))
  plan <- tbi_run_pipeline(proj, verbose = FALSE)
  expect_equal(plan$step, 1:9)
  expect_equal(plan$status[2], "skipped")
  expect_true(all(plan$status[-2] == "pending"))
  expect_match(plan$message[6], "blastct_segment")
  with_anon <- tbi_run_pipeline(proj, steps = 2, anonymize = TRUE,
                                verbose = FALSE)
  expect_equal(with_anon$status, "pending")
  expect_warning(tbi_run_pipeline(proj, steps = c(1, 12), verbose = FALSE),
                 "invalid step")
  expect_error(tbi_run_pipeline(file.path(proj, "nope")), "not found")
  expect_error(tbi_run_pipeline(withr::local_tempdir()), "Config file")
})

test_that("tbi_pipeline_status() recognises the outputs", {
  proj <- file.path(withr::local_tempdir(), "proj")
  suppressMessages(tbi_create_project(proj, open = FALSE))
  expect_equal(nrow(suppressMessages(tbi_pipeline_status(proj))), 0L)
  ses <- file.path(proj, "data", "nifti", "TBI001", "ses-01")
  touch(file.path(ses, c("ct.nii.gz", "ct_brain.nii.gz",
                         "ct_blastct.nii.gz", "volumes.csv")))
  ses2 <- file.path(proj, "data", "nifti", "TBI002", "ses-01")
  touch(file.path(ses2, "ct.nii.gz"))
  dir.create(file.path(ses2, "ct_totalseg_cerebral_bleed"))
  st <- tbi_pipeline_status(proj)
  expect_equal(st$converted, c(TRUE, TRUE))
  expect_equal(st$brain, c(TRUE, FALSE))
  expect_equal(st$lesion_seg, c(TRUE, TRUE))
  expect_equal(st$volumes, c(TRUE, FALSE))
})
