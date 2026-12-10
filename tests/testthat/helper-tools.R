# Helpers for the wrapper tests. No external tool is ever called:
# run_tool() is replaced by a stub that records its arguments and writes the
# files the real tool would write.

arg_value <- function(args, flag) {
  i <- match(flag, args)
  if (is.na(i)) NA_character_ else args[[i + 1L]]
}

# Files written by each wrapped tool for the given arguments.
tool_outputs <- function(cmd, args) {
  switch(cmd,
    "blast-ct" = arg_value(args, "--output"),
    "mri_synthstrip" = stats::na.omit(c(arg_value(args, "-o"),
                                        arg_value(args, "-m"))),
    "mri_synthseg" = stats::na.omit(c(arg_value(args, "--o"),
                                      arg_value(args, "--vol"))),
    "TotalSegmentator" = {
      dir <- arg_value(args, "-o")
      task <- arg_value(args, "-ta")
      if (identical(task, "cerebral_bleed")) {
        file.path(dir, "intracerebral_hemorrhage.nii.gz")
      } else {
        file.path(dir, c("ventricle.nii.gz", "septum_pellucidum.nii.gz"))
      }
    },
    "mri_synthmorph" = if (args[1] == "register") c(arg_value(args, "-o"), arg_value(args, "-t")) else tail(args, 1),
    "antsRegistrationSyNQuick.sh" = {
      prefix <- arg_value(args, "-o")
      c(paste0(prefix, "Warped.nii.gz"), tbimagR:::ants_transform_files(prefix, arg_value(args, "-t")))
    },
    "antsApplyTransforms" = arg_value(args, "-o"),
    if ("--prefix" %in% args) {
      prefix <- arg_value(args, "--prefix")
      c(arg_value(args, "--output"), paste0(prefix, "transforms.txt"),
        paste0(prefix, "0GenericAffine.mat"))
    } else if ("--transforms" %in% args) arg_value(args, "--output") else character()
  )
}

local_fake_tools <- function(exit_code = 0L, write = TRUE,
                             env = parent.frame()) {
  rec <- new.env()
  rec$calls <- list()
  testthat::local_mocked_bindings(
    find_tool = function(...) "",
    run_tool = function(cmd, args = character(), ...) {
      rec$calls[[length(rec$calls) + 1L]] <- list(cmd = cmd, args = args)
      if (exit_code == 0L && write) {
        for (f in tool_outputs(cmd, args)) {
          dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
          file.create(f)
        }
        if ("--prefix" %in% args) {
          prefix <- arg_value(args, "--prefix")
          writeLines(paste0(prefix, "0GenericAffine.mat"), paste0(prefix, "transforms.txt"))
        }
      }
      list(exit_code = as.integer(exit_code), stdout = character(),
           stderr = character(), cmd = cmd)
    },
    .env = env
  )
  rec
}

touch <- function(...) {
  paths <- c(...)
  for (p in paths) {
    dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE)
    file.create(p)
  }
  invisible(paths)
}
