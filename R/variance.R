#' Levene test for equal variances (suggestion only)
#'
#' Uses `car::leveneTest()` (median-centred). The result is a suggestion; the
#' user makes the final equal-variance decision.
#'
#' @param y Numeric vector.
#' @param group Grouping vector.
#' @param alpha Significance level.
#' @param lang `"en"` or `"tr"`.
#' @return A list with `F`, `df1`, `df2`, `p`, `equal_suggested` and `note`.
#' @export
check_variance <- function(y, group, alpha = 0.05, lang = "en") {
  if (!is.numeric(y)) stop(tr("err_not_numeric", lang), call. = FALSE)
  if (length(group) != length(y)) stop(tr("err_group_length", lang), call. = FALSE)
  keep <- is.finite(y) & !is.na(group)
  lt <- car::leveneTest(y[keep] ~ factor(group[keep]))
  p <- lt[["Pr(>F)"]][1]
  equal <- p >= alpha
  list(F = lt[["F value"]][1], df1 = lt[["Df"]][1], df2 = lt[["Df"]][2], p = p,
       equal_suggested = equal,
       note = tr(if (equal) "lev_equal" else "lev_unequal", lang, fmt_num(p, 3, lang)))
}
