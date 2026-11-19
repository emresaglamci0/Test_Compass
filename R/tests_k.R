# Complete-case k groups: list(y, g (>= 3-level factor), n_dropped).
k_groups <- function(y, group, lang) {
  need_numeric(y, lang); need_arg(group, "group", lang)
  if (length(group) != length(y)) stop(tr("err_group_length", lang), call. = FALSE)
  ok <- is.finite(y) & !is.na(group)
  g <- factor(group[ok])
  if (nlevels(g) < 3) stop(tr("err_k_levels", lang), call. = FALSE)
  if (any(table(g) < 2)) stop(tr("err_small_group", lang), call. = FALSE)
  list(y = y[ok], g = g, d = data.frame(y = y[ok], g = g), n_dropped = sum(!ok))
}

# Shared by the k-sample tests; post-hoc only when omnibus p < alpha.
k_result <- function(id, stat, df, p, eff, apa, posthoc_fun, s, alpha, lang) {
  ph <- if (p < alpha) as.data.frame(posthoc_fun(s$d, y ~ g)) else NULL
  r <- new_tc_result(id, stat, df, p, eff, apa, alpha, s$n_dropped, posthoc = ph, lang = lang)
  if (!is.null(ph)) r$explanation <- paste(r$explanation, tr("expl_posthoc", lang))
  r
}

anova_result <- function(id, h, df, s, alpha, posthoc_fun, lang) {
  e <- rstatix::eta_squared(stats::aov(y ~ g, s$d))
  eff <- list(name = "\u03b7\u00b2", value = unname(e), magnitude_key = interpret_effect(e, "eta2"))
  apa <- tr("apa_f", lang, fmt_df(df[1], lang), fmt_df(df[2], lang), fmt_num(h$statistic, 2, lang),
            fmt_p(h$p.value, lang), fmt_num(e, 2, lang))
  k_result(id, h$statistic, unname(df), h$p.value, eff, apa, posthoc_fun, s, alpha, lang)
}

run_anova <- function(y, group, alpha, lang, ...) {
  s <- k_groups(y, group, lang)
  a <- summary(stats::aov(y ~ g, s$d))[[1]]
  h <- list(statistic = c(F = a[1, "F value"]), p.value = a[1, "Pr(>F)"])
  names(h$statistic) <- "F"
  anova_result("anova", h, c(a[1, "Df"], a[2, "Df"]), s, alpha, rstatix::tukey_hsd, lang)
}

run_welch_anova <- function(y, group, alpha, lang, ...) {
  s <- k_groups(y, group, lang)
  h <- stats::oneway.test(y ~ g, s$d, var.equal = FALSE)
  names(h$statistic) <- "F"
  anova_result("welch_anova", h, h$parameter, s, alpha, rstatix::games_howell_test, lang)
}

run_kruskal <- function(y, group, alpha, lang, ...) {
  s <- k_groups(y, group, lang)
  h <- stats::kruskal.test(y ~ g, s$d)
  e <- unname(h$statistic / (length(s$y) - 1))  # epsilon-squared
  eff <- list(name = "\u03b5\u00b2", value = e, magnitude_key = interpret_effect(e, "eta2"))
  apa <- tr("apa_kw", lang, fmt_df(h$parameter, lang), fmt_num(h$statistic, 2, lang),
            fmt_p(h$p.value, lang), fmt_num(e, 2, lang))
  k_result("kruskal", c(H = unname(h$statistic)), unname(h$parameter), h$p.value, eff, apa,
           function(d, f) rstatix::dunn_test(d, f, p.adjust.method = "holm"), s, alpha, lang)
}
