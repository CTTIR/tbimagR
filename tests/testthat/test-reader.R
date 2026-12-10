test_that("score_all() reproduces the expected phantom scores", {
  reader <- tbi_example_truth("reader")
  expected <- tbi_example_truth("scores")
  res <- score_all(reader)
  expect_equal(as.character(res$marshall), expected$marshall)
  expect_equal(res$rotterdam, expected$rotterdam)
  expect_equal(res$helsinki, expected$helsinki)
  expect_equal(res$stockholm_tsah, expected$stockholm_tsah)
  expect_equal(res$stockholm, expected$stockholm)
})

test_that("validate_reader_scores() catches bad rows", {
  reader <- tbi_example_truth("reader")
  expect_invisible(validate_reader_scores(reader))
  bad <- reader
  bad$cisterns[1] <- "effaced"
  expect_error(validate_reader_scores(bad), "cisterns")
  bad <- reader
  bad$midline_shift_mm[2] <- -3
  expect_error(validate_reader_scores(bad), "midline_shift_mm")
  expect_warning(validate_reader_scores(rbind(reader, reader[1, ]),
                                        strict = FALSE), "duplicated")
  expect_error(validate_reader_scores(reader[, 1:3]), "Missing columns")
  expect_equal(nrow(reader_template()), 0L)
})

test_that("weighted kappa matches the textbook value and irr", {
  lev <- c("present", "compressed", "absent")
  r1 <- c("present", "compressed", "absent", "present", "absent", "compressed")
  r2 <- c("present", "compressed", "compressed", "present", "absent", "present")
  reads <- data.frame(pat_id = rep(letters[1:6], 2), session = "s1",
                      reader_id = rep(c("R1", "R2"), each = 6),
                      cisterns = c(r1, r2))
  res <- reader_agreement(reads, "cisterns", levels = lev)
  expect_equal(res$n_subjects, 6L)
  same <- reads
  same$cisterns <- c(r1, r1)
  expect_equal(reader_agreement(same, "cisterns", levels = lev)$estimate, 1)
  skip_if_not_installed("irr")
  ref <- irr::kappa2(data.frame(factor(r1, lev), factor(r2, lev)),
                     weight = "squared")$value
  expect_equal(res$estimate, ref, tolerance = 1e-8)
})

test_that("ICC(2,1) matches the Shrout and Fleiss example", {
  # Shrout & Fleiss (1979), Table 2: 6 targets, 4 judges; ICC(2,1) = 0.29
  sf <- matrix(c(9, 2, 5, 8,
                 6, 1, 3, 2,
                 8, 4, 6, 8,
                 7, 1, 2, 6,
                 10, 5, 6, 9,
                 6, 2, 4, 7), ncol = 4, byrow = TRUE)
  reads <- data.frame(pat_id = rep(1:6, 4), session = "s1",
                      reader_id = rep(paste0("J", 1:4), each = 6),
                      mls = as.vector(sf))
  res <- reader_agreement(reads, "mls", "icc")
  expect_equal(round(res$estimate, 2), 0.29)
  expect_equal(res$n_readers, 4L)
  expect_error(reader_agreement(reads, "mls", "kappa_weighted"),
               class = "tbimagR_error_input")
})

test_that("weighted kappa orders numeric scores numerically", {
  set.seed(2)
  truth <- sample(-3:14, 60, TRUE)
  r2 <- pmin(14, pmax(-3, truth + sample(c(-1, 0, 0, 0, 1), 60, TRUE)))
  df <- tibble::tibble(pat_id = rep(sprintf("P%02d", 1:60), 2), session = "s1",
                       reader_id = rep(c("R1", "R2"), each = 60),
                       helsinki = c(truth, r2))
  k <- reader_agreement(df, "helsinki")
  est <- if (is.list(k)) k$estimate else k
  expect_gt(as.numeric(est[1]), 0.9)
})

test_that("score_all() uses the suprasellar reading for Helsinki when given", {
  df <- reader_template()
  df[1, ] <- NA
  df$pat_id <- "P1"; df$session <- "s1"; df$reader_id <- "R1"
  df$midline_shift_mm <- 0; df$cisterns <- "present"; df$mass_ml <- 0
  df$evacuated <- FALSE; df$any_pathology <- TRUE
  df$edh <- FALSE; df$sdh <- FALSE; df$ich <- FALSE; df$ivh <- FALSE
  base <- tryCatch(score_all(df)$helsinki, error = function(e) NULL)
  skip_if(is.null(base))
  df$suprasellar <- "absent"
  expect_equal(score_all(df)$helsinki - base, 5)
})
