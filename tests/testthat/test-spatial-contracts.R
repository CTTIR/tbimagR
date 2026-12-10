test_that("NIfTI spatial units are normalized including the origin", {
  for (unit in c("m", "mm", "um")) {
    factor <- c(m = 1000, mm = 1, um = .001)[[unit]]
    nii <- RNifti::asNifti(array(1L, c(3, 3, 3)))
    A <- diag(c(rep(1 / factor, 3), 1))
    A[1:3, 4] <- c(10, -20, 30) / factor
    RNifti::sform(nii) <- structure(A, code = 2L)
    RNifti::pixunits(nii) <- unit
    f <- withr::local_tempfile(fileext = ".nii.gz")
    RNifti::writeNifti(nii, f)
    img <- read_image(f)
    expect_equal(img$pixdim, c(1, 1, 1), tolerance = 1e-6)
    expect_equal(img$affine[1:3, 4], c(10, -20, 30), tolerance = 1e-6)
    expect_equal(lesion_volumes(img)$volume_ml[1], .027, tolerance = 1e-6)
    write_image(img, f)
    expect_equal(bitwAnd(RNifti::niftiHeader(f)$xyzt_units, 7L), 2L)
  }
})

test_that("unknown units have an explicit compatibility and strict policy", {
  f <- withr::local_tempfile(fileext = ".nii.gz")
  RNifti::writeNifti(RNifti::asNifti(array(0, c(3, 3, 3))), f)
  expect_equal(read_image(f)$spatial_units_source, "unknown_assumed_mm")
  expect_error(read_image(f, unknown_units = "error"), class = "tbimagR_error_input")
})

test_that("image geometry rejects non-finite and non-affine inputs", {
  x <- array(0, c(3, 3, 3))
  expect_error(as_tbi_image(x, pixdim = c(1, Inf, 1)), class = "tbimagR_error_input")
  A <- diag(4); A[1, 1] <- Inf
  expect_error(as_tbi_image(x, affine = A), class = "tbimagR_error_input")
  A <- diag(4); A[4, 1] <- .1
  expect_error(as_tbi_image(x, affine = A), class = "tbimagR_error_input")
  expect_error(as_tbi_image(array("x", c(2, 2, 2))), class = "tbimagR_error_input")
})

test_that("reoriented sheared grids derive spacing from the new affine", {
  A <- matrix(c(0,0,1,0, 0,1,0,0, 1,0,.5,0, 10,20,30,1), 4, 4)
  img <- as_tbi_image(array(1L,c(3,4,5)), affine=A)
  ras <- reorient_ras(img)
  expect_equal(ras$pixdim, tbimagR:::affine_pixdim(ras$affine))
  expect_equal(lesion_volumes(ras)$volume_ml, lesion_volumes(img)$volume_ml)
})

test_that("paired image operations reject displaced physical grids", {
  img <- as_tbi_image(array(0, c(8, 8, 4)))
  mask <- as_tbi_image(array(1L, c(8, 8, 4)))
  mask$affine[1, 4] <- 100
  for (fun in list(plot_slice, plot_montage, plot_checkerboard,
                   plot_difference, skull_strip)) {
    expect_error(fun(img, mask), class = "tbimagR_error_input")
  }
  # A bare array has no independent coordinates: it explicitly inherits img.
  img$affine[1, 4] <- 50
  expect_s3_class(plot_slice(img, array(1L, dim(img$data))), "ggplot")
  expect_equal(skull_strip(img, array(1L, dim(img$data)))$affine, img$affine)
})

test_that("sparse overlays preserve voxel widths in every plane", {
  x <- array(0, c(10, 11, 12)); m <- x
  m[2, 3, 4] <- 1; m[8, 8, 9] <- 1
  img <- as_tbi_image(x, pixdim = c(1, 2, 3))
  mask <- as_tbi_image(m, pixdim = c(1, 2, 3))
  for (plane in c("axial", "coronal", "sagittal")) {
    axis <- c(axial = 3, coronal = 2, sagittal = 1)[[plane]]
    pd <- img$pixdim[setdiff(1:3, axis)]
    p <- plot_slice(img, mask, plane = plane)
    layer <- ggplot2::ggplot_build(p)$data[[2]]
    expect_equal(abs(layer$xmax - layer$xmin), rep(pd[1], nrow(layer)))
    expect_equal(layer$ymax - layer$ymin, rep(pd[2], nrow(layer)))
  }
})

test_that("external dispatch serializes current image data and geometry", {
  f <- withr::local_tempfile(fileext = ".nii.gz")
  write_image(as_tbi_image(array(1, c(3, 3, 3))), f)
  img <- read_image(f); img$data[] <- 7; img$affine[1, 4] <- 25
  dir <- withr::local_tempdir()
  out <- tbimagR:::image_path(img, dir, "current")
  expect_false(identical(out, f))
  expect_true(all(read_image(out)$data == 7))
  expect_equal(read_image(out)$affine[1, 4], 25)
  expect_true(all(read_image(f)$data == 1))
  expect_identical(tbimagR:::image_path(img, dir, "current"), out)
  img$path <- out; img$data[] <- 8
  next_path <- tbimagR:::image_path(img, dir, "current")
  expect_false(identical(next_path, out))
  expect_true(all(read_image(out)$data == 7))
})
