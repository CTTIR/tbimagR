test_that("published CT category boundaries match independent numerical fixtures", {
  cases <- utils::read.csv(test_path("fixtures", "ct-score-boundaries.csv"))
  expect_equal(as.character(score_marshall(data = cases)), cases$marshall_expected)
  expect_equal(score_rotterdam(cases$cisterns, cases$midline_shift_mm,
                                edh = TRUE, ivh_or_tsah = FALSE),
               cases$rotterdam_expected)
})

test_that("published Stockholm components retain the 5 mm boundary", {
  # Thelin et al. (2017), Table 1: constructed cases using its listed bins.
  expect_equal(stockholm_tsah_score(c(0, 1, 5, 5.001), basal_mm = 0, ivh = FALSE),
               c(0L, 1L, 1L, 2L))
  expect_equal(stockholm_tsah_score(5, 5, TRUE), 4L)
  expect_equal(stockholm_tsah_score(5.001, 5.001, TRUE), 6L)
  expect_equal(score_stockholm(10, 4, FALSE, TRUE, TRUE), 6)
})

test_that("published Helsinki component examples reproduce independently summed points", {
  # Thelin et al. (2017), Table 1; each row isolates a listed component.
  expected <- c(0L, 2L, 2L, -3L, 2L, 3L, 1L, 5L, 14L)
  expect_equal(score_helsinki(
    sdh = c(FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE),
    ich = c(FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE),
    edh = c(FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE),
    mass_gt25 = c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE),
    ivh = c(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, TRUE),
    cisterns = c(rep("present", 6), "compressed", "absent", "absent")), expected)
})
