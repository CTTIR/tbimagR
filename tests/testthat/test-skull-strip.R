test_that("ct_brain_mask() covers the brain and lesions but no bone or scalp", {
  for (n in c("ct_marshall2", "ct_marshall4", "ct_marshall6")) {
    ct <- read_image(tbi_example(n))
    les <- read_image(tbi_example(n, "mask"))
    b <- ct_brain_mask(ct)
    expect_s3_class(b, "tbi_image")
    expect_equal(dim(b$data), dim(ct$data))
    vol <- sum(b$data) * prod(ct$pixdim) / 1000
    expect_gt(vol, 1100)
    expect_lt(vol, 1700)
    expect_equal(sum(b$data == 1 & ct$data >= 300), 0)
    expect_equal(sum(b$data == 1 & ct$data < -50), 0)
    # every lesion voxel in the tissue range is inside the mask
    expect_equal(mean(b$data[les$data > 0 & ct$data <= 100] == 1), 1)
  }
})

test_that("skull_strip() blanks voxels outside the mask", {
  ct <- read_image(tbi_example("ct_marshall2"))
  b <- ct_brain_mask(ct)
  s <- skull_strip(ct, b, fill = -1024)
  expect_true(all(s$data[b$data == 0] == -1024))
  expect_equal(s$data[b$data == 1], ct$data[b$data == 1])
  expect_true(all(is.na(skull_strip(ct, b)$data[b$data == 0])))
  expect_error(skull_strip(ct, array(1L, c(2, 2, 2)), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})

test_that("ct_brain_mask() warns on an image without brain", {
  air <- array(-1000, c(20, 20, 10))
  expect_warning(m <- ct_brain_mask(air, pixdim = c(2, 2, 4)),
                 class = "tbimagR_warning_mask")
  expect_equal(sum(m$data), 0)
  expect_error(ct_brain_mask(air, brain_hu = c(100, 0), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})

test_that("morphology helpers behave", {
  x <- array(FALSE, c(9, 9, 9))
  x[5, 5, 5] <- TRUE
  d <- tbimagR:::dilate_mask(x, c(1L, 1L, 1L))
  expect_equal(sum(d), 27)
  expect_equal(sum(tbimagR:::erode_mask(d, c(1L, 1L, 1L))), 1)
  hollow <- d
  hollow[5, 5, 5] <- FALSE
  expect_true(tbimagR:::fill_holes(hollow)[5, 5, 5])
  r <- tbimagR:::block_reduce(array(1:8, c(2, 2, 2)), c(2L, 2L, 2L))
  expect_equal(as.vector(r), 4.5)
})
