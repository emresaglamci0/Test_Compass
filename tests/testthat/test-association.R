test_that("chi-square returns observed counts and Holm-adjusted category comparisons", {
  counts <- rbind(A = c(X = 18, Y = 2), B = c(X = 2, Y = 18), C = c(X = 10, Y = 10))
  cells <- as.data.frame(as.table(counts))
  x <- rep(cells[[1]], cells$Freq)
  y <- rep(cells[[2]], cells$Freq)
  r <- run_chisq(c(x, NA), c(y, "X"), lang = "tr")
  ref <- chisq.test(counts, correct = FALSE)
  expect_equal(r$p, ref$p.value)
  expect_equal(r$df, 2)
  expect_equal(as.vector(r$association$observed), as.vector(counts))
  expect_equal(r$n_dropped, 1)
  expect_equal(r$effect$value, sqrt(unname(ref$statistic) / sum(counts)))
  raw_p <- vapply(seq_len(nrow(counts)), function(i) {
    fisher.test(rbind(counts[i, ], colSums(counts) - counts[i, ]))$p.value
  }, numeric(1))
  expect_equal(r$posthoc$p.adj, rep(p.adjust(raw_p, "holm"), 2))
  expect_equal(sum(r$posthoc$significant), 4)
  expect_null(run_chisq(rep(c("A", "B"), each = 20), rep(c("X", "Y"), 20))$posthoc)
})

test_that("sparse chi-square uses a reproducible Monte Carlo p value", {
  withr::local_seed(123)
  previous <- .Random.seed
  x <- rep(c("A", "B"), c(6, 3))
  y <- c(rep("X", 6), rep("Y", 3))
  r <- run_chisq(x, y)
  expect_identical(.Random.seed, previous)
  expect_identical(r$association$method, "monte_carlo")
  expect_null(r$df)
  expect_equal(r$p, run_chisq(x, y, lang = "tr")$p)
  expect_error(run_chisq(c("A", "A"), x[1:2]), tr("err_chi_levels"), fixed = TRUE)
})

test_that("correlation selects an appropriate method and validates paired values", {
  x <- qnorm(ppoints(24))
  y <- x + sin(seq_along(x)) / 5
  a <- run_correlation(c(x, NA, Inf), c(y, 1, 2))
  ref <- cor.test(x, y)
  expect_identical(a$association$method, "pearson")
  expect_equal(a$n_dropped, 2)
  expect_equal(a$df, 22)
  expect_equal(a$effect$value, unname(ref$estimate))
  expect_equal(a$association$conf.int, ref$conf.int)

  z <- c(y[-24], 100)
  b <- run_correlation(x, z)
  expect_identical(b$association$method, "spearman")
  expect_equal(b$p, cor.test(x, z, method = "spearman")$p.value)
  expect_null(b$df)
  ordinal <- ordered(rep(c("low", "middle", "high"), each = 8),
                     levels = c("low", "middle", "high"))
  o <- run_correlation(ordinal, x)
  expect_equal(o$effect$value, unname(cor.test(as.numeric(ordinal), x, method = "spearman", exact = FALSE)$estimate))
  expect_error(run_correlation(ordinal, x, "pearson"), tr("err_cor_ordinal"), fixed = TRUE)
  expect_error(run_correlation(rep(1, 5), seq_len(5)), tr("err_cor_constant"), fixed = TRUE)
})
