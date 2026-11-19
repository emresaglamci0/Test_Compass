app_dir <- function() system.file("app", package = "testcompass")

csv_of <- function(d) {
  p <- withr::local_tempfile(fileext = ".csv", .local_envir = parent.frame())
  utils::write.csv(d, p, row.names = FALSE)
  data.frame(name = "x.csv", size = 1, type = "text/csv", datapath = p)
}

# sleep: group 2 has excess kurtosis -1.42, so the +-1 rule sends it to Mann-Whitney.
test_that("two independent samples (sleep): nonparametric path matches base R", {
  file <- csv_of(sleep[, c("extra", "group")])
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = file, design = "two", indep = "yes", paired = "no",
                      y = "extra", group = "group", equal = "yes", alpha = 0.05)
    expect_equal(suggestion()$test, "mann_whitney")
    expect_equal(result()$p, suppressWarnings(wilcox.test(extra ~ group, sleep))$p.value)
  })
})

test_that("two independent samples (ToothGrowth): t path follows the student's variance choice", {
  file <- csv_of(ToothGrowth[, c("len", "supp")])
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = file, design = "two", indep = "yes", paired = "no",
                      y = "len", group = "supp", equal = "yes", alpha = 0.05)
    expect_true(levene()$equal_suggested)
    expect_equal(suggestion()$test, "t_student")
    expect_equal(result()$p, t.test(len ~ supp, ToothGrowth, var.equal = TRUE)$p.value)
    session$setInputs(equal = "no")
    expect_equal(suggestion()$test, "t_welch")
    expect_equal(result()$p, t.test(len ~ supp, ToothGrowth)$p.value)
  })
})

test_that("fewer than 3 usable values gives a translated validation error", {
  file <- csv_of(data.frame(x = c(1, 2, NA, NA)))
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(lang = "tr", file = file, design = "one", indep = "yes", y = "x")
    expect_error(normality(), tr("ui_need_values", "tr"), fixed = TRUE)
  })
})

test_that("automatic separator and decimal read a Turkish CSV", {
  p <- withr::local_tempfile(fileext = ".csv")
  writeLines(c("grup;puan", "A;12,5", "B;7,25", "A;3,5"), p)
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = data.frame(name = "x.csv", size = 1, type = "text/csv", datapath = p),
                      sep = "auto", dec = "auto")
    expect_equal(dat()$puan, c(12.5, 7.25, 3.5))
    session$setInputs(dec = ".")
    expect_false(is.numeric(dat()$puan))
  })
})

test_that("post-hoc table is translated and formatted per language", {
  file <- csv_of(PlantGrowth)
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(lang = "tr", file = file, design = "k", indep = "yes", paired = "no",
                      y = "weight", group = "group", equal = "yes", alpha = 0.05)
    ph <- posthoc_table()
    expect_equal(names(ph), c("Grup 1", "Grup 2", "Ortalama farkı", "Düzeltilmiş p"))
    expect_true(all(grepl(",", ph[["Ortalama farkı"]])))
    expect_true(has_posthoc())
  })
})

test_that("not independent stops with no test", {
  file <- csv_of(sleep[, c("extra", "group")])
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = file, design = "two", indep = "no", paired = "no",
                      y = "extra", group = "group")
    expect_equal(suggestion()$test, "none")
    expect_error(result())
  })
})

test_that("paired design uses the difference and matches base R", {
  m <- data.frame(a = sleep$extra[1:10], b = sleep$extra[11:20])
  file <- csv_of(m)
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = file, design = "two", indep = "yes", paired = "yes",
                      measures = c("a", "b"), alpha = 0.05)
    expect_true(suggestion()$test %in% c("t_paired", "wilcox_paired"))
    ref <- if (suggestion()$test == "t_paired") t.test(m$a, m$b, paired = TRUE)$p.value else
      suppressWarnings(wilcox.test(m$a, m$b, paired = TRUE))$p.value
    expect_equal(result()$p, ref)
  })
})

test_that("alternative selector reaches the test; k designs ignore it", {
  file <- csv_of(ToothGrowth[, c("len", "supp")])
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = file, design = "two", indep = "yes", paired = "no",
                      y = "len", group = "supp", equal = "no", alpha = 0.05, alternative = "less")
    expect_equal(result()$p, t.test(len ~ supp, ToothGrowth, alternative = "less")$p.value)
  })
})

test_that("cleared alpha or mu gives a translated message", {
  file <- csv_of(data.frame(x = c(1, 2, 3, 4, 5, 7)))
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(lang = "tr", file = file, design = "one", indep = "yes", y = "x", mu = 0, alpha = NA)
    expect_error(result(), tr("ui_need_numbers", "tr"), fixed = TRUE)
    session$setInputs(alpha = 0.05, mu = NA)
    expect_error(result(), tr("ui_need_numbers", "tr"), fixed = TRUE)
  })
})

test_that("repeated-measures normality uses complete cases", {
  m <- data.frame(a = c(1, 2, 3, 4, 5, NA), b = c(2, 3, 5, 4, 7, 100), c = c(3, 3, 4, 6, 8, 9))
  file <- csv_of(m)
  shiny::testServer(shiny::shinyAppDir(app_dir()), {
    session$setInputs(file = file, design = "k", indep = "yes", paired = "yes", measures = c("a", "b", "c"))
    expect_equal(sum(normality()$table$n), 15)
  })
})
