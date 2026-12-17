np <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)

test_that("synthmorph_register() builds the command", {
  dir <- withr::local_tempdir()
  mov <- touch(file.path(dir, "fu.nii.gz"))
  fix <- touch(file.path(dir, "base.nii.gz"))
  rec <- local_fake_tools()
  out <- synthmorph_register(mov, fix, type = "affine", threads = 2,
                             verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_equal(rec$calls[[1]]$cmd, "mri_synthmorph")
  expect_equal(args[1], "register")
  expect_equal(arg_value(args, "-m"), "affine")
  expect_equal(arg_value(args, "-j"), "2")
  expect_match(attr(out, "transform"), "_synthmorph\\.lta$")
  expect_equal(utils::tail(args, 2), c(mov, fix))
})

test_that("ants_register() and ants_apply() order the transforms", {
  dir <- withr::local_tempdir()
  mov <- touch(file.path(dir, "fu.nii.gz"))
  fix <- touch(file.path(dir, "base.nii.gz"))
  rec <- local_fake_tools()
  out <- ants_register(mov, fix, type = "s", threads = 4, verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_equal(arg_value(args, "-t"), "s")
  expect_equal(arg_value(args, "-n"), "4")
  tr <- attr(out, "transform")
  expect_match(tr[1], "1Warp\\.nii\\.gz$")
  expect_match(tr[2], "0GenericAffine\\.mat$")
  ants_apply(mov, fix, rev(tr), file.path(dir, "o.nii.gz"),
             interpolation = "label", verbose = FALSE)
  a2 <- rec$calls[[2]]$args
  expect_equal(arg_value(a2, "-n"), "GenericLabel")
  ts <- a2[which(a2 == "-t") + 1]
  expect_match(ts[1], "Warp")
  expect_match(ts[2], "GenericAffine")
})

test_that("antspy_register() runs the bundled script in isolated mode", {
  dir <- withr::local_tempdir()
  mov <- touch(file.path(dir, "fu.nii.gz"))
  fix <- touch(file.path(dir, "base.nii.gz"))
  rec <- local_fake_tools()

  out <- antspy_register(mov, fix, type = "Affine", python = "python3",
                         verbose = FALSE)
  args <- rec$calls[[1]]$args
  expect_equal(args[1], "-I")
  expect_match(args[2], "register_antspy\\.py$")
  expect_equal(arg_value(args, "--type"), "Affine")
  expect_match(attr(out, "transform"), "0GenericAffine.mat$")
})

test_that("tool overviews list the optional engines", {
  reg <- check_registration_tools(verbose = FALSE)
  expect_equal(reg$engine, c("niftyreg", "synthmorph", "ants", "antspy"))
  py <- tbi_python()
  expect_true(all(c("antspyx", "pydicom", "TotalSegmentator") %in% py$package))
  expect_false("installed" %in% names(py))
  expect_true(all(nzchar(py$r_alternative)))
  tools <- tbi_tools(verbose = FALSE)
  expect_true(all(c("SynthMorph", "ANTs", "RNiftyReg") %in% tools$tool))
})

test_that("transform application preserves label interpolation and output receipts", {
  dir <- withr::local_tempdir()
  mov <- touch(file.path(dir, "moving labels.nii.gz"))
  fixed <- touch(file.path(dir, "reference.nii.gz"))
  transform <- touch(file.path(dir, "transform.lta"))
  rec <- local_fake_tools()
  out <- file.path(dir, "mapped labels.nii.gz")
  result <- synthmorph_apply(transform, mov, out, interpolation = "nearest",
                              verbose = FALSE)
  expect_identical(result, out)
  expect_true(file.exists(out))
  expect_true(file.exists(paste0(out, ".tbimagr-run.rds")))
  expect_identical(rec$calls[[1]]$args,
                   c("apply", "-m", "nearest", transform, mov, out))
  pyout <- file.path(dir, "python labels.nii.gz")
  transforms <- touch(file.path(dir, c("warp.nii.gz", "affine.mat")))
  result <- antspy_apply(mov, fixed, transforms, pyout,
                          interpolation = "label", python = "python3",
                          verbose = FALSE)
  expect_identical(result, pyout)
  expect_true(file.exists(pyout))
  expect_true(file.exists(paste0(pyout, ".tbimagr-run.rds")))
  args <- rec$calls[[2]]$args
  expect_identical(args[1], "-I")
  expect_match(args[2], "apply_antspy\\.py$")
  expect_identical(arg_value(args, "--interpolation"), "genericLabel")
  expect_identical(arg_value(args, "--reference"), fixed)
  expect_identical(tail(args, 2), transforms)
})

test_that("failed transform application restores the previous output", {
  dir <- withr::local_tempdir()
  mov <- touch(file.path(dir, "moving.nii.gz"))
  transform <- touch(file.path(dir, "transform.lta"))
  out <- file.path(dir, "existing.nii.gz")
  writeLines("previous image", out)
  before <- unname(tools::md5sum(out))
  rec <- local_fake_tools(exit_code = 7L)
  result <- synthmorph_apply(transform, mov, out, verbose = FALSE)
  expect_identical(result, NA_character_)
  expect_identical(unname(tools::md5sum(out)), before)
  expect_false(file.exists(paste0(out, ".tbimagr-run.rds")))
  expect_length(rec$calls, 1)
})
