# Rebuild the static README gallery from the supplied data and results.
# Run from the package root: Rscript tools/render-showcase.R
pkgload::load_all(quiet = TRUE)
library(ggplot2)
library(patchwork)
stopifnot(requireNamespace("jsonlite", quietly = TRUE))
set.seed(20261210)
out <- "man/figures"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
saved <- character()
save_panel <- function(name, plot, width, height, background = "#101820") {
  path <- file.path(out, paste0("showcase-", name, ".png"))
  ggsave(path, plot, width = width, height = height, dpi = 160,
         bg = background, limitsize = FALSE)
  saved <<- c(saved, path)
  invisible(path)
}
image_theme <- theme(plot.title = element_text(size = 14, face = "bold"),
                     plot.subtitle = element_text(size = 10),
                     legend.text = element_text(size = 9),
                     plot.margin = margin(12, 12, 12, 12))
decorate <- function(p, title, subtitle = NULL) {
  p + labs(title = title, subtitle = subtitle) + image_theme
}
cases <- c("ct_marshall2", "ct_marshall4", "ct_marshall6")
names_short <- c("Frontal contusion", "Subdural haematoma", "Epidural + ventricular")
atlas <- wrap_plots(lapply(seq_along(cases), function(i) {
  decorate(plot_slice(tbi_example(cases[i]), tbi_example(cases[i], "mask"),
                       window = "subdural"), names_short[i],
           c("Marshall II", "Marshall IV", "Marshall VI")[i]) +
    theme(legend.position = "none")
}), nrow = 1) + plot_annotation(
  title = "Three cases. One consistent image workflow.",
  caption = "Synthetic teaching cases on a 2 × 2 × 4 mm grid • radiological display",
  theme = theme(plot.background = element_rect(fill = "#101820", colour = NA),
                plot.title = element_text(colour = "white", face = "bold", size = 20),
                plot.caption = element_text(colour = "#C6D3DD", size = 10)))
save_panel("atlas", atlas, 12, 4.7)

base <- read_image(tbi_example("ct_marshall2"))
bm <- read_image(tbi_example("ct_marshall2", "mask"))
fu <- read_image(tbi_example("ct_marshall2_followup"))
fm <- read_image(tbi_example("ct_marshall2_followup", "mask"))
reg <- register_images(fu, base, type = "rigid", threads = 1)
registered_mask <- apply_transform(fm, reg, interpolation = "nearest")
change <- lesion_change_map(bm, registered_mask, label = 3)
mesh <- lesion_mesh(bm)
surface <- plot_lesion_3d(mesh, title = "C  Reconstruct") +
  labs(subtitle = "Exact voxel boundaries in world millimetres")
overview <- wrap_plots(
  decorate(plot_slice(base), "A  Inspect", "Native CT · brain window"),
  decorate(plot_slice(base, bm), "B  Measure", "Known synthetic lesion labels"),
  surface,
  decorate(plot_slice(reg$image, change$map, labels = change$labels),
           "D  Follow change", "Day 2 mapped to the day-0 grid"),
  ncol = 2) + plot_annotation(
    title = "From image to quantitative evidence",
    caption = "One synthetic case • source-mask measurements • explicit registration • reproducible figures",
    theme = theme(plot.background = element_rect(fill = "#101820", colour = NA),
                  plot.title = element_text(colour = "white", size = 22, face = "bold"),
                  plot.caption = element_text(colour = "#C6D3DD", size = 10)))
save_panel("overview", overview, 11, 9.5)
save_panel("orthogonal", plot_orthogonal(tbi_example("ct_marshall4"),
                                         tbi_example("ct_marshall4", "mask"),
                                         window = "subdural"), 11, 4.8)

lm <- subset(tbi_example_truth("landmarks"), pat_id == "marshall4")
xyz <- function(n) as.numeric(lm[lm$landmark == n, c("x", "y", "z")])
midline <- plot_midline(tbi_example("ct_marshall4"), xyz("midline_anterior"),
                        xyz("midline_posterior"), xyz("septum_pellucidum"),
                        mask = tbi_example("ct_marshall4", "mask"))
save_panel("midline", midline, 6, 6)
save_panel("surface", plot_lesion_3d(lesion_mesh(tbi_example("ct_marshall6", "mask")),
                                    title = "Lesion geometry, preserved in 3D"), 8, 6)

cs <- change$summary
bars <- data.frame(class = factor(c("resolved", "stable", "new"),
                                  levels = c("resolved", "stable", "new")),
                   volume_ml = c(cs$resolved_ml, cs$stable_ml, cs$new_ml))
comparison <- wrap_plots(
  decorate(plot_checkerboard(base, fu), "Before alignment"),
  decorate(plot_checkerboard(base, reg$image), "After rigid registration"),
  ggplot(bars, aes(class, volume_ml, fill = class)) + geom_col(width = .65) +
    geom_text(aes(label = sprintf("%.1f mL", volume_ml)), vjust = -.4, size = 4) +
    scale_fill_lesion(guide = "none") + scale_y_continuous(expand = expansion(mult = c(0, .2))) +
    labs(x = NULL, y = "Volume (mL)", title = "Contusion change",
         subtitle = "Measured on the common reference grid") + theme_tbi(12),
  ncol = 3)
save_panel("longitudinal", comparison, 13, 4.7, "white")
write.csv(bars, file.path(out, "showcase-change.csv"), row.names = FALSE)

v <- read.csv("validation/results/v1-seg-cq500-volume-per-mask.csv")
v$mean_ml <- (v$largest_ml + v$largest_abc2_w) / 2
v$difference_ml <- v$largest_abc2_w - v$largest_ml
bias <- mean(v$difference_ml); limits <- bias + c(-1, 1) * 1.96 * sd(v$difference_ml)
identity <- ggplot(v, aes(largest_ml, largest_abc2_w)) +
  geom_abline(slope = 1, intercept = 0, colour = "grey65", linetype = "dashed") +
  geom_point(colour = "#0072B2", size = 2, alpha = .8) + coord_equal() +
  labs(x = "Voxel volume (mL)", y = "Weighted ABC/2 (mL)", title = "Agreement is more than correlation") + theme_tbi(11)
ba <- ggplot(v, aes(mean_ml, difference_ml)) +
  geom_hline(yintercept = limits, colour = "#D55E00", linetype = "dashed") +
  geom_hline(yintercept = bias, colour = "#0072B2") +
  geom_point(colour = "#0072B2", size = 2, alpha = .8) +
  labs(x = "Mean of both methods (mL)", y = "ABC/2 − voxel volume (mL)",
       title = "Bias and 95% limits of agreement",
       subtitle = sprintf("Bias %+.1f mL; limits %.1f to %.1f mL", bias, limits[1], limits[2])) + theme_tbi(11)
validation <- (identity | ba) + plot_annotation(
  caption = sprintf("Seg-CQ500 · %d reference masks · largest component · weighted ABC/2 · recorded 0.3.0 results", nrow(v)))
save_panel("validation", validation, 11.5, 4.7, "white")
ggsave(file.path(out, "showcase-validation.pdf"), validation, width = 11.5, height = 4.7, device = grDevices::cairo_pdf)
write.csv(v, file.path(out, "showcase-validation.csv"), row.names = FALSE)
inputs <- c(unlist(lapply(c(cases, "ct_marshall2_followup"), function(n) {
  c(tbi_example(n), tbi_example(n, "mask"))
})), "validation/results/v1-seg-cq500-volume-per-mask.csv")
manifest <- list(package_version = as.character(packageVersion("tbimagR")),
                 r_version = R.version.string, seed = 20261210,
                 generator_md5 = unname(tools::md5sum("tools/render-showcase.R")),
                 input_md5 = as.list(setNames(unname(tools::md5sum(inputs)), basename(inputs))),
                 parameters = list(registration = "rigid, RNiftyReg, threads=1", display = "native resolution; no smoothing"),
                 change = as.list(cs), validation_n = nrow(v),
                 validation_baseline = "e015697", bias_ml = bias, limits_ml = limits,
                 output_md5 = as.list(setNames(unname(tools::md5sum(saved)), basename(saved))))
jsonlite::write_json(manifest, file.path(out, "showcase-manifest.json"), pretty = TRUE, auto_unbox = TRUE, digits = 12)
cat("Rendered", length(saved), "showcase figures.\n")
