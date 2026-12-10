np <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)

test_that("blastct_segment() calls blast-ct and returns the mask", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "sub 01_ct.nii.gz"))
  rec <- local_fake_tools()
  out <- blastct_segment(ct, ensemble = TRUE, device = 0, verbose = FALSE)
  expect_equal(np(out), np(file.path(dir, "sub 01_ct_blastct.nii.gz")))
  args <- rec$calls[[1]]$args
  expect_equal(rec$calls[[1]]$cmd, "blast-ct")
  expect_equal(np(arg_value(args, "--input")), np(ct))
  expect_equal(arg_value(args, "--device"), "0")
  expect_true("--ensemble" %in% args)
})

test_that("a tool that exits 0 without writing gives NA and a warning", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  local_fake_tools(write = FALSE)
  expect_warning(
    out <- blastct_segment(ct, verbose = FALSE),
    class = "tbimagR_warning_tool"
  )
  expect_true(is.na(out))
})

test_that("a failing tool gives NA", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  local_fake_tools(exit_code = 1L)
  expect_true(is.na(blastct_segment(ct, verbose = FALSE)))
})

test_that("existing outputs are reused without running the tool", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  touch(file.path(dir, "ct_blastct.nii.gz"))
  rec <- local_fake_tools()
  expect_error(blastct_segment(ct, verbose = FALSE), "receipt")
  expect_length(rec$calls, 0)
  blastct_segment(ct, overwrite = TRUE, verbose = FALSE)
  expect_length(rec$calls, 1)
  blastct_segment(ct, verbose = FALSE)
  expect_length(rec$calls, 1)
})

test_that("blastct_segment() insists on .nii.gz output and NIfTI input", {
  expect_error(blastct_segment("ct.mha"), class = "tbimagR_error_input")
  expect_error(blastct_segment("ct.nii", output = "x.nii"),
               class = "tbimagR_error_input")
})

test_that("synthstrip_brain() writes image and mask", {
  dir <- withr::local_tempdir()
  t1 <- touch(file.path(dir, "t1.nii.gz"))
  rec <- local_fake_tools()
  out <- synthstrip_brain(t1, verbose = FALSE)
  expect_equal(np(as.vector(out)), np(file.path(dir, "t1_brain.nii.gz")))
  expect_equal(np(attr(out, "mask")), np(file.path(dir, "t1_brainmask.nii.gz")))
  expect_equal(arg_value(rec$calls[[1]]$args, "-m"), attr(out, "mask"))
})

test_that("synthseg_parcellate() passes the options", {
  dir <- withr::local_tempdir()
  t1 <- touch(file.path(dir, "t1.nii.gz"))
  rec <- local_fake_tools()
  out <- synthseg_parcellate(t1, parc = TRUE, threads = 4, verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_true(all(c("--robust", "--parc") %in% args))
  expect_equal(arg_value(args, "--threads"), "4")
  expect_equal(np(attr(out, "volumes")),
               np(file.path(dir, "t1_synthseg_volumes.csv")))
})

test_that("totalseg_bleed() runs the open cerebral_bleed task", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  rec <- local_fake_tools()
  out <- totalseg_bleed(ct, verbose = FALSE)
  expect_equal(arg_value(rec$calls[[1]]$args, "-ta"), "cerebral_bleed")
  expect_equal(basename(out), "intracerebral_hemorrhage.nii.gz")
})

test_that("totalseg_brain() needs a licence and lists the masks", {
  dir <- withr::local_tempdir()
  ct <- touch(file.path(dir, "ct.nii.gz"))
  home <- withr::local_tempdir()
  withr::local_envvar(TOTALSEG_HOME_DIR = home)
  local_fake_tools()
  expect_error(totalseg_brain(ct, verbose = FALSE),
               class = "tbimagR_error_licence")
  writeLines('{"license_number": "aca_123"}', file.path(home, "config.json"))
  out <- totalseg_brain(ct, verbose = FALSE)
  expect_equal(basename(attr(out, "files")),
               c("septum_pellucidum.nii.gz", "ventricle.nii.gz"))
})

test_that("run_tool() quotes arguments and reports a missing tool", {
  expect_equal(tbimagR:::quote_args(c("a b", "c")), shQuote(c("a b", "c")))
  expect_error(tbimagR:::run_tool("no-such-tool-xyz"),
               class = "tbimagR_error_tool")
})

test_that("check functions return the documented fields", {
  withr::local_envvar(PATH = "")
  res <- check_blastct(verbose = FALSE)
  expect_named(res, c("available", "version", "path"))
  expect_false(res$available)
  expect_true("licence_set" %in% names(check_totalseg(verbose = FALSE)))
  tools <- tbi_tools(verbose = FALSE)
  expect_equal(nrow(tools), 8L)
  expect_false(any(tools$available[1:4]))
})
