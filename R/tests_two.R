need_arg <- function(x, what, lang) if (is.null(x)) stop(tr("err_need_input", lang, what), call. = FALSE)

need_numeric <- function(y, lang) {
  need_arg(y, "y", lang)
  if (!is.numeric(y)) stop(tr("err_not_numeric", lang), call. = FALSE)
}

fmt_df <- function(df, lang) {
  if (!length(df)) return(tr("df_not_applicable", lang))
  fmt_num(df, if (all(df == round(df))) 0 else 2, lang)
}

# Shared by the t tests: `h` is a t.test result, `d` the cohens_d tibble.
t_result <- function(id, h, d, alpha, n_dropped, lang) {
  eff <- list(name = "Cohen's d", value = unname(d$effsize), magnitude_key = interpret_effect(d$effsize, "d"))
  apa <- tr("apa_t", lang, fmt_df(h$parameter, lang), fmt_num(h$statistic, 2, lang),
            fmt_p(h$p.value, lang), fmt_num(d$effsize, 2, lang))
  new_tc_result(id, h$statistic, unname(h$parameter), h$p.value, eff, apa, alpha, n_dropped, lang = lang)
}

wilcox_result <- function(id, h, e, alpha, n_dropped, lang) {
  eff <- list(name = "r", value = unname(e$effsize), magnitude_key = interpret_effect(e$effsize, "r"))
  apa <- tr("apa_wilcox", lang, names(h$statistic), fmt_num(h$statistic, 2, lang), fmt_p(h$p.value, lang),
            fmt_num(e$effsize, 2, lang))
  new_tc_result(id, h$statistic, NULL, h$p.value, eff, apa, alpha, n_dropped, lang = lang)
}

# Two complete-case groups: list(y, g (2-level factor), n_dropped).
two_groups <- function(y, group, lang) {
  need_numeric(y, lang); need_arg(group, "group", lang)
  if (length(group) != length(y)) stop(tr("err_group_length", lang), call. = FALSE)
  ok <- is.finite(y) & !is.na(group)
  g <- factor(group[ok])
  if (nlevels(g) != 2) stop(tr("err_two_levels", lang, nlevels(g)), call. = FALSE)
  if (any(table(g) < 2)) stop(tr("err_small_group", lang), call. = FALSE)
  list(y = y[ok], g = g, n_dropped = sum(!ok))
}

# Two complete-case paired columns, plus long form (g = column name, in order).
paired_long <- function(measures, lang) {
  need_arg(measures, "measures", lang)
  if (ncol(measures) != 2) stop(tr("err_two_cols", lang, ncol(measures)), call. = FALSE)
  if (!all(vapply(measures, is.numeric, logical(1)))) stop(tr("err_not_numeric", lang), call. = FALSE)
  m <- measures[stats::complete.cases(measures) & is.finite(measures[[1]]) & is.finite(measures[[2]]), , drop = FALSE]
  if (nrow(m) < 2) stop(tr("err_small_group", lang), call. = FALSE)
  list(a = m[[1]], b = m[[2]], n_dropped = nrow(measures) - nrow(m),
       long = data.frame(y = c(m[[1]], m[[2]]),
                         g = factor(rep(names(m), each = nrow(m)), levels = names(m))))
}

run_t_one <- function(y, mu, alpha, alternative, lang, ...) {
  need_numeric(y, lang)
  x <- y[!is.na(y)]
  h <- stats::t.test(x, mu = mu, alternative = alternative, conf.level = 1 - alpha)
  d <- rstatix::cohens_d(data.frame(y = x), y ~ 1, mu = mu)
  t_result("t_one", h, d, alpha, length(y) - length(x), lang)
}

run_wilcox_one <- function(y, mu, alpha, alternative, lang, ...) {
  need_numeric(y, lang)
  x <- y[!is.na(y)]
  h <- suppressWarnings(stats::wilcox.test(x, mu = mu, alternative = alternative, conf.level = 1 - alpha))
  e <- suppressWarnings(rstatix::wilcox_effsize(data.frame(y = x), y ~ 1, mu = mu))
  wilcox_result("wilcox_one", h, e, alpha, length(y) - length(x), lang)
}

run_t_indep <- function(id, var.equal, y, group, alpha, alternative, lang) {
  s <- two_groups(y, group, lang)
  h <- stats::t.test(s$y ~ s$g, var.equal = var.equal, alternative = alternative, conf.level = 1 - alpha)
  d <- rstatix::cohens_d(data.frame(y = s$y, g = s$g), y ~ g, var.equal = var.equal)
  t_result(id, h, d, alpha, s$n_dropped, lang)
}
run_t_student <- function(y, group, alpha, alternative, lang, ...)
  run_t_indep("t_student", TRUE, y, group, alpha, alternative, lang)
run_t_welch <- function(y, group, alpha, alternative, lang, ...)
  run_t_indep("t_welch", FALSE, y, group, alpha, alternative, lang)

run_mann_whitney <- function(y, group, alpha, alternative, lang, ...) {
  s <- two_groups(y, group, lang)
  h <- suppressWarnings(stats::wilcox.test(s$y ~ s$g, alternative = alternative, conf.level = 1 - alpha))
  e <- suppressWarnings(rstatix::wilcox_effsize(data.frame(y = s$y, g = s$g), y ~ g, alternative = alternative))
  wilcox_result("mann_whitney", h, e, alpha, s$n_dropped, lang)
}

run_t_paired <- function(measures, alpha, alternative, lang, ...) {
  p <- paired_long(measures, lang)
  h <- stats::t.test(p$a, p$b, paired = TRUE, alternative = alternative, conf.level = 1 - alpha)
  d <- rstatix::cohens_d(p$long, y ~ g, paired = TRUE)
  t_result("t_paired", h, d, alpha, p$n_dropped, lang)
}

run_wilcox_paired <- function(measures, alpha, alternative, lang, ...) {
  p <- paired_long(measures, lang)
  h <- suppressWarnings(stats::wilcox.test(p$a, p$b, paired = TRUE, alternative = alternative, conf.level = 1 - alpha))
  e <- suppressWarnings(rstatix::wilcox_effsize(p$long, y ~ g, paired = TRUE, alternative = alternative))
  wilcox_result("wilcox_paired", h, e, alpha, p$n_dropped, lang)
}
