test_that("G1/G2 match hand-computed values", {
  expect_equal(unname(skew_kurt(c(2,4,4,5,7,9,15))), c(1.3568, 1.8910), tolerance = 1e-4)
})
test_that("±1 rule decides", {
  set.seed(1); r <- check_normality(rnorm(100))
  expect_true(r$all_normal)
  r2 <- check_normality(c(2,4,4,5,7,9,15)); expect_false(r2$all_normal)  # G1 1.36 > 1
})
test_that("per group, with NA dropped", {
  r <- check_normality(c(PlantGrowth$weight, NA), c(as.character(PlantGrowth$group), "ctrl"))
  expect_equal(nrow(r$table), 3); expect_equal(r$n_dropped, 1)
  expect_equal(r$table$sw_p[1], shapiro.test(PlantGrowth$weight[1:10])$p.value)
})
test_that("edge cases do not crash", {
  expect_true(is.na(check_normality(c(1, 2))$table$sw_p))
  const <- check_normality(rep(5, 10))
  expect_true(is.na(const$table$sw_p)); expect_false(const$table$normal)
  expect_true(any(grepl("constant", const$notes)))
  set.seed(2); big <- check_normality(rnorm(6000))
  expect_true(is.na(big$table$sw_p)); expect_false(is.na(big$table$lillie_p))
  expect_error(check_normality(c("a", "b", "c")), class = "error")
})
test_that("group order follows factor levels; NA group dropped", {
  g <- factor(c("b","b","b","b","a","a","a","a",NA), levels = c("b","a"))
  r <- check_normality(c(1,2,4,3,5,7,6,9,1), g)
  expect_equal(r$table$group, c("b","a")); expect_equal(r$n_dropped, 1)
})
test_that("notes cover sample size, KS and print works in both languages", {
  set.seed(3)
  expect_true(any(grepl("n < 30", check_normality(rnorm(20))$notes)))
  expect_true(any(grepl("Lilliefors", check_normality(rnorm(20))$notes)))
  r <- check_normality(rnorm(400), lang = "tr")
  expect_true(any(grepl("n ≥ 300", r$notes)))
  expect_output(print(r), "Normallik")
})
test_that("histogram draws", {
  pdf(NULL); on.exit(dev.off()); expect_s3_class(plot_histogram(rnorm(50)), "histogram")
})

test_that("disagreement notes fire in both directions and only then", {
  big <- check_normality(qgamma(ppoints(1000), 8))          # ±1 normal, tests reject
  expect_true(big$all_normal); expect_true(big$table$sw_p < .05)
  expect_true(any(grepl("although the ±1 rule says normal", big$notes)))
  expect_false(any(grepl("low power, especially", big$notes)))
  small <- check_normality(c(2,4,4,5,7,9,15))              # ±1 not normal, tests do not reject
  expect_false(small$all_normal); expect_true(all(unlist(small$table[c("sw_p","ks_p","lillie_p")]) >= .05))
  expect_true(any(grepl("non-rejection does not prove normality", small$notes)))
  expect_false(any(grepl("although the ±1 rule says normal", small$notes)))
  set.seed(1); ok <- check_normality(rnorm(100))           # agreement: neither note
  expect_false(any(grepl("although the ±1|non-rejection", ok$notes)))
})
test_that("n_lt30 note says passing a test does not prove normality", {
  expect_true(any(grepl("passing a test does not prove normality", check_normality(rnorm(20))$notes)))
  expect_true(any(grepl("normalliği kanıtlamaz", check_normality(rnorm(20), lang = "tr")$notes)))
})
test_that("sample-size, SW-not-applicable and dropped notes", {
  set.seed(4)
  expect_true(any(grepl("n < 50", check_normality(rnorm(40))$notes)))
  expect_true(any(grepl("n ≥ 50", check_normality(rnorm(100))$notes)))
  expect_true(any(grepl("n ≥ 300", check_normality(rnorm(400))$notes)))
  expect_true(any(grepl("3 ≤ n ≤ 5000", check_normality(rnorm(6000))$notes)))
  expect_true(any(grepl("3 ≤ n ≤ 5000", check_normality(c(1, 2))$notes)))
  expect_false(any(grepl("3 ≤ n ≤ 5000", check_normality(rnorm(50))$notes)))
  expect_true(any(grepl("2 observations removed", check_normality(c(rnorm(30), NA, Inf))$notes)))
  expect_false(any(grepl("removed", check_normality(rnorm(30))$notes)))
})
test_that("ks_p and lillie_p match the reference functions", {
  x <- c(PlantGrowth$weight)
  r <- check_normality(x)$table
  expect_equal(r$ks_p, suppressWarnings(ks.test(x, "pnorm", mean(x), sd(x))$p.value))
  expect_equal(r$lillie_p, nortest::lillie.test(x)$p.value)
})
test_that("input validation messages are translated", {
  expect_error(check_normality(c("a","b","c")), tr("err_not_numeric", "en"), fixed = TRUE)
  expect_error(check_normality(c("a","b","c"), lang = "tr"), tr("err_not_numeric", "tr"), fixed = TRUE)
  expect_error(check_normality(1:10, c("a","b")), tr("err_group_length", "en"), fixed = TRUE)
  expect_error(check_normality(1:10, c("a","b"), lang = "tr"), tr("err_group_length", "tr"), fixed = TRUE)
})
test_that("non-finite x is dropped and counted", {
  r <- check_normality(c(1,2,4,3,5,-Inf,Inf,NA))
  expect_equal(r$n_dropped, 3); expect_equal(r$table$n, 5)
})
