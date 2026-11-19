pg <- PlantGrowth
test_that("welch_anova matches reference and runs post-hoc", {
  r <- run_test("welch_anova", y = pg$weight, group = pg$group)
  expect_lt(abs(r$p - 0.0174), 1e-4)
  expect_equal(r$p, oneway.test(weight ~ group, pg)$p.value)
  expect_false(is.null(r$posthoc))
  expect_s3_class(r$posthoc, "data.frame")
  expect_false(inherits(r$posthoc, "tbl_df"))
  expect_true(all(c("group1", "group2", "p.adj") %in% names(r$posthoc)))
  expect_match(r$apa, "F(2, ", fixed = TRUE)
  expect_equal(r$effect$value, unname(rstatix::eta_squared(aov(weight ~ group, pg))))
})
test_that("anova matches base R", {
  r <- run_test("anova", y = pg$weight, group = pg$group)
  expect_equal(r$p, summary(aov(weight ~ group, pg))[[1]][1, 5])
  expect_equal(r$effect$value, unname(rstatix::eta_squared(aov(weight ~ group, pg))))
  expect_equal(r$df, c(2, 27))
  expect_false(is.null(r$posthoc))
})
test_that("kruskal matches reference", {
  r <- run_test("kruskal", y = pg$weight, group = pg$group)
  expect_equal(r$p, kruskal.test(weight ~ group, pg)$p.value)
  expect_equal(r$effect$value, 0.27546, tolerance = 1e-4)
  expect_false(is.null(r$posthoc))
  expect_match(r$apa, "ε²")
})
test_that("post-hoc is NULL when not significant", {
  set.seed(3); y <- rnorm(30); g <- rep(c("a", "b", "c"), 10)
  expect_gt(kruskal.test(y ~ factor(g))$p.value, 0.05)
  for (t in c("anova", "welch_anova", "kruskal")) expect_null(run_test(t, y = y, group = g)$posthoc)
})
test_that("validation and NA handling", {
  expect_error(run_test("anova", y = sleep$extra, group = sleep$group), "3")
  expect_error(run_test("anova", y = pg$weight, group = pg$group[-1]))
  expect_error(run_test("kruskal", y = as.character(pg$weight), group = pg$group))
  expect_error(run_test("anova", y = c(1, 2, 3, 4, 5), group = c("a", "a", "b", "b", "c")))
  y <- pg$weight; y[1] <- NA
  expect_equal(run_test("anova", y = y, group = pg$group)$n_dropped, 1)
})

test_that("kruskal effect is epsilon-squared H/(n-1)", {
  r <- run_test("kruskal", y = iris$Sepal.Length, group = iris$Species)
  expect_equal(r$effect$value, unname(kruskal.test(Sepal.Length ~ Species, iris)$statistic) / 149)
  expect_equal(r$effect$value, 0.6506, tolerance = 1e-4)
})
