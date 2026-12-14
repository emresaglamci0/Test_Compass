# Run from the project root: source("scripts/check.R")
if (.Platform$OS.type == "windows" && !isTRUE(l10n_info()[["UTF-8"]])) {
  Sys.setlocale("LC_CTYPE", "English_United States.utf8")
}
pkgload::load_all(".", quiet = TRUE)
testthat::test_local(".", reporter = "summary", stop_on_failure = TRUE)
