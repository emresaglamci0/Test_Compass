#' Suggest a hypothesis test
#'
#' @param design `"one"` (one sample), `"two"` or `"k"` (three or more) samples.
#' @param independent_obs Are observations independent? If `FALSE`, returns `"none"`.
#' @param paired Paired/repeated measurements (ignored for `"one"`).
#' @param normality A `tc_normality` object from [check_normality()].
#' @param equal_var `TRUE`/`FALSE`; required only for independent parametric
#'   designs (`"two"`/`"k"`), ignored otherwise.
#' @param lang `"en"` or `"tr"`.
#' @return A list with `test` (id), `parametric` and `reasons`.
#' @export
suggest_test <- function(design = c("one", "two", "k"), independent_obs, paired = FALSE,
                         normality, equal_var = NULL, lang = "en") {
  design <- match.arg(design)
  for (a in c("independent_obs", "paired")) {
    v <- get(a)
    if (!(is.logical(v) && length(v) == 1 && !is.na(v))) stop(tr("err_flag", lang, a), call. = FALSE)
  }
  if (!inherits(normality, "tc_normality")) stop(tr("err_not_normality", lang), call. = FALSE)
  if (!independent_obs)
    return(list(test = "none", parametric = NA, reasons = tr("stop_not_independent", lang)))
  par <- isTRUE(normality$all_normal)
  indep_groups <- design != "one" && !paired
  if (indep_groups && par && is.null(equal_var)) stop(tr("err_need_equal_var", lang), call. = FALSE)
  eq <- isTRUE(equal_var)
  test <- if (design == "one") {
    if (par) "t_one" else "wilcox_one"
  } else if (design == "two") {
    if (paired) { if (par) "t_paired" else "wilcox_paired" }
    else if (!par) "mann_whitney" else if (eq) "t_student" else "t_welch"
  } else {
    if (paired) { if (par) "rm_anova" else "friedman" }
    else if (!par) "kruskal" else if (eq) "anova" else "welch_anova"
  }
  dkey <- if (design == "one") "reason_design_one" else
    paste0("reason_design_", design, if (paired) "_paired" else "_indep")
  reasons <- c(tr("reason_independent", lang), tr(dkey, lang),
               if (par) tr("reason_normal_ok", lang),
               if (indep_groups && par) tr(if (eq) "reason_equal_var" else "reason_unequal_var", lang),
               tr(if (par) "suggest_parametric" else "suggest_nonparametric", lang,
                  tr(paste0("test_", test), lang)))
  list(test = test, parametric = par, reasons = reasons)
}
