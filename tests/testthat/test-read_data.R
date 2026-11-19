test_that("reads Turkish CSV", {
  f <- withr::local_tempfile(fileext = ".csv")
  writeLines(c("grup;puan", "A;1,5", "B;2,5"), f)
  d <- read_data(f, dec = ",")
  expect_true(is.numeric(d$puan))
  expect_equal(d$puan, c(1.5, 2.5))
})

test_that("dec = NULL follows the separator", {
  f <- withr::local_tempfile(fileext = ".csv")
  writeLines(c("grup;puan", "A;1,5", "B;2,5"), f)
  expect_equal(read_data(f, dec = NULL)$puan, c(1.5, 2.5))
  writeLines(c("grup,puan", "A,1.5", "B,2.5"), f)
  expect_equal(read_data(f, dec = NULL)$puan, c(1.5, 2.5))
})

test_that("reads dat whitespace", {
  f <- withr::local_tempfile(fileext = ".dat")
  writeLines(c("g y", "A 1", "B 2"), f)
  d <- read_data(f)
  expect_equal(nrow(d), 2)
  expect_true(is.numeric(d$y))
})

test_that("reads xlsx", {
  d <- read_data(readxl::readxl_example("datasets.xlsx"))
  expect_equal(nrow(d), 32)
  expect_s3_class(d, "data.frame")
  expect_false(inherits(d, "tbl_df"))
})

test_that("sav keeps value labels", {
  f <- withr::local_tempfile(fileext = ".sav")
  haven::write_sav(data.frame(
    g = haven::labelled(c(1, 2), c(Female = 1, Male = 2)), y = c(3, 4)), f)
  d <- read_data(f)
  expect_equal(levels(d$g), c("Female", "Male"))
  expect_equal(d$y, c(3, 4))
})

test_that("unknown extension errors", {
  expect_error(read_data("x.txt"), "txt")
  expect_error(read_data("x.txt", lang = "tr"), "txt")
})

test_that("reads cp1254 CSV (Turkish Excel default)", {
  f <- withr::local_tempfile(fileext = ".csv")
  txt <- "grup;puan\n\u00c7al\u0131\u015fma;1,5\n\u0130\u015f;2,5\n"
  writeBin(iconv(txt, "UTF-8", "CP1254", toRaw = TRUE)[[1]], f)
  d <- read_data(f, dec = ",")
  expect_equal(d$grup, c("\u00c7al\u0131\u015fma", "\u0130\u015f"))
  expect_equal(d$puan, c(1.5, 2.5))
})

test_that("empty csv gives translated error", {
  f <- withr::local_tempfile(fileext = ".csv")
  file.create(f)
  expect_error(read_data(f), tr("err_empty_file"), fixed = TRUE)
  expect_error(read_data(f, lang = "tr"), tr("err_empty_file", "tr"), fixed = TRUE)
})

test_that("uppercase extension works", {
  f <- withr::local_tempfile(fileext = ".CSV")
  writeLines(c("a,b", "1,2"), f)
  expect_equal(nrow(read_data(f)), 1)
})

test_that("cp1254 CSV with non-ASCII header detects separator without warnings", {
  f <- withr::local_tempfile(fileext = ".csv")
  txt <- "\u00c7al\u0131\u015fma;puan\nA;1,5\n"
  writeBin(iconv(txt, "UTF-8", "CP1254", toRaw = TRUE)[[1]], f)
  expect_no_warning(d <- read_data(f, dec = ","))
  expect_equal(names(d), c("\u00c7al\u0131\u015fma", "puan"))
  expect_equal(d$puan, 1.5)
})

test_that("default dec auto-detects: semicolon CSV reads decimal comma", {
  f <- withr::local_tempfile(fileext = ".csv")
  writeLines(c("grup;puan", "A;1,5", "B;2,5"), f)
  expect_equal(read_data(f)$puan, c(1.5, 2.5))
})

test_that("sav: partially labelled numeric stays numeric, fully labelled becomes factor", {
  f <- withr::local_tempfile(fileext = ".sav")
  haven::write_sav(data.frame(
    age = haven::labelled(c(25, 30, 99), c(missing = 99)),
    g = haven::labelled(c(1, 2, 1), c(Female = 1, Male = 2))), f)
  d <- read_data(f)
  expect_equal(d$age, c(25, 30, 99))
  expect_equal(as.character(d$g), c("Female", "Male", "Female"))
})
