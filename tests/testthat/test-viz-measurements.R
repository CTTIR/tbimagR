test_that("orthogonal views share one location and reject outside points", {
  skip_if_not_installed("patchwork")
  img <- as_tbi_image(array(0, c(20, 20, 20)), pixdim = c(1, 2, 3))
  expect_s3_class(plot_orthogonal(img, point = c(8, 12, 21)), "patchwork")
  expect_error(plot_orthogonal(img, point = c(1000, 0, 0)), class = "tbimagR_error_input")
})

test_that("midline figure carries the independently known signed distance", {
  img <- as_tbi_image(array(0, c(40, 40, 20)))
  p <- plot_midline(img, c(20, 35, 10), c(20, 5, 10), c(26, 20, 10))
  expect_equal(attr(p, "midline_shift_mm"), 6)
  img$affine[2, 3] <- .2
  expect_error(plot_midline(img, c(20, 35, 10), c(20, 5, 10), c(26, 20, 10)),
               class = "tbimagR_error_input")
})

test_that("ABC/2 caliper geometry and displayed calculation agree", {
  a <- matrix(FALSE, 10, 10); a[3:6, 4:8] <- TRUE
  detail <- tbimagR:::slice_diameters(a, c(2, 3), details = TRUE)
  expect_equal(sqrt(sum((detail$a_points[1, ] - detail$a_points[2, ])^2)), 17)
  expect_equal(sum(diff(detail$a_points) * diff(detail$b_points)), 0, tolerance = 1e-9)
  mask <- as_tbi_image(array(rep(a, 3), c(10, 10, 3)), pixdim = c(2, 3, 4))
  p <- plot_abc2(mask, mask, weights = FALSE)
  expect_equal(attr(p, "abc2"), abc2_from_mask(mask, weights = FALSE))
  p <- plot_abc2(mask, mask, weights = FALSE, labels = tbi_labels("blastct"))
  expect_equal(as.character(p$layers[[2]]$data$lesion[1]), "IPH")
})

test_that("static panels refuse to flatten a sheared plane", {
  A <- diag(4); A[2,3] <- .5
  img <- as_tbi_image(array(0,c(10,10,10)), affine=A)
  expect_s3_class(plot_slice(img,plane="axial"), "ggplot")
  expect_error(plot_slice(img,plane="sagittal"), "nonorthogonal")
  expect_s3_class(plot_slice(img,plane="coronal"), "ggplot")
})
