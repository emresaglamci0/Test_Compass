#' Histogram with optional normal curve
#'
#' @param x Numeric vector.
#' @param normal_curve Overlay a normal density using mean and SD of `x`.
#' @param main Title; default is a translated one.
#' @param lang `"en"` or `"tr"`.
#' @return The `histogram` object, invisibly.
#' @export
plot_histogram <- function(x, normal_curve = TRUE, main = NULL, lang = "en") {
  x <- x[!is.na(x)]
  h <- graphics::hist(x, freq = FALSE, main = if (is.null(main)) tr("hist_title", lang) else main,
                      xlab = tr("hist_xlab", lang), ylab = tr("hist_ylab", lang))
  m <- mean(x); s <- stats::sd(x)
  if (normal_curve && length(x) > 1 && s > 0)
    graphics::curve(stats::dnorm(x, m, s), add = TRUE)
  invisible(h)
}
