# Open testcompass.Rproj, then click Run App in this file.
# Load the local source, including inst/ resources, without installing the package.
if (.Platform$OS.type == "windows" && !isTRUE(l10n_info()[["UTF-8"]])) {
  Sys.setlocale("LC_CTYPE", "English_United States.utf8")
}
if (!requireNamespace("pkgload", quietly = TRUE)) {
  stop("Once source('scripts/setup.R') calistirin / Run source('scripts/setup.R') first.")
}
pkgload::load_all(".", quiet = TRUE)
shiny::shinyOptions(testcompass.lang = "tr")
shiny::shinyAppDir("inst/app")
