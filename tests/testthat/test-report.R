test_that("exports contain assumptions, results and 300 dpi figures in both languages", {
  for (lang in c("tr", "en")) {
    d <- PlantGrowth
    p <- list(y = d$weight, group = d$group, nx = d$weight, ngroup = d$group, design = "k", paired = FALSE)
    nr <- check_normality(p$nx, p$ngroup, lang)
    lv <- check_variance(p$y, p$group, lang = lang)
    sg <- suggest_test("k", TRUE, FALSE, nr, equal_var = TRUE, lang = lang)
    rs <- run_test(sg$test, y = p$y, group = p$group, lang = lang)
    doc <- withr::local_tempfile(fileext = ".docx")
    write_analysis_report(doc, rs, nr, sg, p, lv, TRUE, lang = lang)
    expect_true(file.exists(doc))
    document_xml <- readLines(unz(doc, "word/document.xml"), warn = FALSE)
    expect_false(any(grepl('<w14:alpha val="0"', document_xml, fixed = TRUE)))
    text <- officer::docx_summary(officer::read_docx(doc))$text
    expect_true(any(grepl(tr("modern_report", lang), text, fixed = TRUE)))
    expect_true(any(grepl(rs$apa, text, fixed = TRUE)))
    for (palette in c("color", "bw")) {
      png <- withr::local_tempfile(fileext = ".png")
      write_analysis_png(png, p, "result", palette, lang = lang)
      bytes <- readBin(png, "raw", n = file.info(png)$size)
      # PNG pHYs chunk: 11811 pixels per metre = 300 dpi.
      marker <- as.raw(c(0x70, 0x48, 0x59, 0x73, 0, 0, 0x2e, 0x23, 0, 0, 0x2e, 0x23, 1))
      expect_true(any(vapply(seq_len(length(bytes) - length(marker)), function(i)
        identical(bytes[i + seq_along(marker) - 1L], marker), logical(1))))
    }
  }
})

test_that("paired Shiny report retains count of excluded participants", {
  m <- data.frame(a = c(1, 2, 3, 4, 5, NA), b = c(2, 4, 3, 6, 8, 9))
  path <- withr::local_tempfile(fileext = ".csv")
  utils::write.csv(m, path, row.names = FALSE)
  file <- data.frame(name = "paired.csv", size = file.info(path)$size, type = "text/csv", datapath = path)
  shiny::testServer(shiny::shinyAppDir(system.file("app", package = "testcompass")), {
    session$setInputs(lang = "tr", file = file, design = "two", indep = "yes", paired = "yes",
                      measures = c("a", "b"), alpha = .05)
    expect_equal(result()$n_dropped, 1)
    expect_true(any(grepl("1", assumption_text())))
  })
})

test_that("regression Word report and tables are produced", {
  args <- list(trees$Volume, trees[c("Girth", "Height")], independent_obs = TRUE, linear = TRUE,
               independent_errors = TRUE, equal_var = TRUE, no_multicollinearity = TRUE, lang = "tr")
  r <- do.call(run_regression, args)
  tabs <- testcompass:::regression_tables(r$regression$check, r, "tr")
  expect_equal(nrow(tabs$coefficients), 3)
  expect_true(any(grepl("VIF", tabs$diagnostics[[1]])))
  expect_null(testcompass:::regression_tables(r$regression$check, NULL, "tr")$coefficients)
  f <- withr::local_tempfile(fileext = ".docx")
  testcompass:::write_analysis_report(f, r, prep = list(variable_labels = c("Volume", "Girth", "Height")),
                                      source_name = "trees", lang = "tr")
  expect_gt(file.size(f), 10000)
  txt <- officer::docx_summary(officer::read_docx(f))$text
  expect_true(any(grepl(tr("reg_coefficients", "tr"), txt, fixed = TRUE)))
  png <- withr::local_tempfile(fileext = ".png")
  testcompass:::write_regression_png(png, r$regression$check, "color", "tr")
  expect_gt(file.size(png), 5000)
})
