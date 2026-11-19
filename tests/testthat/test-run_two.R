test_that("two-sample results equal base R", {
  r <- run_test("t_student", y = sleep$extra, group = sleep$group)
  expect_equal(r$p, t.test(extra ~ group, sleep, var.equal = TRUE)$p.value)
  expect_equal(r$effect$value, -0.8322, tolerance = 1e-4)
  expect_equal(run_test("t_welch", y = sleep$extra, group = sleep$group)$p, t.test(extra ~ group, sleep)$p.value)
  expect_equal(run_test("mann_whitney", y = sleep$extra, group = sleep$group)$p,
               suppressWarnings(wilcox.test(extra ~ group, sleep))$p.value)
})
test_that("paired and one-sample equal base R", {
  m <- data.frame(a = sleep$extra[1:10], b = sleep$extra[11:20])
  expect_equal(run_test("t_paired", measures = m)$p, t.test(m$a, m$b, paired = TRUE)$p.value)
  expect_equal(run_test("t_one", y = sleep$extra, mu = 1)$p, t.test(sleep$extra, mu = 1)$p.value)
  expect_equal(run_test("wilcox_paired", measures = m)$p,
               suppressWarnings(wilcox.test(m$a, m$b, paired = TRUE))$p.value)
  expect_equal(run_test("wilcox_one", y = sleep$extra, mu = 1)$p,
               suppressWarnings(wilcox.test(sleep$extra, mu = 1))$p.value)
})
test_that("bad group levels error", {
  expect_error(run_test("t_student", y = PlantGrowth$weight, group = PlantGrowth$group), "2")
})
test_that("paired needs two columns and NA rows are dropped", {
  expect_error(run_test("t_paired", measures = data.frame(a = 1:3, b = 1:3, c = 1:3)), "2")
  m <- data.frame(a = c(1, 2, 4, NA, 7), b = c(2, 2, 6, 5, 9))
  r <- run_test("t_paired", measures = m)
  expect_equal(r$n_dropped, 1L)
  expect_equal(unname(r$df), 3)
})
test_that("APA text in Turkish uses comma", {
  r <- run_test("t_student", y = sleep$extra, group = sleep$group, lang = "tr")
  expect_match(r$apa, ",")
  expect_match(r$apa, "t\\(18\\) = -1,86, p = 0,079, d = -0,83")
  expect_equal(run_test("t_student", y = sleep$extra, group = sleep$group)$apa,
               "t(18) = -1.86, p = .079, d = -0.83")
})
test_that("print works and unknown test errors", {
  r <- run_test("t_welch", y = sleep$extra, group = sleep$group)
  expect_output(print(r), "Welch")
  expect_error(run_test("nope"), "Unknown")
})
test_that("APA uses the real statistic name", {
  m <- data.frame(a = sleep$extra[1:10], b = sleep$extra[11:20])
  expect_match(run_test("wilcox_one", y = sleep$extra, mu = 1)$apa, "^V = ")
  expect_match(run_test("wilcox_paired", measures = m)$apa, "^V = ")
  expect_match(run_test("mann_whitney", y = sleep$extra, group = sleep$group)$apa, "^W = ")
})
test_that("effect sizes equal rstatix / hand computation", {
  y <- sleep$extra; g <- sleep$group
  m <- data.frame(a = y[1:10], b = y[11:20])
  long <- data.frame(y = c(m$a, m$b), g = factor(rep(c("a", "b"), each = 10)))
  d <- function(r) unname(r$effect$value)
  expect_equal(d(run_test("t_student", y = y, group = g)),
               unname(rstatix::cohens_d(sleep, extra ~ group, var.equal = TRUE)$effsize))
  expect_equal(d(run_test("t_welch", y = y, group = g)),
               unname(rstatix::cohens_d(sleep, extra ~ group)$effsize))
  expect_equal(d(run_test("t_one", y = y, mu = 1)), (mean(y) - 1) / sd(y))
  expect_equal(d(run_test("t_paired", measures = m)), mean(m$a - m$b) / sd(m$a - m$b))
  expect_equal(d(run_test("mann_whitney", y = y, group = g)),
               unname(suppressWarnings(rstatix::wilcox_effsize(sleep, extra ~ group))$effsize))
  expect_equal(d(run_test("wilcox_one", y = y, mu = 1)),
               unname(suppressWarnings(rstatix::wilcox_effsize(data.frame(y = y), y ~ 1, mu = 1))$effsize))
  expect_equal(d(run_test("wilcox_paired", measures = m)),
               unname(suppressWarnings(rstatix::wilcox_effsize(long, y ~ g, paired = TRUE))$effsize))
})
test_that("tiny groups and non-numeric y give translated errors", {
  expect_error(run_test("t_student", y = c(1, 2, 3), group = c("a", "a", "b")),
               tr("err_small_group"), fixed = TRUE)
  expect_error(run_test("t_one", y = c("a", "b")), tr("err_not_numeric"), fixed = TRUE)
  expect_error(run_test("t_one", y = c("a", "b"), lang = "tr"), tr("err_not_numeric", "tr"), fixed = TRUE)
})

test_that("paired guards and non-finite handling", {
  expect_error(run_test("t_paired", measures = data.frame(a = c("x", "y", "z"), b = 1:3)), "numeric")
  expect_error(run_test("t_paired", measures = data.frame(a = c(1, NA), b = c(2, 3))), "at least 2")
  r <- run_test("mann_whitney", y = c(1, 2, 3, Inf, 5, 6, 7), group = c("a", "a", "a", "a", "b", "b", "b"))
  expect_equal(r$n_dropped, 1)
  r <- run_test("t_paired", measures = data.frame(a = c(1, 2, 3, Inf), b = c(2, 4, 5, 1)))
  expect_equal(r$n_dropped, 1)
})
