test_that("classify_phase() uses the TBI hour limits", {
  ph <- classify_phase(c(0, 5.9, 6, 167.9, 168, 2159, 2160, NA))
  expect_equal(
    as.character(ph),
    c("hyperacute", "hyperacute", "acute", "acute", "subacute", "subacute",
      "chronic", NA)
  )
  expect_true(is.ordered(ph))
  expect_equal(levels(ph), c("hyperacute", "acute", "subacute", "chronic"))
})

test_that("classify_phase() takes other limits and checks them", {
  expect_equal(as.character(classify_phase(100, c(6, 72, 2160))), "subacute")
  expect_error(classify_phase(1, c(6, 5, 7)), class = "tbimagR_error_input")
  expect_warning(ph <- classify_phase(-1), class = "tbimagR_warning_input")
  expect_true(is.na(ph))
})

test_that("phase_from_days() leaves the day of injury unclassified", {
  expect_message(ph <- phase_from_days(c(0, 1, 30, 200)),
                 class = "tbimagR_message_phase")
  expect_equal(as.character(ph), c(NA, "acute", "subacute", "chronic"))
})

test_that("classify_artifact() maps grades", {
  expect_equal(as.character(classify_artifact(0:4)),
               c("none", "mild", "moderate", "severe", "non-evaluable"))
  expect_warning(classify_artifact(7), class = "tbimagR_warning_input")
})
