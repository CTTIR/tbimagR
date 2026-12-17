test_that("explicit QC keeps every denominator and excludes pending cases", {
  reg <- data.frame(pat_id = c("001", "002", "003"), session = "01")
  qc <- data.frame(pat_id = c("001", "002"), session = "01",
                   seg_type = "lesion", quality = c("good", "failed"))
  out <- apply_qc(reg, qc, "lesion")
  expect_equal(out$included$pat_id, "001")
  expect_equal(out$summary, tibble::tibble(attempted = 3L, included = 1L, excluded = 2L, pending = 1L))
  expect_equal(out$excluded$qc_reason, c("quality_excluded", "pending"))
  expect_error(apply_qc(reg, rbind(qc, qc[1, ]), "lesion"), class = "tbimagR_error_input")
  qc$quality[1] <- "excellent"
  expect_error(apply_qc(reg, qc, "lesion"), class = "tbimagR_error_input")
})

test_that("rater selection resolves disagreement without changing the denominator", {
  reg <- data.frame(pat_id = c("A", "B", "C"), session = "s1")
  qc <- data.frame(pat_id = c("A", "A", "B", "C"), session = "s1",
                   seg_type = c("lesion", "lesion", "lesion", "brain"),
                   quality = c("poor", "good", "acceptable", "good"),
                   rater = c("first", "second", "second", "second"))
  expect_error(apply_qc(reg, qc, "lesion"), class = "tbimagR_error_input")
  out <- apply_qc(reg, qc, "lesion", rater = "second", accepted = "good")
  expect_identical(out$decisions$pat_id, reg$pat_id)
  expect_identical(out$decisions$qc_quality, c("good", "acceptable", NA_character_))
  expect_identical(out$decisions$qc_reason,
                   c("accepted", "quality_excluded", "pending"))
  expect_equal(out$summary,
               tibble::tibble(attempted = 3L, included = 1L, excluded = 2L,
                              pending = 1L))
  absent <- apply_qc(reg, qc, "lesion", rater = "absent")
  expect_identical(absent$decisions$qc_reason, rep("pending", 3))
  expect_equal(absent$summary$pending, 3)
})

test_that("QC rejects incomplete identifiers and accidental result reuse", {
  reg <- data.frame(pat_id = "A", session = "s1")
  qc <- data.frame(pat_id = "A", session = "s1", seg_type = "lesion",
                   quality = "good")
  expect_error(apply_qc(reg["pat_id"], qc, "lesion"),
               class = "tbimagR_error_input")
  expect_error(apply_qc(reg, qc[setdiff(names(qc), "quality")], "lesion"),
               class = "tbimagR_error_input")
  decided <- apply_qc(reg, qc, "lesion")$decisions
  expect_error(apply_qc(decided, qc, "lesion"),
               class = "tbimagR_error_input")
  expect_error(apply_qc(reg, qc, "lesion", rater = "first"),
               class = "tbimagR_error_input")
  for (bad in list(NA_character_, "", "  ")) {
    invalid_reg <- reg
    invalid_reg$pat_id <- bad
    expect_error(apply_qc(invalid_reg, qc, "lesion"),
                 class = "tbimagR_error_input")
    invalid_qc <- qc
    invalid_qc$session <- bad
    expect_error(apply_qc(reg, invalid_qc, "lesion"),
                 class = "tbimagR_error_input")
  }
  expect_error(apply_qc(rbind(reg, reg), qc, "lesion"),
               class = "tbimagR_error_input")
  for (accepted in list(character(), NA_character_, "excellent", TRUE)) {
    expect_error(apply_qc(reg, qc, "lesion", accepted = accepted),
                 class = "tbimagR_error_input")
  }
})
