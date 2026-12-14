#' Check linear regression assumptions
#'
#' Fits `lm(y ~ x)` on complete cases and computes diagnostics: RESET
#' (linearity), Durbin-Watson (independence of residuals, rows in file order),
#' Breusch-Pagan (equal variance), VIF (multicollinearity, multiple regression
#' only) and residual normality (skewness and kurtosis within +/-1). Each
#' diagnostic comes with a suggestion; the student decides.
#'
#' @param y Numeric outcome vector.
#' @param x Data frame of numeric predictors (a numeric vector is accepted).
#' @param alpha Significance level for RESET and Breusch-Pagan suggestions.
#' @param lang Result language, either "en" or "tr".
#' @return A list of class `tc_regression_check` with the fitted model, data,
#'   diagnostics, suggestions and translated notes.
#' @export
check_regression <- function(y, x, alpha = 0.05, lang = "en") {
  if (is.numeric(x) && is.null(dim(x))) x <- data.frame(x = x)
  if (!is.numeric(y) || !is.data.frame(x) || ncol(x) < 1L || !all(vapply(x, is.numeric, logical(1))) ||
      length(y) != nrow(x))
    stop(tr("err_reg_types", lang), call. = FALSE)
  keep <- is.finite(y) & Reduce(`&`, lapply(x, is.finite))
  predictors <- names(x)
  data <- data.frame(`..tc_y..` = y[keep], x[keep, , drop = FALSE], check.names = FALSE)
  n <- nrow(data); n_dropped <- sum(!keep)
  k <- length(predictors)
  if (n < k + 4L) stop(tr("err_reg_too_few", lang, k + 4L), call. = FALSE)
  fit <- stats::lm(stats::reformulate(sprintf("`%s`", predictors), "..tc_y.."), data = data)
  if (stats::sd(data$..tc_y..) == 0 || anyNA(stats::coef(fit))) stop(tr("err_reg_singular", lang), call. = FALSE)

  aug <- data; aug$..tc_fit.. <- stats::fitted(fit)
  aug_fit <- stats::update(fit, . ~ . + I(..tc_fit..^2) + I(..tc_fit..^3), data = aug)
  a <- stats::anova(stats::update(fit, data = aug), aug_fit)
  reset <- list(F = a$F[2], df1 = a$Df[2], df2 = a$Res.Df[2], p = a$`Pr(>F)`[2])
  reset$suggested <- reset$p >= alpha

  e <- stats::residuals(fit)
  dw_stat <- sum(diff(e)^2) / sum(e^2)
  dw <- list(statistic = dw_stat, suggested = dw_stat >= 1.5 && dw_stat <= 2.5)

  b <- car::ncvTest(fit)
  bp <- list(chisq = b$ChiSquare, df = b$Df, p = b$p)
  bp$suggested <- bp$p >= alpha

  multiple <- k > 1L
  vif <- if (multiple) car::vif(fit) else NULL
  vif_suggested <- if (multiple) all(vif < 10) else NULL

  normality <- check_normality(e, lang = lang)
  normal <- all(normality$table$normal)

  f <- function(v, d = 2) fmt_num(v, d, lang)
  notes <- c(
    tr(if (reset$suggested) "reg_reset_ok" else "reg_reset_bad", lang, f(reset$F), fmt_p(reset$p, lang)),
    tr(if (dw$suggested) "reg_dw_ok" else "reg_dw_bad", lang, f(dw_stat)),
    tr("reg_dw_order_note", lang),
    tr(if (bp$suggested) "reg_bp_ok" else "reg_bp_bad", lang, f(bp$chisq), fmt_p(bp$p, lang)),
    if (multiple) tr(if (vif_suggested) "reg_vif_ok" else "reg_vif_bad", lang, f(max(vif))),
    tr(if (normal) "reg_normality_ok" else "reg_normality_bad", lang),
    if (n_dropped > 0) tr("n_dropped", lang, n_dropped))

  structure(list(fit = fit, data = data, predictors = predictors, multiple = multiple,
                 n = n, n_dropped = as.integer(n_dropped), reset = reset, dw = dw, bp = bp,
                 vif = vif, vif_suggested = vif_suggested, normality = normality,
                 notes = notes, lang = lang), class = "tc_regression_check")
}

#' Run linear regression with student-decided assumptions
#'
#' Computes [check_regression()], applies the student's assumption decisions and
#' stops (returning the reasons, no estimates) if any is "not met" or residual
#' normality fails the +/-1 rule. Otherwise returns the OLS result.
#'
#' @param y Numeric outcome vector.
#' @param x Data frame of numeric predictors (a numeric vector is accepted).
#' @param independent_obs,linear,independent_errors,equal_var Single TRUE/FALSE decisions.
#' @param no_multicollinearity Single TRUE/FALSE; required only with 2+ predictors.
#' @param alpha Significance level.
#' @param lang Result language, either "en" or "tr".
#' @return A tc_result with a `regression` component (check, model, coefficients),
#'   or a list with `test = "none"`, `reasons` and `check` when the analysis stops.
#' @export
run_regression <- function(y, x, independent_obs, linear, independent_errors, equal_var,
                           no_multicollinearity = NULL, alpha = 0.05, lang = "en") {
  flag <- function(v, name) {
    if (!is.logical(v) || length(v) != 1L || is.na(v)) stop(tr("err_flag", lang, name), call. = FALSE)
    v
  }
  association_alpha(alpha, lang)
  independent_obs <- flag(independent_obs, "independent_obs")
  linear <- flag(linear, "linear")
  independent_errors <- flag(independent_errors, "independent_errors")
  equal_var <- flag(equal_var, "equal_var")
  multiple <- is.data.frame(x) && ncol(x) > 1L
  if (multiple) no_multicollinearity <- flag(no_multicollinearity, "no_multicollinearity")
  if (!independent_obs)
    return(list(test = "none", reasons = tr("stop_not_independent", lang), check = NULL))

  check <- check_regression(y, x, alpha, lang)
  reasons <- c(
    if (!linear) tr("reg_stop_linear", lang),
    if (!independent_errors) tr("reg_stop_errors", lang),
    if (!equal_var) tr("reg_stop_equal_var", lang),
    if (check$multiple && !no_multicollinearity) tr("reg_stop_vif", lang),
    if (!check$normality$all_normal) tr("reg_stop_normality", lang))
  if (length(reasons)) return(list(test = "none", reasons = reasons, check = check))

  s <- summary(check$fit)
  fs <- unname(s$fstatistic)
  p <- stats::pf(fs[1], fs[2], fs[3], lower.tail = FALSE)
  r2 <- s$r.squared
  f2 <- r2 / (1 - r2)
  effect <- list(name = "f\u00b2", value = f2, magnitude_key = interpret_effect(f2, "f2"))
  r2_txt <- fmt_num(r2, 2, lang)
  if (lang != "tr") r2_txt <- sub("^0", "", r2_txt)
  apa <- sprintf("R\u00b2 = %s, F(%s, %s) = %s, p %s", r2_txt, fs[2], fs[3],
                 fmt_num(fs[1], 2, lang), fmt_p(p, lang))
  result <- new_tc_result(if (check$multiple) "reg_multiple" else "reg_simple",
                          c(F = fs[1]), c(fs[2], fs[3]), p, effect, apa, alpha,
                          check$n_dropped, lang = lang)
  cf <- s$coefficients
  beta <- c(NA_real_, cf[-1, 1] * vapply(check$data[check$predictors], stats::sd, 0) / stats::sd(check$data$..tc_y..))
  result$regression <- list(
    check = check,
    model = list(F = fs[1], df1 = fs[2], df2 = fs[3], p = p, r2 = r2, adj_r2 = s$adj.r.squared),
    coefficients = data.frame(term = c(tr("reg_intercept", lang), check$predictors),
                              B = unname(cf[, 1]), SE = unname(cf[, 2]), beta = unname(beta),
                              t = unname(cf[, 3]), p = unname(cf[, 4])))
  result
}

regression_tables <- function(check, result = NULL, lang = "en") {
  met <- function(ok) tr(if (isTRUE(ok)) "reg_met" else "reg_not_met", lang)
  p <- function(x) fmt_p(x, lang)
  d <- data.frame(
    check = c("RESET", "Durbin-Watson", "Breusch-Pagan", if (check$multiple) "VIF"),
    value = c(paste0("F = ", fmt_num(check$reset$F, 2, lang), ", p ", p(check$reset$p)),
              fmt_num(check$dw$statistic, 2, lang),
              paste0("\u03c7\u00b2 = ", fmt_num(check$bp$chisq, 2, lang), ", p ", p(check$bp$p)),
              if (check$multiple) fmt_num(max(check$vif), 2, lang)),
    suggestion = c(met(check$reset$suggested), met(check$dw$suggested), met(check$bp$suggested),
                   if (check$multiple) met(check$vif_suggested)))
  names(d) <- vapply(c("reg_col_check", "reg_col_value", "reg_col_suggestion"), tr, "", lang = lang)
  cf <- NULL
  if (!is.null(result)) {
    c0 <- result$regression$coefficients
    cf <- data.frame(c0$term, fmt_num(c0$B, 3, lang), fmt_num(c0$SE, 3, lang),
                     ifelse(is.na(c0$beta), "\u2014", fmt_num(c0$beta, 3, lang)),
                     fmt_num(c0$t, 2, lang), sub("^= ", "", vapply(c0$p, p, "")))
    names(cf) <- c(vapply(c("reg_col_term", "reg_col_b", "reg_col_se", "reg_col_beta"), tr, "", lang = lang), "t", "p")
  }
  mt <- NULL
  if (!is.null(result)) {
    m <- result$regression$model
    mt <- data.frame(c(tr("reg_r2", lang), tr("reg_adj_r2", lang)), fmt_num(c(m$r2, m$adj_r2), 3, lang))
    names(mt) <- c(tr("modern_measure", lang), tr("modern_value", lang))
  }
  list(diagnostics = d, model = mt, coefficients = cf)
}

draw_regression_plot <- function(check, palette = "color", lang = "en") {
  ink <- if (palette == "bw") "#292929" else "#245D72"
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old))
  graphics::par(bg = "white", mar = c(4.5, 4.5, 3, 1))
  fit <- stats::fitted(check$fit); res <- stats::residuals(check$fit)
  graphics::plot(fit, res, pch = 19, col = grDevices::adjustcolor(ink, .65),
                 xlab = tr("reg_plot_x", lang), ylab = tr("reg_plot_y", lang), main = tr("reg_plot_title", lang))
  graphics::abline(h = 0, lty = 2, col = "grey40")
  graphics::lines(stats::lowess(fit, res), col = ink, lwd = 2)
}

write_regression_png <- function(file, check, palette, lang) {
  grDevices::png(file, width = 8, height = 5, units = "in", res = 300, bg = "white")
  on.exit(grDevices::dev.off())
  draw_regression_plot(check, palette, lang)
}
