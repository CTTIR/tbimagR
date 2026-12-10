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
