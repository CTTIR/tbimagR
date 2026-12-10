test_that("plot_slice() draws a slice with and without a mask", {
  ct <- tbi_example("ct_marshall4")
  mask <- tbi_example("ct_marshall4", "mask")
  p <- plot_slice(ct)
  expect_s3_class(p, "ggplot")
  p2 <- plot_slice(ct, mask, window = "subdural")
  expect_s3_class(p2, "ggplot")
  expect_silent(ggplot2::ggplot_build(p2))
  p3 <- plot_slice(ct, plane = "coronal", window = "bone")
  expect_match(p3$labels$title, "Coronal")
  expect_error(plot_slice(ct, slice = 999), class = "tbimagR_error_input")
  expect_error(plot_slice(ct, array(0L, c(2, 2, 2)), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})

test_that("CT windows map HU to 0-1", {
  w <- tbimagR:::apply_window(c(-1000, 0, 40, 80, 1000), "brain")
  expect_equal(w, c(0, 0, 0.5, 1, 1))
  expect_equal(tbimagR:::apply_window(c(1, 3), "none"), c(0, 1))
})

test_that("lesion palette and volume plot", {
  expect_true(all(tbi_labels()$name %in% names(pal_lesion())))
  expect_true(all(tbi_labels("blastct")$name %in% names(pal_lesion())))
  vols <- lesion_volumes(tbi_example("ct_marshall6", "mask"))
  p <- plot_lesion_volumes(vols)
  expect_s3_class(p, "ggplot")
  expect_equal(nrow(p$data), 2L)
  expect_s3_class(scale_colour_lesion(), "Scale")
  expect_error(plot_lesion_volumes(data.frame(x = 1)),
               class = "tbimagR_error_input")
})
