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
