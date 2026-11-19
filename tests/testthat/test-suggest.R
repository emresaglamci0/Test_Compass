ok <- structure(list(all_normal = TRUE), class = "tc_normality")
bad <- structure(list(all_normal = FALSE), class = "tc_normality")

test_that("suggest_test maps every design", {
  cases <- list(
    list("one", FALSE, ok, NULL, "t_one"), list("one", FALSE, bad, NULL, "wilcox_one"),
    list("two", TRUE, ok, NULL, "t_paired"), list("two", TRUE, bad, NULL, "wilcox_paired"),
    list("two", FALSE, ok, TRUE, "t_student"), list("two", FALSE, ok, FALSE, "t_welch"),
    list("two", FALSE, bad, NULL, "mann_whitney"),
    list("k", FALSE, ok, TRUE, "anova"), list("k", FALSE, ok, FALSE, "welch_anova"),
    list("k", FALSE, bad, NULL, "kruskal"),
    list("k", TRUE, ok, NULL, "rm_anova"), list("k", TRUE, bad, NULL, "friedman"))
  for (cs in cases) {
    r <- suggest_test(cs[[1]], TRUE, cs[[2]], cs[[3]], equal_var = cs[[4]])
    expect_equal(r$test, cs[[5]])
    expect_equal(r$parametric, cs[[3]]$all_normal)
    expect_gte(length(r$reasons), 3)
  }
})

test_that("suggest_test edge rules", {
  expect_equal(suggest_test("one", FALSE, normality = ok)$test, "none")
  expect_match(suggest_test("one", FALSE, normality = ok, lang = "tr")$reasons, "bağımsız")
  expect_error(suggest_test("k", TRUE, FALSE, ok))
  expect_error(suggest_test("two", TRUE, FALSE, list(all_normal = TRUE)), "check_normality")
})
