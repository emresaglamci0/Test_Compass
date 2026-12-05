test_that("tr returns language and fills placeholders", {
  expect_equal(tr("app_title", "en"), "TestCompass")
  expect_equal(tr("n_dropped", "tr", 3), "Eksik değer nedeniyle 3 gözlem çıkarıldı.")
  expect_error(tr("no_such_key"), "no_such_key")
})
test_that("every key has en and tr", {
  m <- utils::read.csv(system.file("i18n/messages.csv", package = "testcompass"), encoding = "UTF-8")
  expect_false(any(m$en == "" | m$tr == ""))
})
test_that("number formatting follows language", {
  expect_equal(fmt_num(1.234, 2, "tr"), "1,23")
  expect_equal(fmt_p(0.0312, "en"), "= .031")
  expect_equal(fmt_p(0.0004, "tr"), "< 0,001")
  expect_equal(fmt_p(NA_real_, "en"), "NA"); expect_equal(fmt_p(NA, "tr"), "NA")
  expect_equal(interpret_effect(0.55, "d"), "effect_medium")
  expect_equal(interpret_effect(-0.9, "d"), "effect_large")
})
