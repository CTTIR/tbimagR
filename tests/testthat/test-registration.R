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
