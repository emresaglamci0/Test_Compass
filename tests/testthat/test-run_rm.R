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
  expect_error(run_test("rm_anova", measures = m[1:2]), "At least 3 groups")
  expect_error(run_test("friedman", measures = m[1:2]), "At least 3")
  expect_error(run_test("friedman", measures = m[1:2], lang = "tr"), "En az 3")
  expect_error(run_test("rm_anova", measures = transform(m, t3 = "a")), "numeric")
  expect_error(run_test("friedman", measures = m[1, ]), "at least 2")
  expect_error(run_test("friedman"), "measures")
})

test_that("APA labels partial eta squared only for rm_anova", {
  expect_match(run_test("rm_anova", measures = m)$apa, "\u03b7p\u00b2", fixed = TRUE)
  a <- run_test("anova", y = PlantGrowth$weight, group = PlantGrowth$group)$apa
  expect_match(a, "\u03b7\u00b2", fixed = TRUE)
  expect_false(grepl("\u03b7p", a, fixed = TRUE))
})

test_that("print shows the sphericity note", {
  expect_output(print(run_test("rm_anova", measures = m)), "Mauchly")
})

test_that("sphericity violation applies Greenhouse-Geisser", {
  set.seed(11)
  b <- rnorm(20); v <- data.frame(a = b, b = b + rnorm(20, sd = 0.1),
                                  c = b + rnorm(20, sd = 4), d = b + rnorm(20, sd = 0.1) * 40)
  r <- run_test("rm_anova", measures = v)
  expect_lt(r$sphericity$p, 0.05)
  expect_match(r$notes, "Greenhouse-Geisser")
  expect_false(all(r$df == round(r$df)))
})

test_that("rm_anova effect name is translated", {
  expect_equal(run_test("rm_anova", measures = m, lang = "tr")$effect$name, tr("eff_partial_eta2", "tr"))
  expect_equal(run_test("rm_anova", measures = m)$effect$name, "partial \u03b7\u00b2")
})
