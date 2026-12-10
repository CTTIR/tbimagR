test_that("score_marshall() applies the classes in order V to I", {
  tab <- data.frame(
    midline_shift_mm        = c(0,     2,     1,            7,       8,     3),
    cisterns      = c("present", "present", "compressed", "present",
                      "absent", "absent"),
    mass_ml       = c(0,     5,     10,           20,      60,    40),
    evacuated     = c(FALSE, FALSE, FALSE,        FALSE,   TRUE,  FALSE),
    any_pathology = c(FALSE, TRUE,  TRUE,         TRUE,    TRUE,  TRUE)
  )
  res <- score_marshall(data = tab)
  expect_equal(as.character(res), c("I", "II", "III", "IV", "V", "VI"))
  expect_false(is.ordered(res))
  expect_equal(levels(res), c("I", "II", "III", "IV", "V", "VI"))
})

test_that("score_marshall() handles missing inputs without guessing", {
  # Evacuated decides on its own
  expect_equal(as.character(score_marshall(NA, NA, NA, TRUE, NA)), "V")
  # Missing volume blocks the decision
  expect_true(is.na(score_marshall(2, "present", NA, FALSE, TRUE)))
  # Shift > 5 decides before the cisterns are needed
  expect_equal(as.character(score_marshall(7, NA, 0, FALSE, TRUE)), "IV")
  expect_true(is.na(score_marshall(2, NA, 0, FALSE, TRUE)))
  expect_true(is.na(score_marshall(2, "present", 0, FALSE, NA)))
  # Negative shift (direction) counts by its size
  expect_equal(as.character(score_marshall(-7, "present", 0, 0, 1)), "IV")
})

test_that("score_rotterdam() gives 1 and 6 for the extreme cases", {
  expect_identical(score_rotterdam("present", 0, TRUE, FALSE), 1L)
  expect_identical(score_rotterdam("absent", 8, FALSE, TRUE), 6L)
  # Epidural haematoma absent adds a point
  expect_identical(score_rotterdam("present", 0, FALSE, FALSE), 2L)
  expect_identical(score_rotterdam("compressed", 5, TRUE, TRUE), 3L)
  expect_true(is.na(score_rotterdam("present", NA, TRUE, FALSE)))
})

test_that("score_rotterdam() is vectorised with recycling", {
  res <- score_rotterdam(c("present", "compressed", "absent"), 0, TRUE, FALSE)
  expect_identical(res, c(1L, 2L, 3L))
  expect_error(
    score_rotterdam(c("present", "absent"), c(1, 2, 3), TRUE, FALSE),
    class = "tbimagR_error_input"
  )
  expect_error(score_rotterdam("open", 0, TRUE, FALSE),
               class = "tbimagR_error_input")
  expect_error(score_rotterdam("present", 0, "yes", FALSE),
               class = "tbimagR_error_input")
})

test_that("score_helsinki() covers its range of -3 to 14", {
  expect_identical(
    score_helsinki(sdh = TRUE, ich = TRUE, edh = FALSE, mass_gt25 = TRUE,
                   ivh = TRUE, cisterns = "absent"),
    14L
  )
  expect_identical(
    score_helsinki(sdh = FALSE, ich = FALSE, edh = TRUE, mass_gt25 = FALSE,
                   ivh = FALSE, cisterns = "present"),
    -3L
  )
  expect_identical(score_helsinki(1, 0, 0, 1, 0, "compressed"), 5L)
  expect_true(is.na(score_helsinki(1, 0, 0, NA, 0, "present")))
})

test_that("stockholm_tsah_score() uses the 1-5 mm and > 5 mm limits", {
  expect_identical(stockholm_tsah_score(0, 0, FALSE), 0L)
  expect_identical(stockholm_tsah_score(c(0.5, 5, 5.1), 0, FALSE),
                   c(1L, 1L, 2L))
  expect_identical(stockholm_tsah_score(6, 6, TRUE), 6L)
  expect_error(stockholm_tsah_score(-1, 0, FALSE),
               class = "tbimagR_error_input")
})

test_that("score_stockholm() matches the worked example", {
  # MLS 10 mm, tSAH 4, no EDH, DAI, no bilateral SDH: 1 + 2 + 1 + 1 = 5
  expect_equal(score_stockholm(10, 4, FALSE, TRUE, FALSE), 5)
  expect_equal(score_stockholm(0, 0, TRUE, FALSE, FALSE), 0)
  expect_equal(score_stockholm(c(0, 20), 2, FALSE, FALSE, TRUE), c(3, 5))
  expect_true(is.na(score_stockholm(NA, 2, FALSE, FALSE, FALSE)))
  expect_error(score_stockholm(0, 7, FALSE, FALSE, FALSE),
               class = "tbimagR_error_input")
})

test_that("score_fisher() grades the original scale", {
  res <- score_fisher(
    sah = c("none", "thin", "thick", "none", "thick", "thin"),
    ivh = c(FALSE, FALSE, FALSE, TRUE, TRUE, FALSE),
    ich = c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE)
  )
  expect_identical(res, c(1L, 2L, 3L, 4L, 3L, 4L))
  expect_true(is.na(score_fisher("thin", NA, FALSE)))
  expect_error(score_fisher("thin", FALSE), class = "tbimagR_error_input")
})

test_that("score_fisher(modified = TRUE) grades the modified scale", {
  res <- score_fisher(
    sah = c("none", "thin", "thin", "thick", "thick", "none"),
    ivh = c(FALSE, FALSE, TRUE, FALSE, TRUE, TRUE),
    modified = TRUE
  )
  expect_identical(res, c(0L, 1L, 2L, 3L, 4L, 2L))
  expect_true(is.na(score_fisher(NA, TRUE, modified = TRUE)))
})

test_that("score_graeb() sums the compartments of both versions", {
  expect_identical(score_graeb(lateral_left = 4, lateral_right = 4,
                               third = 2, fourth = 2), 12L)
  expect_identical(score_graeb(lateral_left = 0, lateral_right = 1,
                               third = c(0, 1), fourth = 0), c(1L, 2L))
  full <- score_graeb(
    lateral_left = 4, lateral_right = 4, occipital_left = 2,
    occipital_right = 2, temporal_left = 2, temporal_right = 2,
    third = 4, fourth = 4, expanded = 8, version = "modified"
  )
  expect_identical(full, 32L)
  expect_error(score_graeb(lateral_left = 5, lateral_right = 0, third = 0,
                           fourth = 0), class = "tbimagR_error_input")
  expect_error(score_graeb(lateral_left = 1, lateral_right = 0, third = 3,
                           fourth = 0), class = "tbimagR_error_input")
  expect_error(score_graeb(lateral_left = 1), class = "tbimagR_error_input")
  expect_error(score_graeb(lateral_left = 1, lateral_right = 0, third = 0,
                           fourth = 0, occipital_left = 1),
               class = "tbimagR_error_input")
  expect_true(is.na(score_graeb(lateral_left = NA, lateral_right = 0,
                                third = 0, fourth = 0)))
})

test_that("scores take their inputs from a data frame", {
  reads <- data.frame(
    cisterns = c("present", "absent"), midline_shift_mm = c(0, 8),
    edh = c(TRUE, FALSE), ivh_or_tsah = c(FALSE, TRUE)
  )
  expect_identical(score_rotterdam(data = reads), c(1L, 6L))
  # An argument in the call wins over the column
  expect_identical(score_rotterdam(midline_shift_mm = 0, data = reads), c(1L, 5L))
  expect_error(score_rotterdam(data = reads[, 1:2]),
               class = "tbimagR_error_input")
  expect_error(score_rotterdam(data = list(a = 1)),
               class = "tbimagR_error_input")
  g <- data.frame(lateral_left = 2, lateral_right = 2, third = 1, fourth = 0)
  expect_identical(score_graeb(data = g), 5L)
})

test_that("0/1 codes are accepted as flags", {
  expect_identical(score_rotterdam("present", 0, 1, 0), 1L)
  expect_error(score_rotterdam("present", 0, 2, 0),
               class = "tbimagR_error_input")
})
