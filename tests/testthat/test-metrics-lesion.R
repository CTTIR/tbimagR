test_that("lesion_volumes() uses the voxel volume and counts components", {
  mask <- array(0L, c(30, 30, 20))
  mask[1:10, 1:10, 1:10] <- 1L
  mask[20:24, 20:24, 1:2] <- 3L
  mask[20:24, 20:24, 6:7] <- 3L
  res <- lesion_volumes(mask, pixdim = c(1, 1, 2))
  expect_equal(nrow(res), 6L)
  edh <- res[res$name == "EDH", ]
  expect_equal(edh$volume_ml, 2)
  expect_equal(edh$n_components, 1L)
  iph <- res[res$name == "IPH", ]
  expect_equal(iph$n_components, 2L)
  expect_equal(iph$volume_ml, 100 * 2 / 1000)
  expect_equal(iph$largest_ml, 50 * 2 / 1000)
})

test_that("absent classes have volume 0 and 0 components", {
  res <- lesion_volumes(array(0L, c(5, 5, 5)), pixdim = c(1, 1, 1))
  expect_true(all(res$volume_ml == 0))
  expect_true(all(res$n_components == 0L))
  expect_true(all(res$largest_ml == 0))
})

test_that("an oblique affine gives the same voxel volume", {
  rot <- matrix(c(cos(0.3), sin(0.3), 0, -sin(0.3), cos(0.3), 0, 0, 0, 1), 3)
  aff <- diag(4)
  aff[1:3, 1:3] <- rot %*% diag(c(0.5, 0.5, 5))
  img <- as_tbi_image(array(1L, c(10, 10, 4)), pixdim = c(0.5, 0.5, 5),
                      affine = aff)
  res <- lesion_volumes(img, labels = tbi_labels("blastct"))
  expect_equal(res$volume_ml[1], 400 * 1.25 / 1000)
})

test_that("unknown mask values are reported", {
  mask <- array(0L, c(5, 5, 5))
  mask[1, 1, 1] <- 9L
  expect_message(res <- lesion_volumes(mask, pixdim = c(1, 1, 1)),
                 class = "tbimagR_message_labels")
  expect_true(is.na(res$name[res$label == 9L]))
})

test_that("min_voxels drops small components from the count only", {
  mask <- array(0L, c(10, 10, 10))
  mask[1:3, 1:3, 1:3] <- 1L
  mask[8, 8, 8] <- 1L
  res <- lesion_volumes(mask, pixdim = c(1, 1, 1), min_voxels = 2)
  expect_equal(res$n_components[1], 1L)
  expect_equal(res$n_voxels[1], 28L)
})

test_that("label_components() respects connectivity", {
  x <- array(FALSE, c(3, 3, 1))
  x[1, 1, 1] <- TRUE
  x[2, 2, 1] <- TRUE
  expect_equal(max(label_components(x, 26)), 1L)
  expect_equal(max(label_components(x, 6)), 2L)
  expect_equal(max(label_components(x, 18)), 1L)
  expect_equal(max(label_components(array(FALSE, c(2, 2, 2)))), 0L)
  expect_error(label_components(x, 8), class = "tbimagR_error_input")
})

test_that("label_components() joins a U shape into one component", {
  x <- array(FALSE, c(10, 10, 1))
  x[1:10, 1, 1] <- TRUE
  x[1:10, 10, 1] <- TRUE
  x[10, 1:10, 1] <- TRUE
  expect_equal(max(label_components(x, 6)), 1L)
})

test_that("abc2_from_mask() is close to the voxel volume for an ellipsoid", {
  g <- expand.grid(x = 1:60, y = 1:60, z = 1:40)
  inside <- ((g$x - 30.5) / 20)^2 + ((g$y - 30.5) / 15)^2 +
    ((g$z - 20.5) / 10)^2 <= 1
  mask <- array(as.integer(inside), c(60, 60, 40))
  res <- abc2_from_mask(mask, pixdim = c(1, 1, 1))
  true_ml <- 4 / 3 * pi * 20 * 15 * 10 / 1000
  expect_equal(res$voxel_ml, true_ml, tolerance = 0.03)
  # Kothari's weights shorten C for a smooth ellipsoid: slices with 25-75 %
  # of the largest area count half, below 25 % not at all, so C is about
  # (1 + 0.366) / 2 = 0.683 of the full height.
  expect_equal(res$abc2_ml, 0.683 * true_ml, tolerance = 0.05)
  full <- abc2_from_mask(mask, pixdim = c(1, 1, 1), weights = FALSE)
  expect_equal(full$abc2_ml, true_ml, tolerance = 0.05)
  expect_equal(res$a_cm, 4, tolerance = 0.05)
  expect_equal(res$b_cm, 3, tolerance = 0.05)
})

test_that("abc2_from_mask() applies Kothari's slice weights", {
  mask <- array(0L, c(20, 20, 4))
  mask[1:10, 1:10, 1] <- 1L # area 100 -> weight 1
  mask[1:10, 1:8, 2] <- 1L  # 80 %    -> 1
  mask[1:10, 1:5, 3] <- 1L  # 50 %    -> 0.5
  mask[1:2, 1:5, 4] <- 1L   # 10 %    -> 0
  res <- abc2_from_mask(mask, pixdim = c(1, 1, 5))
  expect_equal(res$c_cm, 2.5 * 5 / 10)
  expect_equal(res$n_slices, 4L)
  unweighted <- abc2_from_mask(mask, pixdim = c(1, 1, 5), weights = FALSE)
  expect_equal(unweighted$c_cm, 4 * 5 / 10)
})

test_that("abc2 handles absent labels and plain diameters", {
  res <- abc2_from_mask(array(0L, c(3, 3, 3)), pixdim = c(1, 1, 1))
  expect_equal(res$abc2_ml, 0)
  expect_equal(compute_abc2(4, 3, 2), 12)
  expect_equal(compute_abc2(c(4, NA), 3, 2), c(12, NA))
  expect_true(is.na(compute_abc2(-1, 3, 2)))
  expect_error(compute_abc2("4", 3, 2), class = "tbimagR_error_input")
})

test_that("lesion_thickness() measures a slab", {
  mask <- array(0L, c(30, 30, 3))
  mask[5:11, 3:28, 1:3] <- 2L
  expect_equal(lesion_thickness(mask, 2, pixdim = c(1, 1, 5)), 7)
  expect_equal(lesion_thickness(mask, 2, pixdim = c(0.5, 0.5, 5)), 3.5)
  expect_equal(lesion_thickness(mask, 1, pixdim = c(1, 1, 5)), 0)
})

test_that("contusion_progression() needs and applies a definition", {
  expect_error(contusion_progression(10, 13))
  expect_equal(
    as.vector(contusion_progression(c(10, 10, 0, 0, NA), c(13, 12.9, 2, 0, 1),
                                    "pct30")),
    c(TRUE, FALSE, TRUE, FALSE, NA)
  )
  res <- contusion_progression(10, 10.1, "any")
  expect_true(res)
  expect_match(attr(res, "definition"), "any increase")
  both <- list(relative = 0.3, absolute = 5, rule = "both")
  expect_false(contusion_progression(10, 14, both))
  expect_true(contusion_progression(10, 15, both))
  either <- list(relative = 0.3, absolute = 5)
  expect_true(contusion_progression(100, 106, either))
  expect_error(contusion_progression(1, 2, "pct50"),
               class = "tbimagR_error_input")
  expect_error(contusion_progression(1, 2, list(rule = "both")),
               class = "tbimagR_error_input")
})

test_that("lesion_change() gives absolute and relative change", {
  res <- lesion_change(c(10, 0), c(13, 2))
  expect_equal(res$change_ml, c(3, 2))
  expect_equal(res$change_pct, c(30, NA))
})

test_that("lesion_volumes() refuses non-integer mask values", {
  m <- array(0, c(10, 10, 3))
  m[1:2, 1:2, 1] <- 2.5
  expect_error(lesion_volumes(m, pixdim = c(1, 1, 1)), class = "tbimagR_error_input")
})

test_that("contusion_progression() presets, strict rule and new lesions", {
  expect_equal(as.vector(contusion_progression(c(10, 10, 10), c(13.3, 13.2, 16.5),
                                               "pct33_or_6ml")), c(TRUE, FALSE, TRUE))
  expect_equal(as.vector(contusion_progression(0, c(0.01, 7), "pct33_or_6ml")),
               c(FALSE, TRUE))
  expect_true(contusion_progression(0, 0.01, "pct33"))
  expect_false(contusion_progression(0, 4, "abs5"))
  d <- list(relative = 0.3, strict = TRUE)
  expect_false(contusion_progression(10, 13, d))
  expect_true(contusion_progression(10, 13, list(relative = 0.3)))
  expect_match(attr(contusion_progression(10, 13, d), "definition"), ">")
  expect_error(contusion_progression(1, 2, "nope"), class = "tbimagR_error_input")
})
