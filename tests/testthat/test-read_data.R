test_that("reads Turkish CSV", {
  f <- withr::local_tempfile(fileext = ".csv")
  writeLines(c("grup;puan", "A;1,5", "B;2,5"), f)
  d <- read_data(f, dec = ",")
  expect_true(is.numeric(d$puan))
  expect_equal(d$puan, c(1.5, 2.5))
})

test_that("reads dat whitespace", {
  f <- withr::local_tempfile(fileext = ".dat")
  writeLines(c("g y", "A 1", "B 2"), f)
  d <- read_data(f)
  expect_equal(nrow(d), 2)
  expect_true(is.numeric(d$y))
})

test_that("reads xlsx", {
  d <- read_data(readxl::readxl_example("datasets.xlsx"), sheet = "iris")
  expect_equal(nrow(d), 150)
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
