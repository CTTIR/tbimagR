test_that("the phantom masks reproduce the ground-truth volumes", {
  truth <- tbi_example_truth("volumes")
  for (v in unique(truth$variant)) {
    res <- lesion_volumes(tbi_example(paste0("ct_", v), "mask"))
    tv <- truth[truth$variant == v, ]
    expect_equal(res$volume_ml, tv$volume_ml, tolerance = 0.01)
  }
})

test_that("the phantoms are Marshall II, IV and VI by their volumes", {
  vol <- function(v, name) {
    res <- lesion_volumes(tbi_example(v, "mask"))
    res$largest_ml[res$name == name]
  }
  expect_lt(vol("ct_marshall4", "SDH"), 25)
  expect_gt(vol("ct_marshall6", "EDH"), 25)
})

test_that("the landmarks give the designed midline shift", {
  lm <- tbi_example_truth("landmarks")
  res <- midline_shift_from_landmarks(lm)
  expect_equal(res$midline_shift_mm, c(0, 7, -6))
})

test_that("the phantom CT has air, brain, blood and bone", {
  ct <- read_image(tbi_example("ct_marshall6"))
  mask <- read_image(tbi_example("ct_marshall6", "mask"))
  expect_equal(ct$pixdim, c(2, 2, 4))
  expect_lt(min(ct$data), -900)
  expect_gt(max(ct$data), 800)
  expect_gt(stats::median(ct$data[mask$data == 1]), 60)
  expect_lt(sum(file.size(list.files(
    system.file("extdata", package = "tbimagR"), recursive = TRUE,
    full.names = TRUE))) / 1e6, 5)
})

test_that("tbi_example() checks its arguments", {
  expect_error(tbi_example("ct_marshall9"))
  expect_error(tbi_example_truth("other"))
})
