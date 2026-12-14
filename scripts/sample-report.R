Sys.setlocale("LC_CTYPE", "English_United States.utf8")
pkgload::load_all(".", quiet = TRUE)
dir.create(".local", showWarnings = FALSE)
d <- PlantGrowth
p <- list(y = d$weight, group = d$group, nx = d$weight, ngroup = d$group, design = "k", paired = FALSE)
n <- check_normality(p$nx, p$ngroup, "tr")
v <- check_variance(p$y, p$group, lang = "tr")
s <- suggest_test("k", TRUE, FALSE, n, equal_var = TRUE, lang = "tr")
r <- run_test(s$test, y = p$y, group = p$group, lang = "tr")
testcompass:::write_analysis_report(".local/sample-report.docx", r, n, s, p, v, TRUE,
                                  source_name = "uc_grup.csv", lang = "tr")
