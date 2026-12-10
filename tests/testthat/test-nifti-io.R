test_that("write_image() and read_image() round-trip data and voxel size", {
  arr <- array(seq_len(500), c(10, 10, 5))
  img <- as_tbi_image(arr, pixdim = c(0.5, 0.5, 5))
  f <- withr::local_tempfile(fileext = ".nii.gz")
  write_image(img, f)
  back <- read_image(f)
  expect_s3_class(back, "tbi_image")
  expect_equal(back$pixdim, c(0.5, 0.5, 5))
  expect_equal(as.vector(back$data), as.vector(arr))
  expect_equal(dim(back$data), c(10L, 10L, 5L))
  expect_equal(back$affine, img$affine, ignore_attr = TRUE)
})

test_that("voxel_to_world() uses 1-based indices and the affine", {
  aff <- diag(c(0.5, 0.5, 5, 1))
  aff[1:3, 4] <- c(-10, 20, 30)
  img <- as_tbi_image(array(0, c(4, 4, 4)), pixdim = c(0.5, 0.5, 5),
                      affine = aff)
  expect_equal(unname(voxel_to_world(img, c(1, 1, 1))[1, ]), c(-10, 20, 30))
  expect_equal(unname(voxel_to_world(img, c(3, 1, 2))[1, ]), c(-9, 20, 35))
  w <- voxel_to_world(img, rbind(c(2, 3, 4), c(1, 1, 1)))
  expect_equal(world_to_voxel(img, w), cbind(i = c(2, 1), j = c(3, 1),
                                             k = c(4, 1)))
})

test_that("as_tbi_image() checks its inputs", {
  expect_error(as_tbi_image(1:3), class = "tbimagR_error_input")
  expect_error(as_tbi_image(array(0, c(2, 2, 2)), pixdim = c(1, 1)),
               class = "tbimagR_error_input")
  expect_error(as_tbi_image(array(0, c(2, 2, 2)), affine = matrix(0, 4, 4)),
               class = "tbimagR_error_input")
  expect_equal(dim(as_tbi_image(matrix(0, 3, 3))$data), c(3L, 3L, 1L))
  expect_error(read_image(tempfile()), class = "tbimagR_error_input")
})

test_that("a plain array needs a voxel size", {
  expect_error(tbimagR:::resolve_image(array(0, c(2, 2, 2))),
               class = "tbimagR_error_input")
})
