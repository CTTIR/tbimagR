test_that("the catalogue is complete", {
  ds <- tbi_datasets()
  expect_gte(nrow(ds), 20L)
  expect_false(anyNA(ds$licence))
  expect_false(anyNA(ds$url))
  expect_false(any(duplicated(ds$id)))
  expect_type(ds$redistributable, "logical")
  # only open licences (CC0, CC BY, BSD-2, ODC-BY) may be marked redistributable
  expect_true(all(grepl("^CC0$|^CC BY [0-9]|^BSD-2-Clause$|^ODC-BY [0-9]",
                        ds$licence[ds$redistributable])))
  expect_true(all(grepl("CT", tbi_datasets(modality = "ct")$modality,
                        ignore.case = TRUE)))
  expect_true("seg-cq500" %in% tbi_datasets(open_only = TRUE)$id)
})

test_that("restricted datasets only print access information", {
  local_mocked_bindings(fetch_file = function(...) stop("no network"))
  expect_message(res <- download_dataset("center-tbi"), "cannot be downloaded")
  expect_true(is.na(res))
  expect_message(res <- download_dataset("openneuro-ds003367"), "openneuro-py")
  expect_true(is.na(res))
  expect_error(download_dataset("nope"), class = "tbimagR_error_input")
})

test_that("open datasets are downloaded once into the cache", {
  dest <- withr::local_tempdir()
  calls <- 0L
  local_mocked_bindings(fetch_file = function(url, file) {
    calls <<- calls + 1L
    file.create(file)
  })
  f <- suppressMessages(download_dataset("miplab-ncct-atlas", dest = dest))
  expect_equal(basename(f), "miplab-ncct_sym_brain.nii.gz")
  suppressMessages(download_dataset("miplab-ncct-atlas", dest = dest))
  expect_equal(calls, 1L)
  local_mocked_bindings(fetch_file = function(url, file) FALSE)
  expect_warning(res <- suppressMessages(download_dataset("seg-cq500", dest = dest)),
                 class = "tbimagR_warning_download")
  expect_true(is.na(res))
  expect_match(tbi_cache_dir(), "tbimagR")
})
