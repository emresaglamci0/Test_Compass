# Complete-case wide measures (>= 3 numeric columns) plus long form (id, time, value).
rm_long <- function(measures, lang) {
  need_arg(measures, "measures", lang)
  if (ncol(measures) < 3) stop(tr("err_k_levels", lang), call. = FALSE)
  if (!all(vapply(measures, is.numeric, logical(1)))) stop(tr("err_not_numeric", lang), call. = FALSE)
  ok <- stats::complete.cases(measures) & apply(measures, 1, function(r) all(is.finite(r)))
  m <- measures[ok, , drop = FALSE]
  if (nrow(m) < 2) stop(tr("err_small_group", lang), call. = FALSE)
  long <- data.frame(id = factor(rep(seq_len(nrow(m)), times = ncol(m))),
                     time = factor(rep(names(m), each = nrow(m)), levels = names(m)),
                     value = unlist(m, use.names = FALSE))
  list(m = m, long = long, n_dropped = sum(!ok))
}

run_rm_anova <- function(measures, alpha, lang, ...) {
  s <- rm_long(measures, lang)
  a <- rstatix::anova_test(s$long, dv = value, wid = id, within = time, effect.size = "pes")
  t <- as.data.frame(rstatix::get_anova_table(a, correction = "auto"))
  df <- c(t$DFn, t$DFd); p <- t$p; f <- c(F = t$F); pes <- t$pes
  mau <- a[["Mauchly's Test for Sphericity"]]
  sph <- if (is.null(mau)) NULL else list(W = mau$W, p = mau$p)
  note <- if (is.null(sph)) NULL else
    tr(if (isTRUE(sph$p < 0.05)) "sphericity_corrected" else "sphericity_met", lang,
       fmt_num(sph$W, 2, lang), fmt_p(sph$p, lang))
  eff <- list(name = tr("eff_partial_eta2", lang), value = pes, magnitude_key = interpret_effect(pes, "eta2"))
  apa <- tr("apa_f_pes", lang, fmt_df(df[1], lang), fmt_df(df[2], lang), fmt_num(f, 2, lang),
            fmt_p(p, lang), fmt_num(pes, 2, lang))
  ph <- if (p < alpha) as.data.frame(rstatix::pairwise_t_test(
    s$long, value ~ time, paired = TRUE, p.adjust.method = "bonferroni")) else NULL
  rm_finish("rm_anova", f, df, p, eff, apa, ph, s, alpha, lang, sph, note)
}

run_friedman <- function(measures, alpha, lang, ...) {
  s <- rm_long(measures, lang)
  h <- rstatix::friedman_test(s$long, value ~ time | id)
  w <- rstatix::friedman_effsize(s$long, value ~ time | id)$effsize
  eff <- list(name = "Kendall's W", value = w, magnitude_key = interpret_effect(w, "w"))
  apa <- tr("apa_friedman", lang, fmt_df(h$df, lang), fmt_num(h$statistic, 2, lang),
            fmt_p(h$p, lang), fmt_num(w, 2, lang))
  ph <- if (h$p < alpha) as.data.frame(suppressWarnings(rstatix::pairwise_wilcox_test(
    s$long, value ~ time, paired = TRUE, p.adjust.method = "bonferroni"))) else NULL
  rm_finish("friedman", c(chi2 = h$statistic), h$df, h$p, eff, apa, ph, s, alpha, lang)
}

rm_finish <- function(id, stat, df, p, eff, apa, ph, s, alpha, lang, sphericity = NULL, note = NULL) {
  r <- new_tc_result(id, stat, df, p, eff, apa, alpha, s$n_dropped, posthoc = ph, lang = lang)
  if (!is.null(ph)) r$explanation <- paste(r$explanation, tr("expl_posthoc", lang))
  r$sphericity <- sphericity
  r$notes <- note
  r
}
