# Dispatch table: test id -> function(y, group, measures, mu, alpha, alternative, lang).
# Tasks 6/7 add one entry each (tests_k.R, tests_rm.R).
test_registry <- function() {
  list(t_one = run_t_one, wilcox_one = run_wilcox_one,
       t_student = run_t_student, t_welch = run_t_welch, mann_whitney = run_mann_whitney,
       t_paired = run_t_paired, wilcox_paired = run_wilcox_paired,
       anova = run_anova, welch_anova = run_welch_anova, kruskal = run_kruskal,
       rm_anova = run_rm_anova, friedman = run_friedman)
}

#' Run a hypothesis test with effect size and APA text
#'
#' @param test Test id as returned by [suggest_test()], e.g. `"t_student"`.
#' @param y Numeric vector (one-sample and independent-group tests).
#' @param group Grouping vector (independent-group tests).
#' @param measures Data frame, one column per measurement (paired/repeated tests).
#' @param mu Null value for one-sample tests.
#' @param alpha Significance level.
#' @param alternative `"two.sided"`, `"less"` or `"greater"`.
#' @param lang `"en"` or `"tr"`.
#' @return A `tc_result`: list with `test`, `statistic`, `df`, `p`, `effect`
#'   (`name`, `value`, `magnitude_key`), `posthoc`, `n_dropped`, `apa`, `explanation`.
#' @export
run_test <- function(test, y = NULL, group = NULL, measures = NULL, mu = 0,
                     alpha = 0.05, alternative = "two.sided", lang = "en") {
  f <- test_registry()[[test]]
  if (is.null(f)) stop(tr("err_unknown_test", lang, test), call. = FALSE)
  f(y = y, group = group, measures = measures, mu = mu, alpha = alpha,
    alternative = alternative, lang = lang)
}

# Shared constructor: builds the explanation; `apa` is the already formatted APA string.
new_tc_result <- function(test, statistic, df, p, effect, apa, alpha, n_dropped = 0L,
                          posthoc = NULL, lang = "en") {
  mag <- tr(effect$magnitude_key, lang)
  key <- if (p < alpha) "expl_sig" else "expl_nonsig"
  explanation <- tr(key, lang, fmt_num(alpha, 2, lang), fmt_p(p, lang),
                    sprintf("%s = %s (%s)", effect$name, fmt_num(effect$value, 2, lang), mag))
  structure(list(test = tr(paste0("test_", test), lang), statistic = statistic, df = df,
                 p = p, effect = effect, posthoc = posthoc, n_dropped = n_dropped,
                 apa = apa, explanation = explanation, lang = lang), class = "tc_result")
}

#' @export
print.tc_result <- function(x, ...) {
  l <- x$lang
  cat(tr("lbl_test", l), ": ", x$test, "\n", sep = "")
  cat(tr("lbl_statistic", l), ": ", names(x$statistic), " = ", fmt_num(x$statistic, 2, l), "\n", sep = "")
  if (!is.null(x$df)) cat("df: ", paste(fmt_df(x$df, l), collapse = ", "), "\n", sep = "")
  cat("p ", fmt_p(x$p, l), "\n", sep = "")
  cat(tr("lbl_effect", l), ": ", x$effect$name, " = ", fmt_num(x$effect$value, 2, l),
      " (", tr(x$effect$magnitude_key, l), ")\n", sep = "")
  cat("\n", x$apa, "\n", x$explanation, "\n", sep = "")
  if (length(x$notes)) cat(x$notes, sep = "
")
  if (x$n_dropped > 0) cat(tr("lbl_dropped", l), ": ", x$n_dropped, "\n", sep = "")
  if (!is.null(x$posthoc)) { cat("\n"); print(x$posthoc, row.names = FALSE) }
  invisible(x)
}
