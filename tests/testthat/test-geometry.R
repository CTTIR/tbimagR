test_that("compute_midline_shift() is signed towards the patient's right", {
  expect_equal(compute_midline_shift(c(0, 100, 0), c(0, -100, 0), c(7, 0, 0)), 7)
  expect_equal(compute_midline_shift(c(0, 100, 0), c(0, -100, 0), c(-4, 0, 0)), -4)
  # z differences do not matter
  expect_equal(compute_midline_shift(c(0, 100, 0), c(0, -100, 20), c(3, 10, 5)), 3)
})

test_that("compute_midline_shift() handles a tilted midline", {
  # midline rotated by 45 degrees; septum 5 mm off it
  a <- c(50, 50, 0)
  p <- c(-50, -50, 0)
  s <- c(5 / sqrt(2), -5 / sqrt(2), 0)
  expect_equal(compute_midline_shift(a, p, s), 5)
})

test_that("compute_midline_shift() converts voxel coordinates", {
  img <- as_tbi_image(array(0, c(100, 100, 10)), pixdim = c(0.5, 0.5, 5))
  out <- compute_midline_shift(c(50, 90, 5), c(50, 10, 5), c(64, 50, 5),
                               img = img, space = "voxel")
  expect_equal(out, 7)
  expect_error(compute_midline_shift(c(1, 2, 3), c(1, 0, 3), c(2, 2, 2),
                                     space = "voxel"),
               class = "tbimagR_error_input")
})

test_that("compute_midline_shift() is vectorised over rows", {
  s <- rbind(c(7, 0, 0), c(-2, 0, 0), c(NA, 0, 0))
  expect_equal(compute_midline_shift(c(0, 100, 0), c(0, -100, 0), s),
               c(7, -2, NA))
  expect_true(is.na(compute_midline_shift(c(0, 0, 0), c(0, 0, 0), c(1, 1, 1))))
})

test_that("midline_shift_from_landmarks() works per patient and session", {
  lm <- tibble::tribble(
    ~pat_id, ~session, ~landmark, ~x, ~y, ~z, ~space,
    "A", "s1", "midline_anterior", 0, 90, 10, "world",
    "A", "s1", "midline_posterior", 0, -100, 10, "world",
    "A", "s1", "septum_pellucidum", -7, 5, 12, "world",
    "B", "s1", "midline_anterior", 0, 90, 10, "world",
    "B", "s1", "septum_pellucidum", 2, 5, 12, "world"
  )
  res <- midline_shift_from_landmarks(lm)
  expect_equal(res$midline_shift_mm, c(-7, NA))
  expect_named(landmarks_template(),
               c("pat_id", "session", "landmark", "x", "y", "z", "space"))
  expect_error(midline_shift_from_landmarks(lm[, 1:3]),
               class = "tbimagR_error_input")
})

test_that("ventricular indices are ratios", {
  expect_equal(compute_evans_index(30, 100), 0.3)
  expect_equal(compute_bicaudate_index(c(15, 10), 120), c(0.125, 10 / 120))
  expect_true(is.na(compute_evans_index(30, 0)))
})
