association_pairs <- function(x, y, lang) {
  if (length(x) != length(y)) stop(tr("err_assoc_length", lang), call. = FALSE)
  keep <- !is.na(x) & !is.na(y)
  if (is.numeric(x)) keep <- keep & is.finite(x)
  if (is.numeric(y)) keep <- keep & is.finite(y)
  list(x = x[keep], y = y[keep], n = sum(keep), n_dropped = sum(!keep))
}

association_explanation <- function(result, alpha, lang) {
  key <- if (result$p < alpha) "assoc_expl_sig" else "assoc_expl_nonsig"
  tr(key, lang, fmt_num(alpha, 2, lang), fmt_p(result$p, lang),
     tr(result$effect$magnitude_key, lang))
}
association_alpha <- function(alpha, lang) {
  if (!is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) || alpha <= 0 || alpha >= 1)
    stop(tr("ui_need_numbers", lang), call. = FALSE)
}

# Each cell is tested against the remaining row and column categories.
# Mirrored 2 x 2 contrasts contribute only once to the Holm correction.
chisq_cells <- function(observed, expected, alpha) {
  cells <- expand.grid(row = seq_len(nrow(observed)), column = seq_len(ncol(observed)))
  row_totals <- rowSums(observed)
  column_totals <- colSums(observed)
  n <- sum(observed)
  tested <- cells$row <= (if (nrow(observed) == 2L) 1L else nrow(observed))
  tested <- tested & cells$column <= (if (ncol(observed) == 2L) 1L else ncol(observed))
  p <- vapply(which(tested), function(k) {
    i <- cells$row[k]
    j <- cells$column[k]
    a <- observed[i, j]
    b <- row_totals[i] - a
    c <- column_totals[j] - a
    stats::fisher.test(matrix(c(a, b, c, n - a - b - c), nrow = 2L), conf.int = FALSE)$p.value
  }, numeric(1))
  row_id <- if (nrow(observed) == 2L) 1L else cells$row
  column_id <- if (ncol(observed) == 2L) 1L else cells$column
  key <- row_id + (column_id - 1L) * nrow(observed)
  adjusted <- stats::p.adjust(p, method = "holm")[match(key, which(tested))]
  data.frame(row = rownames(observed)[cells$row], column = colnames(observed)[cells$column],
             observed = as.vector(observed), expected = as.vector(expected),
             p.adj = adjusted, significant = adjusted < alpha)
}

#' Test independence of two categorical variables
#'
#' Computes Pearson's chi-squared statistic without a continuity correction.
#' With sparse expected counts, its p-value is estimated from 19,999
#' fixed-margin Monte Carlo samples with a reproducible seed. A significant
#' result triggers two-sided Fisher exact tests of each category combination
#' against the remaining categories, with Holm adjustment over unique contrasts.
#'
#' @param x,y Equal-length vectors of categorical observations, including
#'   factors, character labels, logical values or numeric category codes.
#' @param alpha Significance level.
#' @param lang Result language, either "en" or "tr".
#' @return A tc_result with Cramer's V and an association component containing
#'   observed and expected counts, the p-value method and optional cell tests.
#' @export
run_chisq <- function(x, y, alpha = 0.05, lang = "en") {
  association_alpha(alpha, lang)
  categorical <- function(z) is.factor(z) || is.character(z) || is.logical(z) || is.numeric(z)
  if (!categorical(x) || !categorical(y)) stop(tr("err_chi_types", lang), call. = FALSE)
  d <- association_pairs(x, y, lang)
  d$x <- droplevels(factor(d$x))
  d$y <- droplevels(factor(d$y))
  dims <- c(nlevels(d$x), nlevels(d$y))
  if (min(dims) < 2L) stop(tr("err_chi_levels", lang), call. = FALSE)
  if (prod(dims) > 2500) stop(tr("err_chi_large", lang), call. = FALSE)

  observed <- table(d$x, d$y)
  expected <- outer(rowSums(observed), colSums(observed)) / d$n
  low <- sum(expected < 5)
  sparse <- any(expected < 1) || low / length(expected) > 0.2
  draws <- 19999L
  fit <- if (sparse) {
    withr::with_seed(1L, stats::chisq.test(observed, simulate.p.value = TRUE, B = draws))
  } else {
    suppressWarnings(stats::chisq.test(observed, correct = FALSE))
  }
  df <- if (sparse) NULL else unname(fit$parameter)
  statistic <- stats::setNames(unname(fit$statistic), "\u03c7\u00b2")
  v <- sqrt(unname(statistic) / (d$n * (min(dims) - 1L)))
  effect <- list(name = "Cram\u00e9r's V", value = v,
                 magnitude_key = interpret_effect(v * sqrt(min(dims) - 1L), "r"))
  apa <- tr(if (sparse) "apa_chisq_sim" else "apa_chisq", lang,
            if (sparse) d$n else paste0(fmt_df(df, lang), ", N = ", d$n),
            fmt_num(statistic, 2, lang), fmt_p(fit$p.value, lang), fmt_num(v, 2, lang))
  posthoc <- if (fit$p.value < alpha) chisq_cells(observed, fit$expected, alpha)
  result <- new_tc_result("chisq", statistic, df, fit$p.value, effect, apa,
                          alpha, d$n_dropped, posthoc, lang)
  result$explanation <- association_explanation(result, alpha, lang)
  result$association <- list(
    kind = "chisq", n = d$n, method = if (sparse) "monte_carlo" else "pearson",
    observed = observed, expected = fit$expected,
    diagnostics = c(tr("assoc_n", lang, d$n),
                    tr("chi_expected_check", lang, low, length(expected), fmt_num(min(expected), 2, lang)),
                    if (sparse) tr("chi_simulation", lang, draws) else tr("chi_asymptotic", lang))
  )
  if (!is.null(posthoc)) {
    result$notes <- c(tr("chi_posthoc_method", lang),
                      if (!any(posthoc$significant)) tr("chi_no_significant_cells", lang))
  }
  result
}

#' Test correlation between two variables
#'
#' Automatic selection uses Spearman for ordered factors or numeric variables
#' outside the package's normality rule. Otherwise it uses Pearson. Inspect the
#' scatterplot for linearity, monotonicity and influential points before
#' interpreting either result. Two values in each pair are measured on the
#' same unit, and different observation pairs must be independent. Pass a method explicitly to override the numeric
#' normality rule. Ordered factors are analyzed using Spearman.
#'
#' @param x,y Equal-length numeric vectors or ordered factors.
#' @param method "auto", "pearson" or "spearman".
#' @param alpha Significance level and complement of the Pearson confidence level.
#' @param lang Result language, either "en" or "tr".
#' @return A tc_result whose association component records the method, sample
#'   size, normality diagnostics and Pearson confidence interval when available.
#' @export
run_correlation <- function(x, y, method = c("auto", "pearson", "spearman"),
                            alpha = 0.05, lang = "en") {
  method <- match.arg(method)
  association_alpha(alpha, lang)
  supported <- function(z) is.numeric(z) || is.ordered(z)
  if (!supported(x) || !supported(y)) stop(tr("err_cor_types", lang), call. = FALSE)
  ordinal <- c(is.ordered(x), is.ordered(y))
  if (any(ordinal) && method == "pearson") stop(tr("err_cor_ordinal", lang), call. = FALSE)
  d <- association_pairs(x, y, lang)
  if (d$n < 3L) stop(tr("err_cor_pairs", lang), call. = FALSE)
  d$x <- as.numeric(d$x)
  d$y <- as.numeric(d$y)
  if (length(unique(d$x)) < 2L || length(unique(d$y)) < 2L)
    stop(tr("err_cor_constant", lang), call. = FALSE)

  moments <- t(vapply(list(d$x, d$y), function(z) {
    if (length(z) < 4L) return(c(skewness = NA_real_, kurtosis = NA_real_))
    skew_kurt(z)
  }, c(skewness = 0, kurtosis = 0)))
  moments[ordinal, ] <- NA_real_
  normal <- apply(moments, 1L, function(row) all(is.finite(row) & abs(row) <= 1))
  reason <- if (method != "auto") "cor_manual" else if (any(ordinal)) "cor_ordinal" else
    if (all(normal)) "cor_normal" else "cor_rank"
  if (method == "auto") method <- if (all(normal)) "pearson" else "spearman"
  ties <- anyDuplicated(d$x) > 0L || anyDuplicated(d$y) > 0L
  fit <- stats::cor.test(d$x, d$y, method = method, conf.level = 1 - alpha,
                        exact = if (method == "spearman" && ties) FALSE else NULL)
  coefficient <- unname(fit$estimate)
  if (!is.finite(coefficient) || !is.finite(fit$p.value))
    stop(tr("err_cor_undefined", lang), call. = FALSE)
  symbol <- if (method == "pearson") "r" else "\u03c1"
  effect <- list(name = symbol, value = coefficient, magnitude_key = interpret_effect(coefficient, "r"))
  df <- if (method == "pearson") unname(fit$parameter) else NULL
  apa <- paste0(symbol, if (is.null(df)) "" else paste0("(", df, ")"),
                " = ", fmt_num(coefficient, 2, lang), ", p ", fmt_p(fit$p.value, lang),
                ", N = ", d$n)
  if (!is.null(fit$conf.int)) {
    apa <- paste0(apa, ", ", tr("cor_ci", lang, fmt_num(100 * (1 - alpha), 2, lang),
      fmt_num(fit$conf.int[1], 2, lang), fmt_num(fit$conf.int[2], 2, lang)))
  }
  result <- new_tc_result(paste0("cor_", method), fit$statistic, df, fit$p.value,
                          effect, apa, alpha, d$n_dropped, lang = lang)
  result$explanation <- association_explanation(result, alpha, lang)
  result$association <- list(
    kind = "cor", method = method, n = d$n, moments = moments, normal = normal,
    ordinal = ordinal, conf.int = fit$conf.int,
    points = data.frame(x = d$x, y = d$y),
    diagnostics = c(tr("assoc_n", lang, d$n), tr(reason, lang),
                    if (method == "spearman" && ties) tr("cor_ties", lang), tr("cor_shape", lang))
  )
  result
}


association_tables <- function(result, labels, lang) {
  a <- result$association
  if (a$kind == "cor") {
    moments <- data.frame(labels, fmt_num(a$moments[, "skewness"], 2, lang),
                          fmt_num(a$moments[, "kurtosis"], 2, lang),
                          ifelse(a$ordinal | !is.finite(a$moments[, 1L]), tr("df_not_applicable", lang),
                                 ifelse(a$normal, tr("ui_yes", lang), tr("ui_no", lang))))
    names(moments) <- vapply(c("cor_variable", "col_skewness", "col_kurtosis", "col_normal"),
                            tr, "", lang = lang)
    return(list(cor_diagnostics = moments))
  }

  observed <- data.frame(rownames(a$observed), unclass(a$observed), check.names = FALSE)
  names(observed) <- make.unique(c(labels[1], colnames(a$observed)))
  if (ncol(a$observed) > 7L) {
    observed <- data.frame(rep(rownames(a$observed), ncol(a$observed)),
                          rep(colnames(a$observed), each = nrow(a$observed)),
                          as.vector(a$observed))
    names(observed) <- make.unique(c(labels, tr("chi_observed", lang)))
  }
  out <- list(chi_contingency = observed)
  if (!is.null(result$posthoc)) {
    p <- result$posthoc
    p <- p[order(p$p.adj, -abs(p$observed - p$expected)), , drop = FALSE]
    direction <- ifelse(p$observed > p$expected, "chi_above",
                        ifelse(p$observed < p$expected, "chi_below", "chi_no_difference"))
    table <- data.frame(p$row, p$column, p$observed, fmt_num(p$expected, 2, lang),
                        vapply(direction, tr, "", lang = lang),
                        vapply(p$p.adj, function(x) sub("^= ", "", fmt_p(x, lang)), ""),
                        ifelse(p$significant, tr("ui_yes", lang), tr("ui_no", lang)))
    names(table) <- vapply(c("chi_row_category", "chi_col_category", "chi_observed", "chi_expected",
                             "chi_direction", "col_p_adj", "chi_significant"), tr, "", lang = lang)
    out$chi_posthoc <- table
  }
  out
}

draw_association_plot <- function(result, labels, palette = "color", lang = "en") {
  a <- result$association
  ink <- if (palette == "bw") "#292929" else "#245D72"
  old <- graphics::par(no.readonly = TRUE)
  on.exit(graphics::par(old))
  graphics::par(bg = "white", mar = c(4.5, 4.5, 3, 1))
  if (a$kind == "cor") {
    graphics::plot(a$points$x, a$points$y, pch = 19, col = grDevices::adjustcolor(ink, .65),
                   xlab = labels[1], ylab = labels[2], main = tr("cor_plot", lang))
    if (a$method == "pearson") {
      graphics::abline(stats::lm(a$points$y ~ a$points$x), col = ink, lwd = 2)
    }
  } else {
    colors <- if (palette == "bw") grDevices::gray.colors(ncol(a$observed), start = .25, end = .90) else
      grDevices::hcl.colors(ncol(a$observed), "Dark 3")
    graphics::mosaicplot(unclass(a$observed), color = colors,
                         xlab = labels[1], ylab = labels[2], main = tr("chi_plot", lang))
  }
}

write_association_png <- function(file, result, labels, palette, lang) {
  grDevices::png(file, width = 8, height = 5, units = "in", res = 300, bg = "white")
  on.exit(grDevices::dev.off())
  draw_association_plot(result, labels, palette, lang)
}

