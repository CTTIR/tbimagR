test_that("reader agreement counts complete item pairs and rejects duplicates", {
  d <- data.frame(pat_id = rep(c("A", "B", "C"), 2), session = "s1",
                  reader_id = rep(c("r1", "r2"), each = 3),
                  score = c(1, 2, 3, 1, NA, 3))
  for (method in c("kappa_weighted", "icc")) {
    out <- reader_agreement(d, "score", method)
    expect_equal(out$n_subjects, 2L)
    expect_equal(out$n_excluded, 1L)
    expect_equal(out$n_total, 3L)
  }
  expect_error(reader_agreement(rbind(d, d[1, ]), "score"), "[Dd]uplicat")
  d$reader_id[1] <- NA_character_
  expect_error(reader_agreement(d, "score"), "reader_id")
})

test_that("nominal agreement and item types have explicit contracts", {
  d <- data.frame(pat_id = rep(letters[1:4], 2), session = "s1",
                  reader_id = rep(c("r1", "r2"), each = 4),
                  marshall = factor(c("I", "II", "V", "VI", "I", "II", "VI", "V"),
                                    levels = c("I", "II", "III", "IV", "V", "VI")))
  out <- reader_agreement(d, "marshall")
  expect_equal(out$method, "kappa")
  expect_equal(out$estimate, 1 / 3)
  expect_error(reader_agreement(d, "marshall", "icc"), "numeric")
  expect_error(reader_agreement(d, "marshall", "kappa_weighted"), "order")
  expect_error(reader_agreement(d, "marshall", "kappa", levels = c("I", "II")), "levels")
  expect_false(is.ordered(score_marshall(0, "present", 0, FALSE, TRUE)))
})

test_that("mask removal receipt reconciles clipping and component filtering", {
  m <- array(0L, c(6, 6, 3))
  m[2:3, 2, 2] <- 3L
  m[5, 5, 2] <- 3L
  m[1, 1, 1] <- 5L
  brain <- array(1L, dim(m))
  brain[1, 1, 1] <- 0L
  brain[5, 5, 2] <- 0L
  out <- clean_lesion_mask(m, min_ml = 0.003, brain_mask = brain,
                           pixdim = c(1, 1, 1))
  receipt <- attr(out, "removed")
  expect_equal(sum(receipt$volume_removed_ml), 0.004)
  expect_equal(sum(receipt$volume_clipped_ml), 0.002)
  expect_equal(sum(receipt$volume_filtered_ml), 0.002)
  expect_equal(receipt$volume_removed_ml,
               receipt$volume_clipped_ml + receipt$volume_filtered_ml)
  expect_true(5L %in% receipt$label)
  expect_error(clean_lesion_mask(m, min_ml = Inf, pixdim = c(1, 1, 1)), "finite")
})

test_that("registry validates identifier, date and numeric domains", {
  d <- data.frame(pat_id = "P1", session = "s1", study_date = "2024-02-29", modality = "CT")
  expect_invisible(validate_registry(d))
  for (field in c("pat_id", "session")) {
    bad <- d; bad[[field]] <- NA_character_
    expect_error(validate_registry(bad), field)
    bad[[field]] <- "   "
    expect_error(validate_registry(bad), field)
  }
  for (value in c("not-a-date", "2023-02-29", "2024-13-01", "2024-01-01junk")) {
    bad <- d; bad$study_date <- value
    expect_error(validate_registry(bad), "study_date")
  }
  bad <- d; bad$days_post_trauma <- Inf
  expect_error(validate_registry(bad), "finite")
  bad <- d; bad$artifact_grade <- 1.5
  expect_error(validate_registry(bad), "artifact_grade")
})

test_that("progression rejects invalid volumes and definition parameters", {
  for (value in c(-1, Inf, -Inf)) {
    expect_error(contusion_progression(value, 1, "any"), "finite|negative")
    expect_error(lesion_change(1, value), "finite|negative")
    expect_error(contusion_progression(1, 2, list(relative = value)), "relative")
  }
  expect_error(contusion_progression(1, 2, list(absolute = c(1, 2))), "absolute")
  expect_error(contusion_progression(1, 2, list(relative = 0.3, strict = NA)), "strict")
  expect_equal(nrow(lesion_change(numeric(), 1)), 0L)
  expect_true(is.na(contusion_progression(NA, 1, "any")))
})

test_that("requested wrapper sidecars must exist before reuse and after execution", {
  dir <- withr::local_tempdir()
  input <- touch(file.path(dir, "scan.nii.gz"))
  touch(file.path(dir, "scan_brain.nii.gz"), file.path(dir, "scan_synthseg.nii.gz"))
  rec <- local_fake_tools()
  expect_error(synthstrip_brain(input, verbose = FALSE), "receipt")
  out <- synthstrip_brain(input, verbose = FALSE, overwrite = TRUE)
  expect_length(rec$calls, 1)
  expect_true(file.exists(attr(out, "mask")))
  expect_error(synthseg_parcellate(input, verbose = FALSE), "receipt")
  out <- synthseg_parcellate(input, verbose = FALSE, overwrite = TRUE)
  expect_length(rec$calls, 2)
  expect_true(file.exists(attr(out, "volumes")))
  unlink(attr(out, "volumes"))
  local_fake_tools(write = FALSE)
  expect_warning(out <- synthseg_parcellate(input, verbose = FALSE, overwrite = TRUE), "did not write")
  expect_true(is.na(out))
})

test_that("surface distances agree with independent brute force in world coordinates", {
  p <- rbind(c(0, 0, 0), c(1, 2, 4), c(-3, 2, 7), c(8, -2, 0))
  q <- rbind(c(1, 0, 0), c(1, 3, 2), c(9, -3, 1))
  expected <- vapply(seq_len(nrow(p)), function(i) {
    min(sqrt(rowSums(sweep(q, 2, p[i, ], "-")^2)))
  }, numeric(1))
  expect_equal(tbimagR:::surface_distance(p, q), expected, tolerance = 1e-12)
  a <- array(0L, c(5, 5, 5)); a[2:4, 2:4, 2:4] <- 1L
  r <- segmentation_agreement(a, a, max_points = 5, pixdim = c(1, 1, 1))
  expect_true(r$surface_approximate)
  expect_equal(r$surface_points_a, 5L)
  expect_equal(r$surface_total_a, 26L)
  expect_match(r$surface_method, "voxel")
  for (value in c(0, -1, NA, 1.5)) {
    expect_error(segmentation_agreement(a, a, max_points = value, pixdim = c(1, 1, 1)), "max_points")
  }
})

test_that("surface metrics use the full affine and identify exact samples", {
  a <- array(0L, c(4, 4, 4)); b <- a
  a[2, 2, 2] <- 1L; b[3, 2, 2] <- 1L
  affine <- rbind(c(2, 0, 0, 5), c(1, 3, 0, -7), c(0, 0, 4, 9), c(0, 0, 0, 1))
  out <- segmentation_agreement(as_tbi_image(a, affine = affine),
                                 as_tbi_image(b, affine = affine), max_points = Inf)
  expect_equal(out$hd_mm, sqrt(5))
  expect_equal(out$volume_a_ml, 0.024)
  expect_false(out$surface_approximate)
})

test_that("wrapper receipts reject changed inputs, parameters and outputs", {
  dir <- withr::local_tempdir()
  input <- touch(file.path(dir, "scan.nii.gz"))
  rec <- local_fake_tools()
  out <- blastct_segment(input, verbose = FALSE)
  receipt <- readRDS(paste0(out, ".tbimagr-run.rds"))
  expect_identical(receipt$status, "complete")
  expect_equal(length(receipt$request$inputs), 1)
  expect_equal(length(receipt$outputs), 1)
  blastct_segment(input, verbose = FALSE)
  expect_length(rec$calls, 1)
  expect_error(blastct_segment(input, ensemble = TRUE, verbose = FALSE), "receipt")
  writeLines("changed input", input)
  expect_error(blastct_segment(input, verbose = FALSE), "receipt")
  blastct_segment(input, overwrite = TRUE, verbose = FALSE)
  writeLines("truncated output", out)
  expect_error(blastct_segment(input, verbose = FALSE), "receipt")
  expect_error(blastct_segment(input, output = input, overwrite = TRUE, verbose = FALSE), "input")
})

test_that("tool identity changes invalidate a completed receipt", {
  dir <- withr::local_tempdir()
  input <- touch(file.path(dir, "input.nii.gz"))
  output <- touch(file.path(dir, "output.nii.gz"))
  local_mocked_bindings(find_tool = function(...) "")
  request <- tbimagR:::tool_request("example-tool", "--option", input)
  request$version <- "1.0"; request$executable_md5 <- "original"
  tbimagR:::write_tool_receipt(request, output, list(exit_code = 0L))
  expect_true(tbimagR:::reuse_output(output, FALSE, FALSE, request))
  changed <- request; changed$version <- "2.0"
  expect_error(tbimagR:::reuse_output(output, FALSE, FALSE, changed), "receipt")
  changed <- request; changed$executable_md5 <- "replacement"
  expect_error(tbimagR:::reuse_output(output, FALSE, FALSE, changed), "receipt")
})

test_that("validation receipts retain every attempted case and source checksum", {
  dir <- withr::local_tempdir()
  source <- file.path(dir, "synthetic-source.txt")
  writeLines("synthetic fixture only", source)
  outdir <- file.path(dir, "run")
  fun <- function(x) {
    if (x == "bad") stop("deliberate fixture failure")
    if (x == "empty") return(NULL)
    data.frame(value = nchar(x))
  }
  run <- tbimagR:::run_validation_cases(c("good", "bad", "empty", "good2"), fun,
                                        source, "synthetic", source, "fixture",
                                        expected_cases = 5L, output_dir = outdir)
  expect_equal(run$receipt$counts$available, 4L)
  expect_equal(run$receipt$counts$attempted, 4L)
  expect_equal(run$receipt$counts$succeeded, 2L)
  expect_equal(run$receipt$counts$failed, 1L)
  expect_equal(run$receipt$counts$skipped, 1L)
  expect_equal(nrow(run$cases), 4L)
  expect_equal(nrow(run$data), 2L)
  expect_identical(run$receipt$source_md5, unname(tools::md5sum(source)))
  expect_true(file.exists(file.path(outdir, "cases.csv")))
  expect_true(file.exists(file.path(outdir, "run-receipt.rds")))
  expect_false(run$receipt$all_cases_succeeded)
  expect_error(tbimagR:::run_validation_cases("good", fun, source, "synthetic",
                                             source, "fixture", output_dir = outdir), "new or empty")
})

test_that("validation cannot silently qualify incomplete runs or escape extraction", {
  run <- list(receipt = list(counts = list(failed = 1L, available = 3L, expected = 3L)),
               output_dir = "synthetic-results")
  expect_error(tbimagR:::finish_validation_run(run), class = "tbimagR_error_validation")
  run$receipt$counts$failed <- 0L
  expect_invisible(tbimagR:::finish_validation_run(run))
  run$receipt$counts$available <- 2L
  expect_error(tbimagR:::finish_validation_run(run), class = "tbimagR_error_validation")
  for (p in c("../outside", "/absolute", "x/../../outside", "C:\\outside")) {
    expect_error(tbimagR:::check_validation_members(p), "relative paths")
  }
  expect_invisible(tbimagR:::check_validation_members("dataset/case/mask.nii.gz"))
  expect_true(is.na(tbimagR:::validation_spearman(c(1, 1), c(2, 2))))
})

test_that("replacement runs cannot certify stale mask or volume sidecars", {
  dir <- withr::local_tempdir()
  input <- touch(file.path(dir, "scan.nii.gz"))
  local_fake_tools()
  old_brain <- synthstrip_brain(input, verbose = FALSE)
  old_seg <- synthseg_parcellate(input, verbose = FALSE)
  brain_receipt <- readBin(paste0(old_brain, ".tbimagr-run.rds"), "raw", n = 1e6)
  seg_receipt <- readBin(paste0(old_seg, ".tbimagr-run.rds"), "raw", n = 1e6)
  local_mocked_bindings(run_tool = function(cmd, args, ...) {
    primary <- if (cmd == "mri_synthstrip") arg_value(args, "-o") else arg_value(args, "--o")
    writeLines("fresh primary only", primary)
    list(exit_code = 0L)
  })
  expect_warning(brain <- synthstrip_brain(input, overwrite = TRUE, verbose = FALSE), "did not write")
  expect_true(is.na(brain))
  expect_equal(file.info(old_brain)$size, 0)
  expect_equal(file.info(attr(old_brain, "mask"))$size, 0)
  expect_identical(readBin(paste0(old_brain, ".tbimagr-run.rds"), "raw", n = 1e6), brain_receipt)
  expect_warning(seg <- synthseg_parcellate(input, overwrite = TRUE, verbose = FALSE), "did not write")
  expect_true(is.na(seg))
  expect_equal(file.info(old_seg)$size, 0)
  expect_equal(file.info(attr(old_seg, "volumes"))$size, 0)
  expect_identical(readBin(paste0(old_seg, ".tbimagr-run.rds"), "raw", n = 1e6), seg_receipt)
  expect_length(list.files(dir, pattern = "tbimagr-previous|tbimagr-lock", all.files = TRUE), 0)
})

test_that("replacement registration rolls back when transforms are missing", {
  dir <- withr::local_tempdir()
  moving <- touch(file.path(dir, "moving.nii.gz"))
  fixed <- touch(file.path(dir, "fixed.nii.gz"))
  local_fake_tools()
  previous <- ants_register(moving, fixed, type = "s", verbose = FALSE)
  receipt <- readRDS(paste0(previous, ".tbimagr-run.rds"))
  local_mocked_bindings(run_tool = function(cmd, args, ...) {
    writeLines("fresh warped image", paste0(arg_value(args, "-o"), "Warped.nii.gz"))
    list(exit_code = 0L)
  })
  expect_warning(out <- ants_register(moving, fixed, type = "s", overwrite = TRUE,
                                      verbose = FALSE), "did not write")
  expect_true(is.na(out))
  expect_true(all(file.exists(attr(previous, "transform"))))
  expect_equal(file.info(previous)$size, 0)
  expect_identical(readRDS(paste0(previous, ".tbimagr-run.rds")), receipt)
})

test_that("output transactions restore prior artifacts on exceptions and serialize writers", {
  dir <- withr::local_tempdir()
  input <- touch(file.path(dir, "input.nii.gz"))
  output <- file.path(dir, "output.nii.gz")
  writeLines("previous", output)
  local_mocked_bindings(find_tool = function(...) "")
  request <- tbimagR:::tool_request("example", character(), input)
  transaction <- tbimagR:::begin_tool_outputs(output, request)
  expect_false(file.exists(output))
  expect_error(tbimagR:::begin_tool_outputs(output, request), "Another run")
  expect_error(tbimagR:::begin_tool_outputs(c(file.path(dir, "other.nii.gz"), output), request), "Another run")
  writeLines("partial", output)
  tbimagR:::finish_tool_outputs(transaction)
  expect_identical(readLines(output), "previous")
  expect_false(dir.exists(paste0(output, ".tbimagr-lock")))
})

test_that("Python engine version changes invalidate receipts independently of Python", {
  dir <- withr::local_tempdir()
  input <- touch(file.path(dir, "input.nii.gz"))
  output <- touch(file.path(dir, "output.nii.gz"))
  local_mocked_bindings(find_tool = function(...) "",
                        python_distribution_version = function(...) "0.6.1")
  request <- tbimagR:::tool_request("python3", c("-I", "register_antspy.py"), input)
  expect_identical(request$runtime_versions, c(antspyx = "0.6.1"))
  tbimagR:::write_tool_receipt(request, output, list(exit_code = 0L))
  expect_true(tbimagR:::reuse_output(output, FALSE, FALSE, request))
  request$runtime_versions["antspyx"] <- "0.6.2"
  expect_error(tbimagR:::reuse_output(output, FALSE, FALSE, request), "receipt")
})
