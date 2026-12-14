# Shared plots for preview, PNG export and Word reports. No test-selection logic.
draw_analysis_plot <- function(prep, kind = "hist", palette = "color", curve = TRUE, lang = "en") {
  fill <- if (palette == "bw") "grey85" else "#B6D9DA"
  ink <- if (palette == "bw") "black" else "#245D72"
  old <- graphics::par(no.readonly = TRUE); on.exit(graphics::par(old))
  graphics::par(bg = "white", fg = "#202020", col.axis = "#202020", col.lab = "#202020",
                mar = c(4.5, 4.5, 3, 1), las = 1)
  if (kind == "hist") {
    g <- if (is.null(prep$ngroup)) rep(tr("group_all", lang), length(prep$nx)) else prep$ngroup
    vals <- split(prep$nx, droplevels(factor(g)))
    graphics::par(mfrow = c(ceiling(length(vals) / 2), min(length(vals), 2)))
    for (nm in names(vals)) {
      x <- vals[[nm]]; x <- x[is.finite(x)]
      graphics::hist(x, freq = FALSE, col = fill, border = ink, main = nm,
                     xlab = tr("hist_xlab", lang), ylab = tr("hist_ylab", lang))
      if (curve && length(x) > 1 && stats::sd(x) > 0) {
        avg <- mean(x); sdev <- stats::sd(x)
        graphics::curve(stats::dnorm(x, avg, sdev), add = TRUE, col = ink, lwd = 2)
      }
    }
  } else {
    if (isTRUE(prep$paired)) {
      m <- prep$measures
      m <- m[rowSums(is.finite(as.matrix(m))) == ncol(m), , drop = FALSE]
      graphics::boxplot(m, col = fill, border = ink, ylab = tr("hist_xlab", lang), main = tr("modern_distribution", lang))
      if (nrow(m) <= 60) graphics::matlines(seq_len(ncol(m)), t(as.matrix(m)), col = grDevices::adjustcolor(ink, .22), lty = 1)
    } else if (!is.null(prep$group)) {
      keep <- is.finite(prep$y) & !is.na(prep$group)
      graphics::boxplot(prep$y[keep] ~ factor(prep$group[keep]), col = fill, border = ink,
        xlab = tr("col_group", lang), ylab = tr("hist_xlab", lang), main = tr("modern_distribution", lang))
    } else graphics::boxplot(prep$y[is.finite(prep$y)], col = fill, border = ink,
      ylab = tr("hist_xlab", lang), main = tr("modern_distribution", lang))
  }
}

write_analysis_png <- function(file, prep, kind = "hist", palette = "color", curve = TRUE, lang = "en") {
  k <- if (is.null(prep$ngroup)) 1 else nlevels(factor(prep$ngroup))
  height <- if (kind == "hist") max(4, 3.5 * ceiling(k / 2)) else 5
  grDevices::png(file, width = 8, height = height, units = "in", res = 300, bg = "white")
  on.exit(grDevices::dev.off())
  draw_analysis_plot(prep, kind, palette, curve, lang)
  invisible(file)
}

write_analysis_report <- function(file, result, normality = NULL, suggestion = NULL, prep, levene = NULL,
                                  equal_var = NULL, alpha = .05, alternative = "two.sided", mu = 0,
                                  source_name = "", lang = "en", palette = "color", curve = TRUE) {
  doc <- officer::read_docx()
  doc <- officer::body_set_default_section(doc, officer::prop_section(
    page_size = officer::page_size(width = 8.5, height = 11),
    page_margins = officer::page_mar(top = 1, bottom = 1, left = 1, right = 1)))
  add <- function(text, bold = FALSE, italic = FALSE, size = 12, keep = FALSE) {
    doc <<- officer::body_add_fpar(doc, officer::fpar(
      officer::ftext(text, officer::fp_text(font.family = "Times New Roman", font.size = size,
                                          bold = bold, italic = italic, color = "black")),
      fp_p = officer::fp_par(padding.bottom = 7, keep_with_next = keep)))
  }
  heading <- function(key) add(tr(key, lang), bold = TRUE, size = 14, keep = TRUE)
  table_no <- 0L
  tab <- function(data, title, note = NULL) {
    table_no <<- table_no + 1L
    add(paste(tr("modern_table", lang), table_no), bold = TRUE, keep = TRUE)
    add(title, italic = TRUE, keep = TRUE)
    ft <- flextable::flextable(data)
    ft <- flextable::theme_booktabs(ft)
    ft <- flextable::font(ft, fontname = "Times New Roman", part = "all")
    ft <- flextable::fontsize(ft, size = 11, part = "all")
    ft <- flextable::color(ft, color = "black", part = "all")
    ft <- flextable::bg(ft, bg = "white", part = "all")
    ft <- flextable::align(ft, align = "center", part = "all")
    ft <- flextable::align(ft, j = 1, align = "left", part = "all")
    ft <- flextable::autofit(ft)
    ft <- flextable::fit_to_width(ft, max_width = 6.5)
    ft <- flextable::set_table_properties(ft, layout = "fixed", opts_word = list(split = FALSE, repeat_headers = TRUE))
    doc <<- flextable::body_add_flextable(doc, ft)
    if (!is.null(note)) add(paste(tr("modern_note", lang), note), size = 11)
  }
  pval <- function(x) vapply(x, function(p) sub("^= ", "", fmt_p(p, lang)), "")
  result_section <- function() {
    heading("step_result")
    values <- c(result$test, paste(names(result$statistic), fmt_num(result$statistic, 3, lang)),
                paste(fmt_df(result$df, lang), collapse = ", "),
                pval(result$p), paste(result$effect$name, fmt_num(result$effect$value, 3, lang)),
                tr(result$effect$magnitude_key, lang))
    measures <- c(tr("lbl_test", lang), tr("lbl_statistic", lang), tr("lbl_df", lang), "p",
                  tr("lbl_effect", lang), tr("ui_magnitude", lang))
    res <- data.frame(measures, values)
    names(res) <- c(tr("modern_measure", lang), tr("modern_value", lang))
    tab(res, tr("ui_result_table", lang))
    add(result$apa)
    add(result$explanation)
  }
  normality_tabs <- function(normality) {
    n <- normality$table
    moments <- data.frame(n$group, n$n, fmt_num(n$skewness, 2, lang), fmt_num(n$kurtosis, 2, lang),
                          ifelse(n$normal, tr("ui_yes", lang), tr("ui_no", lang)))
    names(moments) <- c(tr("col_group", lang), "n", tr("col_skewness", lang), tr("col_kurtosis", lang), tr("col_normal", lang))
    tab(moments, tr("nrm_title", lang), tr("modern_normality_note", lang))
    checks <- data.frame(n$group, pval(n$sw_p), pval(n$ks_p), pval(n$lillie_p))
    names(checks) <- c(tr("col_group", lang), "Shapiro\u2013Wilk p", "Kolmogorov\u2013Smirnov p", "Lilliefors p")
    tab(checks, tr("modern_normality_tests", lang), tr("modern_na_note", lang))
    for (s in normality$notes) add(s)
  }
  add(tr("modern_report", lang), bold = TRUE, size = 18)
  add(paste(source_name, format(Sys.Date(), "%Y-%m-%d"), sep = " \u2014 "))
  heading("step_design")
  if (!is.null(result$regression)) {
    rg <- result$regression; ck <- rg$check
    add(result$test)
    add(tr("modern_independent", lang))
    add(paste(tr("modern_variables", lang), paste(prep$variable_labels, collapse = ", ")))
    add(paste(tr("lbl_dropped", lang), result$n_dropped))
    heading("step_assume")
    tables <- regression_tables(ck, result, lang)
    tab(tables$diagnostics, tr("reg_diagnostics", lang))
    normality_tabs(ck$normality)
    for (note in ck$notes) add(note)
    result_section()
    tab(tables$model, tr("reg_r2", lang))
    tab(tables$coefficients, tr("reg_coefficients", lang))
    img <- tempfile(fileext = ".png")
    on.exit(unlink(img), add = TRUE)
    write_regression_png(img, ck, palette, lang)
    add(paste(tr("modern_figure", lang), 1), bold = TRUE, keep = TRUE)
    add(tr("reg_plot_title", lang), italic = TRUE, keep = TRUE)
    doc <- officer::body_add_img(doc, img, width = 6.5, height = 4.0625)
    print(doc, target = file)
    return(invisible(file))
  }
  if (!is.null(result$association)) {
    add(result$test)
    add(tr(if (result$association$kind == "cor") "cor_independent_rows" else "modern_independent", lang))
    add(paste(tr("modern_variables", lang), paste(prep$variable_labels, collapse = ", ")))
    add(paste(tr("lbl_dropped", lang), result$n_dropped))
    heading("step_assume")
    for (note in result$association$diagnostics) add(note)
    tables <- association_tables(result, prep$variable_labels, lang)
    if (!is.null(tables$cor_diagnostics)) tab(tables$cor_diagnostics, tr("cor_diagnostics", lang))
    result_section()
    if (!is.null(tables$chi_contingency)) tab(tables$chi_contingency, tr("chi_contingency", lang))
    if (!is.null(tables$chi_posthoc)) {
      tab(tables$chi_posthoc, tr("chi_posthoc", lang))
      for (note in result$notes) add(note)
    }
    img <- tempfile(fileext = ".png")
    on.exit(unlink(img), add = TRUE)
    write_association_png(img, result, prep$variable_labels, palette, lang)
    add(paste(tr("modern_figure", lang), 1), bold = TRUE, keep = TRUE)
    add(tr(if (result$association$kind == "chisq") "chi_plot" else "cor_plot", lang),
        italic = TRUE, keep = TRUE)
    doc <- officer::body_add_img(doc, img, width = 6.5, height = 4.0625)
    print(doc, target = file)
    return(invisible(file))
  }
  add(paste(tr(paste0("design_", prep$design), lang),
    if (isTRUE(prep$paired)) tr("ui_paired_yes", lang) else tr("ui_paired_no", lang)))
  add(tr("modern_independent", lang))
  if (length(prep$variable_labels)) add(paste(tr("modern_variables", lang), paste(prep$variable_labels, collapse = ", ")))
  add(paste0("\u03b1 = ", fmt_num(alpha, 3, lang), "; ", tr(paste0("alt_", switch(alternative, two.sided = "two", less = "less", greater = "greater")), lang),
    if (prep$design == "one") paste0("; \u03bc\u2080 = ", fmt_num(mu, 2, lang)) else ""))
  add(paste(tr("lbl_dropped", lang), result$n_dropped))
  heading("step_assume")
  normality_tabs(normality)
  if (!is.null(levene)) {
    tab(data.frame(F = fmt_num(levene$F, 3, lang), df1 = levene$df1, df2 = levene$df2, p = pval(levene$p)), tr("ui_levene_title", lang))
    add(levene$note)
    add(tr("modern_variance_choice", lang, tr(if (isTRUE(equal_var)) "ui_yes" else "ui_no", lang)))
  }
  for (s in result$notes) add(s)
  heading("ui_why")
  for (s in suggestion$reasons) add(s)
  result_section()
  if (!is.null(result$posthoc)) {
    ph <- result$posthoc
    est <- if ("estimate" %in% names(ph)) "estimate" else "statistic"
    phout <- data.frame(ph$group1, ph$group2, fmt_num(ph[[est]], 3, lang), pval(ph$p.adj))
    names(phout) <- c(tr("col_group1", lang), tr("col_group2", lang),
      tr(if (est == "estimate") "col_difference" else "lbl_statistic", lang), tr("col_p_adj", lang))
    tab(phout, tr("ui_posthoc", lang))
  }
  # Each histogram panel is placed separately so large group counts remain readable.
  groups <- if (is.null(prep$ngroup)) list(seq_along(prep$nx)) else split(seq_along(prep$nx), factor(prep$ngroup))
  for (i in seq_along(groups)) {
    pp <- prep; pp$nx <- prep$nx[groups[[i]]]; pp$ngroup <- NULL
    img <- tempfile(fileext = ".png"); on.exit(unlink(img), add = TRUE)
    write_analysis_png(img, pp, "hist", palette, curve, lang)
    doc <- officer::body_add_break(doc)
    add(paste(tr("modern_figure", lang), i), bold = TRUE, keep = TRUE)
    add(paste(tr("hist_title", lang), names(groups)[i]), italic = TRUE, keep = TRUE)
    doc <- officer::body_add_img(doc, img, width = 6.5, height = 3.25)
  }
  img_result <- tempfile(fileext = ".png"); on.exit(unlink(img_result), add = TRUE)
  write_analysis_png(img_result, prep, "result", palette, lang = lang)
  doc <- officer::body_add_break(doc)
  add(paste(tr("modern_figure", lang), length(groups) + 1L), bold = TRUE, keep = TRUE)
  add(tr("modern_distribution", lang), italic = TRUE, keep = TRUE)
  doc <- officer::body_add_img(doc, img_result, width = 6.5, height = 4.0625)
  print(doc, target = file)
  invisible(file)
}
