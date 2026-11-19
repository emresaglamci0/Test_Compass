test_that("check_variance matches Levene on PlantGrowth", {
  v <- check_variance(PlantGrowth$weight, PlantGrowth$group)
  expect_equal(v$p, 0.3412, tolerance = 1e-4)
  expect_true(v$equal_suggested)
  expect_match(v$note, "Levene p = 0.341")
  expect_match(check_variance(PlantGrowth$weight, PlantGrowth$group, lang = "tr")$note, "0,341")
})

test_that("check_variance drops NA pairs", {
  y <- PlantGrowth$weight; y[1] <- NA
  expect_equal(check_variance(y, PlantGrowth$group)$df2, 26)
})

test_that("check_variance reports dropped cases", {
  y <- PlantGrowth$weight; y[1:2] <- NA
  v <- check_variance(y, PlantGrowth$group)
  expect_equal(v$n_dropped, 2)
  expect_match(v$note, "2 observations removed")
  expect_equal(check_variance(PlantGrowth$weight, PlantGrowth$group)$n_dropped, 0)
})

test_that("check_variance flags unequal variances", {
  y <- c(1, 2, 3, 4, 5, 10, 20, 30, 40, 50)
  v <- check_variance(y, rep(c("a", "b"), each = 5))
  expect_false(v$equal_suggested)
  expect_match(v$note, "unequal")
})

test_that("check_variance guards too few groups/cases", {
  expect_error(check_variance(1:5, rep("a", 5)), "two groups")
  expect_error(check_variance(c(1, 2), c("a", "b")), "two groups")
  expect_error(check_variance(c(1, 2, 3), c("a", "a", NA)), "two groups")
})
