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
