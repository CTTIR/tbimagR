test_that("plot_montage() facets the chosen slices", {
  p <- plot_montage(tbi_example("ct_marshall6"), tbi_example("ct_marshall6", "mask"),
                    n = 4, ncol = 2)
  expect_s3_class(p, "ggplot")
  expect_equal(nlevels(p$data$panel), 4)
  p2 <- plot_montage(tbi_example("ct_marshall2"), slices = c(10, 20))
  expect_equal(levels(p2$data$panel), c("slice 10", "slice 20"))
})

test_that("plot_checkerboard() and plot_difference() need one grid", {
  a <- array(0, c(16, 16, 4)); b <- array(100, c(16, 16, 4))
  p <- plot_checkerboard(a, b, tiles = 4, pixdim = c(1, 1, 1))
  expect_s3_class(p, "ggplot")
  expect_setequal(unique(p$data$source), c("a", "b"))
  d <- plot_difference(a, b, limit = 50, pixdim = c(1, 1, 1))
  expect_true(all(d$data$value == 50))
  expect_error(plot_checkerboard(a, array(0, c(2, 2, 2)), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
  expect_error(plot_difference(a, array(0, c(2, 2, 2)), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})

test_that("plot_difference() hides voxels outside the mask", {
  a <- array(0, c(8, 8, 2)); b <- array(30, c(8, 8, 2))
  m <- array(0L, c(8, 8, 2)); m[1:4, , ] <- 1L
  d <- plot_difference(a, b, slice = 1, plane = "axial", mask = m,
                       pixdim = c(1, 1, 1))
  expect_equal(sum(is.na(d$data$value)), 32)
  expect_error(plot_difference(a, b, mask = array(1L, c(2, 2, 2)),
                               pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})
