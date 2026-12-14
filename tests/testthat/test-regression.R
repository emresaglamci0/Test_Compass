test_that("check_regression diagnostics match R references (multiple)", {
  d <- mtcars
  chk <- check_regression(d$mpg, d[c("wt", "hp")])
  ref <- lm(mpg ~ wt + hp, d)
  expect_s3_class(chk, "tc_regression_check")
  expect_true(chk$multiple)
  expect_equal(unname(coef(chk$fit)), unname(coef(ref)))
  expect_equal(chk$dw$statistic, unname(car::durbinWatsonTest(ref)$dw))
  bp <- car::ncvTest(ref)
  expect_equal(chk$bp$p, bp$p); expect_equal(chk$bp$chisq, bp$ChiSquare)
  expect_equal(unname(chk$vif), unname(car::vif(ref)))
  f <- fitted(ref); aug <- lm(mpg ~ wt + hp + I(f^2) + I(f^3), d)
  expect_equal(chk$reset$p, anova(ref, aug)[2, "Pr(>F)"])
  expect_equal(chk$normality$table$n, 32)
})

test_that("simple regression has no VIF", {
  chk <- check_regression(trees$Volume, trees["Girth"])
  expect_false(chk$multiple); expect_null(chk$vif); expect_null(chk$vif_suggested)
})

test_that("check_regression handles bad input with translated errors", {
  d <- data.frame(y = c(1, 2, NA, 4, 5, 7, 8), a = c(1, 3, 2, NA, 5, 4, 6))
  expect_equal(check_regression(d$y, d["a"])$n_dropped, 2L)
  expect_error(check_regression(1:6 + 0, data.frame(a = 1:6, b = 2 * (1:6))), tr("err_reg_singular", "en"), fixed = TRUE)
  expect_error(check_regression(c(1, 2, 3, 5), data.frame(a = c(1, 2, 4, 3), b = c(2, 1, 1, 2))),
               tr("err_reg_too_few", "en", 6L), fixed = TRUE)
  expect_error(check_regression(iris$Sepal.Length, iris["Species"], lang = "tr"),
               tr("err_reg_types", "tr"), fixed = TRUE)
})

test_that("check_regression does not touch the random seed", {
  withr::local_seed(1); before <- .Random.seed
  check_regression(mtcars$mpg, mtcars[c("wt", "hp")])
  expect_identical(.Random.seed, before)
})

yes4 <- list(independent_obs = TRUE, linear = TRUE, independent_errors = TRUE, equal_var = TRUE)

test_that("run_regression matches summary(lm()) and reports f2", {
  r <- do.call(run_regression, c(list(trees$Volume, trees[c("Girth", "Height")]), yes4,
                                no_multicollinearity = TRUE))
  s <- summary(lm(Volume ~ Girth + Height, trees))
  expect_s3_class(r, "tc_result")
  expect_equal(unname(r$statistic), unname(s$fstatistic[1]))
  expect_equal(unname(r$df), unname(s$fstatistic[2:3]))
  expect_equal(r$regression$model$r2, s$r.squared)
  expect_equal(r$regression$model$adj_r2, s$adj.r.squared)
  expect_equal(r$regression$coefficients$B, unname(s$coefficients[, 1]))
  expect_equal(r$regression$coefficients$p, unname(s$coefficients[, 4]))
  expect_equal(r$effect$value, s$r.squared / (1 - s$r.squared))
  expect_equal(r$regression$coefficients$beta[2],
               unname(coef(lm(scale(Volume) ~ scale(Girth) + scale(Height), trees))[2]))
  expect_match(r$apa, "F(2, 28)", fixed = TRUE)
  expect_match(r$apa, "R² = .9", fixed = TRUE)
  rt <- do.call(run_regression, c(list(trees$Volume, trees[c("Girth", "Height")]), yes4,
                                 no_multicollinearity = TRUE, lang = "tr"))
  expect_match(rt$apa, "R² = 0,9", fixed = TRUE)
})

test_that("each 'not met' decision stops with its reason", {
  x <- trees[c("Girth", "Height")]
  for (arg in c("linear", "independent_errors", "equal_var", "no_multicollinearity")) {
    a <- c(yes4, no_multicollinearity = TRUE); a[[arg]] <- FALSE
    r <- do.call(run_regression, c(list(trees$Volume, x), a))
    expect_equal(r$test, "none")
    expect_length(r$reasons, 1)
  }
  r <- do.call(run_regression, c(list(trees$Volume, x), modifyList(yes4, list(independent_obs = FALSE)),
                                no_multicollinearity = TRUE))
  expect_equal(r$reasons, tr("stop_not_independent", "en"))
})

test_that("residual normality outside ±1 stops automatically", {
  set.seed(2); x <- 1:60; y <- x + c(rexp(57, 0.2), 80, 90, 100)
  r <- do.call(run_regression, c(list(y, data.frame(x = x)), yes4))
  expect_equal(r$test, "none")
  expect_true(tr("reg_stop_normality", "en") %in% r$reasons)
})

test_that("simple regression ignores no_multicollinearity; multiple requires it", {
  expect_s3_class(do.call(run_regression, c(list(trees$Volume, trees["Girth"]), yes4)), "tc_result")
  expect_error(do.call(run_regression, c(list(trees$Volume, trees[c("Girth", "Height")]), yes4)),
               tr("err_flag", "en", "no_multicollinearity"), fixed = TRUE)
})

test_that("run_regression validates decisions and alpha", {
  expect_error(run_regression(trees$Volume, trees["Girth"], NA, TRUE, TRUE, TRUE),
               tr("err_flag", "en", "independent_obs"), fixed = TRUE)
  expect_error(do.call(run_regression, c(list(trees$Volume, trees["Girth"]), yes4, alpha = 2)))
})

test_that("minimum rows is k + 4 (RESET needs residual df)", {
  expect_error(check_regression(c(1, 3, 2, 5), data.frame(a = 1:4)), tr("err_reg_too_few", "en", 5L), fixed = TRUE)
  expect_s3_class(check_regression(c(1, 3, 2, 5, 4), data.frame(a = 1:5)), "tc_regression_check")
})

test_that("a predictor named .fit does not corrupt RESET", {
  d <- data.frame(.fit = trees$Girth, h = trees$Height, check.names = FALSE)
  chk <- check_regression(trees$Volume, d)
  m <- lm(Volume ~ Girth + Height, trees); f <- fitted(m)
  ref <- anova(m, update(m, . ~ . + I(f^2) + I(f^3)))
  expect_equal(chk$reset$p, ref$`Pr(>F)`[2])
})

test_that("regression_tables returns an R2 model table", {
  r <- do.call(run_regression, c(list(trees$Volume, trees[c("Girth", "Height")]), yes4, no_multicollinearity = TRUE))
  mt <- testcompass:::regression_tables(r$regression$check, r, "en")$model
  s <- summary(lm(Volume ~ Girth + Height, trees))
  expect_equal(mt[[2]], fmt_num(c(s$r.squared, s$adj.r.squared), 3, "en"))
  expect_null(testcompass:::regression_tables(r$regression$check, NULL, "en")$model)
})
