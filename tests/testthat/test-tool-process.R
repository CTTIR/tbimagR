test_that("tool processes preserve argument boundaries and capture both streams", {
  script <- file.path(withr::local_tempdir(), "tool with spaces.R")
  writeLines(c(
    'cat(paste(commandArgs(trailingOnly = TRUE), collapse = "\\n"), "\\n", sep = "")',
    'cat("diagnostic stream\\n", file = stderr())'
  ), script)
  args <- c("one argument with spaces", "semi;colon", "quote\"value")
  exe <- file.path(R.home("bin"), "Rscript")
  if (.Platform$OS.type == "windows") exe <- paste0(exe, ".exe")
  before <- list.files(tempdir(), pattern = "^tbimagR_(stdout|stderr)_")
  result <- run_tool(exe, c("--vanilla", script, args), verbose = FALSE)
  expect_identical(result$exit_code, 0L)
  expect_identical(result$stdout, args)
  expect_identical(result$stderr, "diagnostic stream")
  expect_identical(
    list.files(tempdir(), pattern = "^tbimagR_(stdout|stderr)_"), before
  )
})

test_that("failed tool processes retain diagnostics and report their exit code", {
  script <- withr::local_tempfile(fileext = ".R")
  writeLines(c('cat("failed input\\n", file = stderr())',
               'quit(save = "no", status = 7L)'), script)
  exe <- file.path(R.home("bin"), "Rscript")
  if (.Platform$OS.type == "windows") exe <- paste0(exe, ".exe")
  expect_warning(
    result <- run_tool(exe, c("--vanilla", script), verbose = FALSE),
    class = "tbimagR_warning_tool"
  )
  expect_identical(result$exit_code, 7L)
  expect_identical(result$stderr, "failed input")
  expect_length(result$stdout, 0L)
})

test_that("process launch errors remain distinguishable from tool exit codes", {
  local_mocked_bindings(find_tool = function(...) "synthetic-tool")
  local_mocked_bindings(system2 = function(...) stop("launch failed"),
                        .package = "base")
  expect_warning(result <- run_tool("synthetic-tool", verbose = FALSE),
                 class = "tbimagR_warning_tool")
  expect_identical(result$exit_code, -1L)
  expect_identical(result$stderr, "launch failed")
  expect_length(result$stdout, 0L)
})

test_that("configured tool directories take precedence over PATH", {
  root <- withr::local_tempdir()
  dir.create(file.path(root, "bin"))
  withr::local_envvar(c(TBIMAGR_TEST_TOOL_HOME = root))
  name <- "synthetic-tbi-tool"
  direct <- file.path(root, name)
  bin <- file.path(root, "bin", name)
  file.create(direct, bin)
  expect_identical(find_tool(name, "TBIMAGR_TEST_TOOL_HOME"), normalizePath(bin))
  unlink(bin)
  expect_identical(find_tool(name, "TBIMAGR_TEST_TOOL_HOME"), normalizePath(direct))
  unlink(direct)
  expect_identical(find_tool(name, "TBIMAGR_TEST_TOOL_HOME"), "")
})
