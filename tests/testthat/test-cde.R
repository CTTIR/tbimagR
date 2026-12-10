test_that("cde_dictionary() maps every reader column to a CDE concept", {
  d <- cde_dictionary()
  expect_s3_class(d, "tbl_df")
  expect_true(all(c("name", "cde_concept", "unit") %in% names(d)))
  expect_false(anyDuplicated(d$name) > 0)
  expect_true(all(nzchar(d$cde_concept)))
  scored <- c("edh", "sdh", "ich", "ivh", "midline_shift_mm", "cisterns", "mass_ml")
  expect_true(all(scored %in% d$name))
})
