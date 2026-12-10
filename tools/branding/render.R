# The tbimagR logo: a CTTIR v5 hex drawn entirely in R with the shared CTTIR
# renderer in R/ (primitives, palette, tokens). Family `clinical` (Okabe-Ito
# #D55E00), shared with scimagR and pressR; the silhouette tells them apart.
# Motif: an axial head CT with a crescent-shaped subdural haematoma and the
# midline pushed away from it.
#
#   Rscript tools/branding/render.R /path/to/review   # review copy
#   Rscript tools/branding/render.R --apply           # update man/figures
#
# Requires the installed JetBrains Mono ExtraBold for the name: the supplied
# v5 names are heavier than the bundled SemiBold cut, and ExtraBold is the
# closest measured match.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L || !nzchar(args)) stop("Supply an output directory or --apply.")
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
branding <- dirname(normalizePath(script, mustWork = TRUE))
repository <- dirname(dirname(branding))
Sys.setenv(CTTIR_FONTCONFIG = "off")
source(file.path(branding, "R", "cttir_hex.R"))
if (!capabilities("cairo")) stop("Cairo graphics are required.")

installed <- systemfonts::system_fonts()
if (!any(installed$family == "JetBrains Mono" & installed$style == "ExtraBold")) {
  stop("Install JetBrains Mono ExtraBold.")
}
name_font <- "JetBrains Mono ExtraBold"
cttir_name <- function(name, y = .049, max_width = .90, size = 34, colour = "#212121",
                       font = name_font) {
  repeat {
    g <- grid::textGrob(name, gp = grid::gpar(fontfamily = name_font, fontsize = size))
    if (grid::convertWidth(grid::grobWidth(g), "npc", valueOnly = TRUE) <= max_width ||
        size <= 12) break
    size <- size - .25
  }
  grid::grid.text(name, .5, y, gp = grid::gpar(fontfamily = name_font, fontsize = size,
                                               col = colour))
  invisible(size)
}

tbimagR_motif <- function(s, small = FALSE) {
  g <- cttir_primitives(s, small)
  a <- s$mid; p <- s$paper; l <- s$light; d <- s$deep
  t <- seq(0, 2 * pi, length.out = 160)
  ell <- function(x0, y0, rx, ry, fill, shadow = FALSE) {
    g$P(x0 + rx * cos(t), y0 + ry * sin(t), fill, shadow = shadow)
  }
  # An axial head CT: skull, brain, a crescent-shaped haematoma on one side,
  # and the midline displaced away from it (the measured midline shift).
  cx <- .50; cy <- .50
  ell(cx, cy, .33, .39, d, shadow = TRUE)          # skull
  ell(cx, cy, .285, .345, l)                       # brain
  # Crescent haematoma along the inner table on the image left.
  th <- seq(pi * .62, pi * 1.38, length.out = 60)
  outer_x <- cx + .285 * cos(th); outer_y <- cy + .345 * sin(th)
  inner_x <- cx + .20 * cos(rev(th)) + .035; inner_y <- cy + .30 * sin(rev(th))
  g$P(c(outer_x, inner_x), c(outer_y, inner_y), a, shadow = TRUE)
  # Ventricles, displaced to the right.
  shift <- .055
  if (!small) {
    # Frontal horns: two curved wedges either side of the septum.
    horn <- function(side) {
      u <- seq(0, 1, length.out = 30)
      xo <- cx + shift + side * (.018 + .085 * sin(pi * u * .9))
      yo <- cy + .15 - .24 * u
      xi <- cx + shift + side * (.018 + .03 * sin(pi * rev(u) * .9))
      g$P(c(xo, xi), c(yo, rev(yo)), p)
    }
    horn(-1); horn(1)
    # Ideal midline (dashed) and the shifted septum.
    g$L(c(cx, cx), cy + c(-.33, .33), d, 3, lty = 2)
  }
  g$L(cx + shift * c(0, 1, 1, 0), cy + c(.30, .12, -.06, -.26), a, if (small) 12 else 6)
}
v5_motif <- cttir_motif
cttir_motif <- function(name, s, small = FALSE) {
  if (name == "tbimagR") tbimagR_motif(s, small) else v5_motif(name, s, small)
}

output <- if (identical(args, "--apply")) tempfile("tbimagR-logo-") else args
dir.create(output, recursive = TRUE, showWarnings = FALSE)
font <- cttir_token("type", "brand_font")
for (mode in c("light", "dark", "mono")) for (layout in c("hex", "lockup")) {
  stem <- paste0(layout, if (mode == "light") "" else paste0("-", mode))
  d <- cttir_dimensions(layout)
  draw <- function() cttir_draw("tbimagR", "clinical", mode, layout)
  cttir_device(function() grDevices::svg(file.path(output, paste0(stem, ".svg")),
    width = d$width, height = d$height, bg = "transparent", family = font), draw)
  cttir_device(function() grDevices::png(file.path(output, paste0(stem, ".png")),
    width = 1600L, height = 1848L, res = 1600 / d$width, bg = "transparent",
    type = "cairo", antialias = "gray"), draw)
  cttir_device(function() grDevices::cairo_pdf(file.path(output, paste0(stem, ".pdf")),
    width = d$width, height = d$height, bg = "transparent", family = font), draw)
}
for (px in c(16L, 32L, 48L, 64L, 96L, 128L, 180L, 192L, 256L, 512L)) {
  cttir_device(function() grDevices::png(file.path(output, paste0("icon-", px, ".png")),
    width = px, height = px, res = px / 6, bg = "transparent", type = "cairo",
    antialias = "gray"), function() {
      grid::grid.newpage()
      grid::pushViewport(grid::viewport(width = sqrt(3) / 2, height = 1))
      cttir_draw("tbimagR", "clinical", mode = "dark", layout = "hex", small = TRUE,
                 newpage = FALSE)
      grid::popViewport()
    })
}

# favicon.ico with PNG frames, as in the other CTTIR packages.
ico_sizes <- c(16L, 32L, 48L, 256L)
ico_images <- lapply(ico_sizes, function(size) {
  path <- file.path(output, paste0("icon-", size, ".png"))
  readBin(path, "raw", n = file.info(path)$size)
})
con <- file(file.path(output, "favicon.ico"), "wb")
writeBin(as.integer(c(0, 1, length(ico_images))), con, size = 2L, endian = "little")
offset <- 6L + 16L * length(ico_images)
for (i in seq_along(ico_images)) {
  size <- if (ico_sizes[i] == 256L) 0L else ico_sizes[i]
  writeBin(as.raw(c(size, size, 0, 0)), con)
  writeBin(as.integer(c(1, 32)), con, size = 2L, endian = "little")
  writeBin(as.integer(c(length(ico_images[[i]]), offset)), con, size = 4L, endian = "little")
  offset <- offset + length(ico_images[[i]])
}
for (raw in ico_images) writeBin(raw, con)
close(con)

if (identical(args, "--apply")) {
  map <- utils::read.csv(file.path(branding, "assets.csv"), stringsAsFactors = FALSE)
  targets <- stats::setNames(map$destination, map$rendered)
  for (d in unique(dirname(map$destination))) {
    dir.create(file.path(repository, d), recursive = TRUE, showWarnings = FALSE)
  }
  for (i in seq_along(targets)) {
    if (!file.copy(file.path(output, names(targets)[i]), file.path(repository, targets[[i]]),
                   overwrite = TRUE)) stop("Could not update ", targets[[i]])
  }
  unlink(output, recursive = TRUE)
  message("Updated the tbimagR logo, icons and favicons.")
} else message("tbimagR logo rendered into ", normalizePath(output))
