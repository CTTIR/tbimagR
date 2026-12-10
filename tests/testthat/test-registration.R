test_that("register_images() undoes the known head movement", {
  skip_if_not_installed("RNiftyReg")
  reg <- register_images(tbi_example("ct_marshall2_followup"),
                         tbi_example("ct_marshall2"))
  expect_s3_class(reg, "tbi_registration")
  expect_equal(dim(reg$image$data), c(96L, 114L, 48L))
  truth <- tbi_example_truth("movement")
  p <- affine_parameters(reg$affine)
  expect_equal(abs(unname(p$angles_deg)),
               abs(c(truth$rot_x_deg, truth$rot_y_deg, truth$rot_z_deg)),
               tolerance = 1.5 / 8)
  msgs <- paste(testthat::capture_messages(print(reg)), collapse = "")
  expect_match(msgs, "rigid registration with niftyreg")
  expect_match(msgs, "Rotation")

  m <- apply_transform(tbi_example("ct_marshall2_followup", "mask"), reg)
  expect_type(m$data, "integer")
  expect_setequal(unique(as.vector(m$data)), c(0L, 3L, 6L))
  v <- lesion_volumes(m)
  tv <- tbi_example_truth("volumes")
  tv <- tv[tv$variant == "marshall2_followup", ]
  expect_equal(v$volume_ml, tv$volume_ml, tolerance = 0.05)

  ch <- lesion_change_map(tbi_example("ct_marshall2", "mask"), m, label = 3)
  expect_gt(ch$summary$dice, 0.6)
  # the contusion grew: most of the baseline lesion is still there
  expect_lt(ch$summary$resolved_ml, 0.15 * ch$summary$baseline_ml)
  expect_gt(ch$summary$new_ml, 1.5)
})

test_that("register_longitudinal() aligns a series and carries masks", {
  skip_if_not_installed("RNiftyReg")
  series <- c("ses-01" = tbi_example("ct_marshall2"),
              "ses-02" = tbi_example("ct_marshall2_followup"))
  masks <- c("ses-01" = tbi_example("ct_marshall2", "mask"),
             "ses-02" = tbi_example("ct_marshall2_followup", "mask"))
  out <- withr::local_tempdir()
  long <- suppressMessages(register_longitudinal(series, masks,
                                                 output_dir = out))
  expect_equal(long$session, c("ses-01", "ses-02"))
  expect_equal(long$is_reference, c(TRUE, FALSE))
  expect_null(long$registration[[1]])
  expect_gt(long$rotation_deg[2], 6)
  expect_true(file.exists(file.path(out, "ses-02_space-ses-01_mask.nii.gz")))
  p <- contusion_progression(
    lesion_volumes(long$mask[[1]])$volume_ml[3],
    lesion_volumes(long$mask[[2]])$volume_ml[3], definition = "pct30")
  expect_true(as.vector(p))
  expect_error(register_longitudinal(unname(series)),
               class = "tbimagR_error_input")
  expect_error(register_longitudinal(series[1]),
               class = "tbimagR_error_input")
  expect_error(register_longitudinal(series, reference = "ses-09"),
               class = "tbimagR_error_input")
})

test_that("lesion_change_map() classifies voxels", {
  a <- array(0L, c(10, 10, 4)); a[2:5, 2:5, 2] <- 3L
  b <- array(0L, c(10, 10, 4)); b[4:7, 2:5, 2] <- 3L
  res <- lesion_change_map(a, b, label = 3, pixdim = c(1, 1, 1))
  expect_equal(sum(res$map$data == 2L), 8)
  expect_equal(sum(res$map$data == 1L), 8)
  expect_equal(sum(res$map$data == 3L), 8)
  expect_equal(res$summary$dice, 0.5)
  expect_equal(res$summary$change_ml, 0)
  expect_error(lesion_change_map(a, array(0L, c(5, 5, 5)), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})

test_that("affine_parameters() recovers angles and translation", {
  ang <- c(0.1, -0.05, 0.2)
  rx <- matrix(c(1, 0, 0, 0, cos(ang[1]), sin(ang[1]), 0, -sin(ang[1]), cos(ang[1])), 3)
  ry <- matrix(c(cos(ang[2]), 0, -sin(ang[2]), 0, 1, 0, sin(ang[2]), 0, cos(ang[2])), 3)
  rz <- matrix(c(cos(ang[3]), sin(ang[3]), 0, -sin(ang[3]), cos(ang[3]), 0, 0, 0, 1), 3)
  a <- diag(4)
  a[1:3, 1:3] <- rz %*% ry %*% rx
  a[1:3, 4] <- c(3, -4, 5)
  p <- affine_parameters(a)
  expect_equal(unname(p$angles_deg), ang * 180 / pi, tolerance = 1e-8)
  expect_equal(unname(p$translation_mm), c(3, -4, 5))
  expect_equal(unname(p$scales), c(1, 1, 1), tolerance = 1e-8)
})

test_that("apply_transform() checks its input", {
  expect_error(apply_transform(array(0, c(2, 2, 2)), list(), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})

test_that("resampled CT is air, not 0 HU, outside the field of view", {
  skip_if_not_installed("RNiftyReg")
  reg <- register_images(tbi_example("ct_marshall2_followup"),
                         tbi_example("ct_marshall2"))
  corner <- reg$image$data[1:3, 1:3, ]
  expect_true(all(corner < -900))
})

test_that("is_label_image() recognises many-label maps but not intensity images", {
  set.seed(1)
  lab <- array(0L, c(30, 30, 10))
  for (k in 1:40) {
    i <- sample(1:25, 1); j <- sample(1:25, 1)
    lab[i:(i + 4), j:(j + 4), ] <- k
  }
  expect_true(tbimagR:::is_label_image(lab))
  expect_true(tbimagR:::is_label_image(array(c(0L, 1L), c(2, 1, 1))))
  ct <- array(round(rnorm(9000, 30, 5)), c(30, 30, 10))
  expect_false(tbimagR:::is_label_image(ct))
  mri8 <- array(sample(0:255, 9000, TRUE), c(30, 30, 10))
  expect_false(tbimagR:::is_label_image(mri8))
  expect_false(tbimagR:::is_label_image(ct + 0.5))
})

test_that("register_longitudinal() refuses unnamed masks", {
  ct <- tbi_example("ct_marshall2")
  expect_error(register_longitudinal(c(a = ct, b = ct), masks = list(ct)),
               class = "tbimagR_error_input")
})

test_that("lesion_change_map() refuses masks on different grids", {
  a <- as_tbi_image(array(0L, c(5, 5, 5)), pixdim = c(1, 1, 1))
  b <- as_tbi_image(array(0L, c(5, 5, 5)), affine = diag(c(1, 1, 2, 1)))
  expect_error(lesion_change_map(a, b), class = "tbimagR_error_input")
})

test_that("validate_reader_scores() warnings carry a warning class", {
  df <- tibble::tibble(pat_id = c("A", "A"), session = "s1", reader_id = "R1")
  w <- tryCatch(validate_reader_scores(df, strict = FALSE),
                warning = function(w) w)
  if (inherits(w, "warning")) {
    expect_s3_class(w, "tbimagR_warning_input")
  } else {
    succeed()
  }
})

test_that("estimate_mm recovers the phantom movement on coarse copies", {
  skip_if_not_installed("RNiftyReg")
  base <- tbi_example("ct_marshall2")
  follow <- tbi_example("ct_marshall2_followup")
  full <- register_images(follow, base, type = "rigid")
  fast <- register_images(follow, base, type = "rigid", estimate_mm = 4)
  expect_equal(dim(fast$image$data), dim(read_image(base)$data))
  pf <- affine_parameters(full)
  pq <- affine_parameters(fast)
  # the phantom is already coarse (2 x 2 x 4 mm), so 4 mm halves it again
  expect_lt(max(abs(pf$angles_deg - pq$angles_deg)), 1.5)
  expect_lt(max(abs(pf$translation_mm - pq$translation_mm)), 1.5)
  m <- apply_transform(tbi_example("ct_marshall2_followup", "mask"), fast)
  expect_true(all(m$data == round(m$data)))
  expect_error(register_images(follow, base, estimate_mm = -1),
               class = "tbimagR_error_input")
})

test_that("downsample_image() keeps the world position of the volume", {
  img <- as_tbi_image(array(1, c(10, 10, 4)), affine = diag(c(0.5, 0.5, 2, 1)))
  d <- tbimagR:::downsample_image(img, 1)
  expect_equal(dim(d$data), c(5L, 5L, 4L))
  expect_equal(d$pixdim, c(1, 1, 2))
  # centre of the first coarse voxel = centre of the first 2 x 2 fine voxels
  expect_equal(voxel_to_world(d, c(1, 1, 1))[1, 1:2], c(x = 0.25, y = 0.25))
})
