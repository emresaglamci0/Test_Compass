# Run from the project root. Install only missing dependencies.
metadata <- read.dcf("DESCRIPTION")
deps <- trimws(unlist(strsplit(metadata[1, "Imports"], ",")))
deps <- unique(c(sub("\\s*\\(.*\\)", "", deps), "pkgload", "testthat", "withr"))
missing <- deps[!vapply(deps, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
message("Hazir / Ready: shiny::runApp('.')")
