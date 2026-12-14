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
unlink(Sys.glob(file.path(stage, "R", "unins000.*"))) # R's own uninstaller must not ship

# packages: base/recommended + recursive Depends/Imports (runtime only, no LinkingTo) + Imports
ip <- installed.packages()
imports <- trimws(sub("\\s*\\(.*", "", strsplit(read.dcf("DESCRIPTION", "Imports")[1, 1], ",")[[1]]))
deps <- unlist(tools::package_dependencies(imports, db = ip,
  which = c("Depends", "Imports"), recursive = TRUE))
base <- rownames(installed.packages(.Library, priority = c("base", "recommended")))
pkgs <- sort(unique(c(base, imports, deps)))
miss <- setdiff(pkgs, rownames(ip))
if (length(miss)) stop("not installed: ", paste(miss, collapse = ", "))
src <- ifelse(pkgs %in% base, .Library, ip[pkgs, "LibPath"]) # base/recommended only from R's own library
for (i in seq_along(pkgs)) file.copy(file.path(src[i], pkgs[i]), file.path(stage, "R", "library"), recursive = TRUE)

# install from a clean copy of the committed tree, never the working tree (local files must not ship)
src_dir <- file.path(tempdir(), "tc-src")
dir.create(src_dir)
tarf <- file.path(tempdir(), "tc-src.tar")
if (system2("git", c("archive", "--format=tar", paste0("--output=", shQuote(tarf)), "HEAD")) != 0) stop("git archive failed")
utils::untar(tarf, exdir = src_dir)
rbin <- normalizePath(file.path(stage, "R", "bin", "R.exe"))
status <- system2(rbin, c("CMD", "INSTALL", "--no-multiarch", paste0("--library=", shQuote(normalizePath(file.path(stage, "R", "library")))), shQuote(normalizePath(src_dir))))
if (status != 0) stop("R CMD INSTALL failed")

# the stage must work alone: clean env, only the staged library, every Import loads
chk <- tempfile(fileext = ".R")
writeLines(c(".libPaths(.Library)",
  "stopifnot(identical(normalizePath(.libPaths()), normalizePath(.Library)))",
  sprintf("for (p in c('testcompass', %s)) loadNamespace(p)", paste0("'", imports, "'", collapse = ", ")),
  "cat('stage check OK\\n')"), chk)
Sys.unsetenv(c("R_LIBS", "R_LIBS_USER", "R_LIBS_SITE"))
st <- system2(file.path(stage, "R", "bin", "x64", "Rscript.exe"), c("--vanilla", shQuote(chk, type = "cmd")))
if (st != 0) stop("stage check failed: staged R cannot load testcompass and its Imports alone")

if (!all(file.copy(c("installer/TestCompass.vbs", "installer/testcompass.ico"), stage))) stop("copying launcher/icon failed")
if (length(list.files(stage, "^shiny_bookmarks$", recursive = TRUE, include.dirs = TRUE))) stop("shiny_bookmarks found in stage")
sz <- sum(file.size(list.files(stage, recursive = TRUE, all.files = TRUE, full.names = TRUE)))
cat(sprintf("Staged %d packages, %.0f MB in %s\n", length(pkgs), sz / 1e6, stage))

# wrap the stage into dist/TestCompass-Setup-<Version>.exe
iscc <- "D:/Inno Setup 6/ISCC.exe"
if (!file.exists(iscc)) stop("Inno Setup not found: ", iscc)
ver <- read.dcf("DESCRIPTION", "Version")[1, 1]
if (system2(iscc, c(paste0("/DAppVersion=", ver), shQuote(normalizePath("installer/testcompass.iss")))) != 0) stop("ISCC failed")
out <- file.path("dist", paste0("TestCompass-Setup-", ver, ".exe"))
stopifnot(file.exists(out))
cat(sprintf("Installer %s: %.1f MB\n", out, file.size(out) / 1e6))
