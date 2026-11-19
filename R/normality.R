#' Bias-corrected skewness and excess kurtosis
#'
#' @param x Numeric vector without missing values.
#' @return Named vector `c(skewness = G1, kurtosis = G2)` (G2 is excess kurtosis).
#' @export
skew_kurt <- function(x) {
  n <- length(x)
  z <- x - mean(x)
  m2 <- mean(z^2)
  g1 <- mean(z^3) / m2^1.5
  g2 <- mean(z^4) / m2^2 - 3
  c(skewness = g1 * sqrt(n * (n - 1)) / (n - 2),
    kurtosis = (n - 1) / ((n - 2) * (n - 3)) * ((n + 1) * g2 + 6))
}

#' Check normality (per group) with the +-1 rule and normality tests
#'
#' A group is treated as normal when skewness and excess kurtosis are both
#' within -1 and +1. Shapiro-Wilk, Kolmogorov-Smirnov and Lilliefors p-values
#' are reported alongside.
#'
#' @param x Numeric vector.
#' @param group Optional grouping vector (factor levels or sorted unique values set the row order).
#' @param lang `"en"` or `"tr"`.
#' @return An object of class `tc_normality`: a list with `table`, `all_normal`,
#'   `n_dropped` and `notes`.
#' @export
check_normality <- function(x, group = NULL, lang = "en") {
  if (!is.numeric(x)) stop(tr("err_not_numeric", lang), call. = FALSE)
  if (!is.null(group) && length(group) != length(x)) stop(tr("err_group_length", lang), call. = FALSE)
  keep <- is.finite(x) & (if (is.null(group)) TRUE else !is.na(group))
  n_dropped <- sum(!keep)
  x <- x[keep]
  if (is.null(group)) {
    g <- rep(tr("group_all", lang), length(x)); lev <- g[1]
  } else {
    group <- group[keep]
    lev <- if (is.factor(group)) levels(group) else sort(unique(group))
    g <- as.character(group); lev <- as.character(lev)
  }
  lev <- intersect(lev, g)
  rows <- lapply(lev, function(l) {
    v <- x[g == l]; n <- length(v)
    const <- n < 2 || stats::sd(v) == 0
    sk <- if (const || n < 4) c(skewness = NA_real_, kurtosis = NA_real_) else skew_kurt(v)
    sw <- if (!const && n >= 3 && n <= 5000) stats::shapiro.test(v)$p.value else NA_real_
    ks <- if (!const) suppressWarnings(stats::ks.test(v, "pnorm", mean(v), stats::sd(v))$p.value) else NA_real_
    li <- if (!const && n >= 5) nortest::lillie.test(v)$p.value else NA_real_
    data.frame(group = l, n = n, skewness = sk[["skewness"]], kurtosis = sk[["kurtosis"]],
               sw_p = sw, ks_p = ks, lillie_p = li,
               normal = !is.na(sk[["skewness"]]) && all(abs(sk) <= 1), const = const,
               stringsAsFactors = FALSE)
  })
  tab <- do.call(rbind, rows)

  notes <- character()
  for (i in seq_len(nrow(tab))) {
    r <- tab[i, ]; l <- r$group; n <- r$n
    if (r$const) { notes <- c(notes, tr("constant_variable", lang, l)); next }
    notes <- c(notes, if (is.na(r$skewness)) tr("nrm_too_few", lang, l, n) else
      tr(if (r$normal) "nrm_group_normal" else "nrm_group_not_normal", lang, l,
         fmt_num(r$skewness, 2, lang), fmt_num(r$kurtosis, 2, lang)))
    notes <- c(notes, tr(if (n < 30) "n_lt30" else if (n < 50) "n_lt50" else if (n < 300) "n_ge50" else "n_ge300", lang, l))
    if (is.na(r$sw_p)) notes <- c(notes, tr("sw_not_applicable", lang, l))
    ps <- c(sw_p = r$sw_p, ks_p = r$ks_p, lillie_p = r$lillie_p)
    nm <- c(sw_p = "Shapiro-Wilk", ks_p = "Kolmogorov-Smirnov", lillie_p = "Lilliefors")
    if (r$normal && any(ps < 0.05, na.rm = TRUE)) {
      notes <- c(notes, tr("test_disagree", lang, l, paste(nm[which(ps < 0.05)], collapse = ", ")))
    } else if (!r$normal && any(!is.na(ps)) && all(ps >= 0.05, na.rm = TRUE)) {
      notes <- c(notes, tr("test_disagree_low_power", lang, l))
    }
  }
  notes <- c(notes, tr("ks_note", lang))
  if (n_dropped > 0) notes <- c(notes, tr("n_dropped", lang, n_dropped))
  tab$const <- NULL
  structure(list(table = tab, all_normal = all(tab$normal),
                 n_dropped = as.integer(n_dropped), notes = notes, lang = lang),
            class = "tc_normality")
}

#' @export
print.tc_normality <- function(x, ...) {
  lang <- x$lang
  cat(tr("nrm_title", lang), "\n", sep = "")
  tab <- x$table
  for (p in c("sw_p", "ks_p", "lillie_p")) tab[[p]] <- vapply(tab[[p]], function(v) sub("^= ", "", fmt_p(v, lang)), "")
  tab$skewness <- fmt_num(tab$skewness, 2, lang); tab$kurtosis <- fmt_num(tab$kurtosis, 2, lang)
  print(tab, row.names = FALSE)
  cat("\n", paste0("- ", x$notes, collapse = "\n"), "\n", sep = "")
  cat("\n", tr(if (x$all_normal) "nrm_all_normal" else "nrm_not_all_normal", lang), "\n", sep = "")
  invisible(x)
}
