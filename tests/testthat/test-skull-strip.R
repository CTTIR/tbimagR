test_that("ct_brain_mask() covers the brain and lesions but no bone or scalp", {
  for (n in c("ct_marshall2", "ct_marshall4", "ct_marshall6")) {
    ct <- read_image(tbi_example(n))
    les <- read_image(tbi_example(n, "mask"))
    b <- ct_brain_mask(ct)
    expect_s3_class(b, "tbi_image")
    expect_equal(dim(b$data), dim(ct$data))
    vol <- sum(b$data) * prod(ct$pixdim) / 1000
    expect_gt(vol, 1100)
    expect_lt(vol, 1700)
    expect_equal(sum(b$data == 1 & ct$data >= 300), 0)
    expect_equal(sum(b$data == 1 & ct$data < -50), 0)
    # every lesion voxel in the tissue range is inside the mask
    expect_equal(mean(b$data[les$data > 0 & ct$data <= 100] == 1), 1)
  }
})

test_that("skull_strip() blanks voxels outside the mask", {
  ct <- read_image(tbi_example("ct_marshall2"))
  b <- ct_brain_mask(ct)
  s <- skull_strip(ct, b, fill = -1024)
  expect_true(all(s$data[b$data == 0] == -1024))
  expect_equal(s$data[b$data == 1], ct$data[b$data == 1])
  expect_true(all(is.na(skull_strip(ct, b)$data[b$data == 0])))
  expect_error(skull_strip(ct, array(1L, c(2, 2, 2)), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})

test_that("ct_brain_mask() warns on an image without brain", {
  air <- array(-1000, c(20, 20, 10))
  expect_warning(m <- ct_brain_mask(air, pixdim = c(2, 2, 4)),
                 class = "tbimagR_warning_mask")
  expect_equal(sum(m$data), 0)
  expect_error(ct_brain_mask(air, brain_hu = c(100, 0), pixdim = c(1, 1, 1)),
               class = "tbimagR_error_input")
})

test_that("morphology helpers behave", {
  x <- array(FALSE, c(9, 9, 9))
  x[5, 5, 5] <- TRUE
  d <- tbimagR:::dilate_mask(x, c(1L, 1L, 1L))
  expect_equal(sum(d), 27)
  expect_equal(sum(tbimagR:::erode_mask(d, c(1L, 1L, 1L))), 1)
  hollow <- d
  hollow[5, 5, 5] <- FALSE
  expect_true(tbimagR:::fill_holes(hollow)[5, 5, 5])
  r <- tbimagR:::block_reduce(array(1:8, c(2, 2, 2)), c(2L, 2L, 2L))
  expect_equal(as.vector(r), 4.5)
})

test_that("refine_to_tissue grows by up to one block through tissue only", {
  block <- c(2L, 2L, 1L)
  coarse <- array(FALSE, c(6, 6, 6))
  coarse[2:5, 2:5, 2:5] <- TRUE
  full <- block_expand(coarse, block, c(12, 12, 6))
  expect_true(all(full[3:10, 3:10, 2:5]))
  tissue <- array(TRUE, c(12, 12, 6))
  tissue[11:12, , ] <- FALSE
  res <- refine_to_tissue(full, tissue, coarse, block)
  expect_true(res[1, 6, 3])        # two voxels along x
  expect_true(res[6, 1, 3])        # two voxels along y
  expect_false(res[6, 6, 1])       # no growth along z (block 1)
  expect_false(res[11, 6, 3])      # not into non-tissue
  expect_false(res[1, 1, 3])       # 6-neighbour steps: corner too far
  expect_true(all(res[full]))      # never shrinks
  expect_identical(refine_to_tissue(full, tissue, coarse, c(1L, 1L, 1L)),
                   full)
})

test_that("intracranial_components keeps large parts inside the skull", {
  core <- bone <- array(FALSE, c(30, 20, 4))
  bone[2:19, c(2, 19), ] <- TRUE
  bone[c(2, 19), 2:19, ] <- TRUE
  core[4:10, 3:18, ] <- TRUE       # largest part, inside the ring
  core[13:17, 4:10, ] <- TRUE      # second part, inside the ring
  core[22:28, 4:16, ] <- TRUE      # outside the ring (face, neck)
  res <- intracranial_components(core, bone)
  expect_true(all(res[4:10, 3:18, ]))
  expect_true(all(res[13:17, 4:10, ]))
  expect_false(any(res[22:28, , ]))
  expect_identical(intracranial_components(core, array(FALSE, dim(core))),
                   largest_component(core) | FALSE)
})

test_that("fill_holes_2d fills enclosed background only", {
  m <- matrix(FALSE, 7, 7)
  m[2:6, c(2, 6)] <- TRUE
  m[c(2, 6), 2:6] <- TRUE
  f <- fill_holes_2d(m)
  expect_true(all(f[3:5, 3:5]))
  expect_false(f[1, 1])
})
