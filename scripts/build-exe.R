# Stages build/TestCompass/ (trimmed R + needed packages + launcher) for the Inno Setup installer.
# Run from the repo root: D:/R-4.6.1/bin/Rscript.exe scripts/build-exe.R
stopifnot(file.exists("DESCRIPTION"), file.exists("installer/TestCompass.vbs"))
stage <- file.path("build", "TestCompass")
unlink("build", recursive = TRUE)
dir.create(file.path(stage, "R", "library"), recursive = TRUE)

# R home without library/, doc/manual, tests/
rh <- normalizePath(R.home(), winslash = "/")
for (d in setdiff(list.files(rh, all.files = TRUE, no.. = TRUE), c("library", "tests"))) {
  file.copy(file.path(rh, d), file.path(stage, "R"), recursive = TRUE)
}
unlink(file.path(stage, "R", "doc", "manual"), recursive = TRUE)

# packages: base/recommended + recursive deps of Imports + Imports
ip <- installed.packages()
imports <- trimws(sub("\\s*\\(.*", "", strsplit(read.dcf("DESCRIPTION", "Imports")[1, 1], ",")[[1]]))
deps <- unlist(tools::package_dependencies(imports, db = ip,
  which = c("Depends", "Imports", "LinkingTo"), recursive = TRUE))
base <- rownames(installed.packages(.Library, priority = c("base", "recommended")))
pkgs <- sort(unique(c(base, imports, deps)))
miss <- setdiff(pkgs, rownames(ip))
if (length(miss)) stop("not installed: ", paste(miss, collapse = ", "))
for (p in pkgs) file.copy(ip[p, "LibPath"] |> file.path(p), file.path(stage, "R", "library"), recursive = TRUE)

# install this source tree with the staged R
rbin <- normalizePath(file.path(stage, "R", "bin", "R.exe"))
status <- system2(rbin, c("CMD", "INSTALL", "--no-multiarch", paste0("--library=", shQuote(normalizePath(file.path(stage, "R", "library")))), shQuote(normalizePath("."))))
if (status != 0) stop("R CMD INSTALL failed")

file.copy(c("installer/TestCompass.vbs", "installer/testcompass.ico"), stage)
sz <- sum(file.size(list.files(stage, recursive = TRUE, all.files = TRUE, full.names = TRUE)))
cat(sprintf("Staged %d packages, %.0f MB in %s\n", length(pkgs), sz / 1e6, stage))
