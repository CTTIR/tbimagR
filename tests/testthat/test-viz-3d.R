mesh_signed_volume <- function(mesh, label = NULL) {
  tt <- mesh$triangles
  if (!is.null(label)) tt <- tt[mesh$label == label, , drop = FALSE]
  if (!nrow(tt)) return(0)
  a <- mesh$vertices[tt[, 1L], , drop = FALSE]
  b <- mesh$vertices[tt[, 2L], , drop = FALSE]
  c <- mesh$vertices[tt[, 3L], , drop = FALSE]
  cross <- cbind(b[, 2L] * c[, 3L] - b[, 3L] * c[, 2L],
                  b[, 3L] * c[, 1L] - b[, 1L] * c[, 3L],
                  b[, 1L] * c[, 2L] - b[, 2L] * c[, 1L])
  sum(rowSums(a * cross)) / 6
}

test_that("a boundary voxel has a closed outward half-voxel mesh", {
  x <- array(0L, c(3, 4, 5)); x[1, 1, 1] <- 1L
  a <- diag(c(2, 3, 4, 1)); a[1:3, 4] <- c(10, -20, 30)
  m <- lesion_mesh(as_tbi_image(x, affine = a))
  expect_s3_class(m, "tbi_mesh")
  expect_equal(nrow(m$vertices), 8L)
  expect_equal(nrow(m$triangles), 12L)
  expect_equal(unname(apply(m$vertices, 2, range)),
               rbind(c(9, -21.5, 28), c(11, -18.5, 32)))
  expect_equal(mesh_signed_volume(m), 24, tolerance = 1e-8)
  expect_equal(m$summary$volume_ml, .024)
  expect_false(m$smoothed)
  expect_false(m$simplified)
  # Each topological edge belongs to precisely two triangles.
  t <- m$triangles
  edges <- rbind(t[, 1:2], t[, 2:3], t[, c(1, 3)])
  edges <- apply(edges, 1, function(e) paste(sort(e), collapse = ":"))
  expect_true(all(table(edges) == 2L))
})

test_that("world geometry and outward volume survive permutations and reflections", {
  x <- array(0L, c(3, 4, 5)); x[1:2, 2:3, 4:5] <- 2L
  permutations <- list(c(1, 2, 3), c(1, 3, 2), c(2, 1, 3),
                       c(2, 3, 1), c(3, 1, 2), c(3, 2, 1))
  signs <- as.matrix(expand.grid(rep(list(c(-1, 1)), 3)))
  for (p in permutations) for (i in seq_len(nrow(signs))) {
    a <- diag(4)
    a[1:3, 1:3] <- diag(3)[, p] %*% diag(signs[i, ] * c(2, 3, 4))
    a[1:3, 4] <- c(11, -17, 29)
    im <- as_tbi_image(x, affine = a)
    m <- lesion_mesh(im)
    expect_equal(mesh_signed_volume(m), 8 * 24, tolerance = 1e-7)
    expect_equal(m$summary$volume_ml, .192)
    centre <- colMeans(m$vertices)
    expected <- as.vector(a %*% c(.5, 1.5, 3.5, 1))[1:3]
    expect_equal(unname(centre), expected, tolerance = 1e-8)
    expect_identical(im$data, x)
  }
})

test_that("shear and translation affect vertices but not voxel volume", {
  x <- array(1L, c(2, 3, 4))
  a <- diag(c(2, 3, 4, 1)); a[1, 3] <- 1.7; a[2, 3] <- .6
  a[1:3, 4] <- c(-40, 15, 22)
  m <- lesion_mesh(as_tbi_image(x, affine = a))
  expect_equal(mesh_signed_volume(m), 24 * 24, tolerance = 1e-7)
  expect_equal(m$summary$volume_ml, .576)
})

test_that("classes and disconnected components retain identity and volume", {
  x <- array(0L, c(5, 5, 5)); x[1:2, 1, 1] <- 1L
  x[5, 5, 5] <- 1L; x[2, 2, 1] <- 2L
  m <- lesion_mesh(x, pixdim = c(1, 1, 1))
  expect_equal(m$summary$n_voxels, c(3, 1))
  expect_equal(sort(unique(m$component[m$label == 1])), c(1L, 2L))
  expect_equal(mesh_signed_volume(m, 1), 3)
  expect_equal(mesh_signed_volume(m, 2), 1)
  selected <- lesion_mesh(x, select = 2L, pixdim = c(1, 1, 1))
  expect_true(all(selected$label == 2L))
  expect_equal(selected$summary$volume_ml, .001)
})

test_that("empty meshes and explicit geometry limits are handled", {
  e <- lesion_mesh(array(0L, c(2, 2, 2)), pixdim = c(1, 1, 1))
  expect_equal(dim(e$vertices), c(0L, 3L))
  expect_equal(dim(e$triangles), c(0L, 3L))
  expect_s3_class(plot_lesion_3d(e), "ggplot")
  expect_error(lesion_mesh(array(1L, c(1, 1, 1)), pixdim = c(1, 1, 1), max_triangles = 10),
               "exceeds")
  expect_error(lesion_mesh(array(NA_real_, c(2, 2, 2)), pixdim = c(1, 1, 1)), "finite")
  expect_error(lesion_mesh(array(.5, c(2, 2, 2)), pixdim = c(1, 1, 1)), "integer")
  m <- lesion_mesh(array(1L, c(1, 1, 1)), pixdim = c(1, 1, 1))
  expect_error(plot_lesion_3d(m, elevation = 90), "elevation")
  expect_error(plot_lesion_3d(m, opacity = -1), "opacities")
  expect_s3_class(plot_lesion_3d(m), "ggplot")
  expect_gt(nrow(plot_lesion_3d(m)$data), 0)
})

test_that("viewer payload preserves geometry and quantization bounds", {
  skip_if_not_installed("htmlwidgets")
  skip_if_not_installed("htmltools")
  skip_if_not_installed("jsonlite")
  x <- as_tbi_image(array(seq(-1000, 1000, length.out = 24), c(2, 3, 4)),
                     pixdim = c(1, 2, 3))
  m <- as_tbi_image(array(1L, c(2, 3, 4)), affine = x$affine)
  w <- view_lesions(x, m)
  expect_s3_class(w, "htmlwidget")
  expect_equal(w$x$dims, c(2L, 3L, 4L))
  expect_equal(w$x$affine, unname(x$affine))
  raw <- jsonlite::base64_dec(w$x$intensity)
  q <- readBin(raw, "integer", n = 24, size = 2L, signed = FALSE, endian = "little")
  decoded <- w$x$intensity_min + q * w$x$intensity_step
  expect_lte(max(abs(decoded - as.vector(x$data))), w$x$intensity_step / 2 + 1e-9)
  expect_equal(w$x$classes[[1]]$volume_ml, .144)
  expect_length(w$x$mesh$triangles, 3 * nrow(lesion_mesh(m)$triangles))
  expect_true(length(w$prepend) > 0)
  bad <- m; bad$affine[1, 4] <- 100
  expect_error(view_lesions(x, bad), "same physical grid")
  expect_error(view_lesions(x, m, max_voxels = 10), "payload budget")
})
