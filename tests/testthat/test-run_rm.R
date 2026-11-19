set.seed(4)
m <- data.frame(t1 = rnorm(15, 10), t2 = rnorm(15, 11), t3 = rnorm(15, 12))
long <- data.frame(id = factor(rep(1:15, 3)), time = factor(rep(names(m), each = 15)), value = unlist(m))

test_that("friedman matches base R and rstatix", {
  r <- run_test("friedman", measures = m)
  expect_equal(r$p, friedman.test(as.matrix(m))$p.value)
  expect_equal(unname(r$statistic), unname(friedman.test(as.matrix(m))$statistic))
  expect_equal(r$effect$value, rstatix::friedman_effsize(long, value ~ time | id)$effsize)
  expect_false(is.null(r$posthoc))
  expect_false(inherits(r$posthoc, "tbl_df"))
  expect_true(all(c("group1", "group2", "p.adj") %in% names(r$posthoc)))
  expect_match(r$apa, "(2) = ", fixed = TRUE)
  expect_match(run_test("friedman", measures = m, lang = "tr")$apa, "W = 0,")
})

test_that("rm_anova matches rstatix and reports sphericity", {
  a <- rstatix::anova_test(long, dv = value, wid = id, within = time, effect.size = "pes")
  t <- as.data.frame(rstatix::get_anova_table(a, correction = "auto"))
  r <- run_test("rm_anova", measures = m)
  expect_equal(r$p, t$p)
  expect_equal(r$df, c(t$DFn, t$DFd))
  expect_equal(r$effect$value, t$pes)
  expect_equal(r$effect$magnitude_key, interpret_effect(t$pes, "eta2"))
  expect_named(r$sphericity, c("W", "p"))
  expect_length(r$notes, 1)
  expect_false(is.null(r$posthoc))
  expect_true(all(c("group1", "group2", "p.adj") %in% names(r$posthoc)))
})

test_that("no post-hoc when non-significant; NA rows dropped", {
  set.seed(1)
  n <- data.frame(a = rnorm(12), b = rnorm(12), c = rnorm(12))
  expect_null(run_test("friedman", measures = n)$posthoc)
  n$a[1] <- NA
  r <- run_test("rm_anova", measures = n)
  expect_equal(r$n_dropped, 1)
  expect_null(r$posthoc)
})

test_that("validation errors", {
  expect_error(run_test("rm_anova", measures = m[1:2]), "at least 3 levels")
  expect_error(run_test("friedman", measures = m[1:2]), "at least 3")
  expect_error(run_test("friedman", measures = m[1:2], lang = "tr"), "en az 3")
  expect_error(run_test("rm_anova", measures = transform(m, t3 = "a")), "numeric")
  expect_error(run_test("friedman", measures = m[1, ]), "at least 2")
  expect_error(run_test("friedman"), "measures")
})
