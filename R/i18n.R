.i18n <- new.env(parent = emptyenv())

i18n_table <- function() {
  if (is.null(.i18n$table)) {
    path <- system.file("i18n/messages.csv", package = "testcompass")
    .i18n$table <- utils::read.csv(path, fileEncoding = "UTF-8", stringsAsFactors = FALSE)
  }
  .i18n$table
}

#' Translate a message key
#'
#' @param key Message key from `inst/i18n/messages.csv`.
#' @param lang `"en"` (default) or `"tr"`.
#' @param ... Values passed to [sprintf()] for placeholders.
#' @return A character string.
#' @export
tr <- function(key, lang = "en", ...) {
  m <- i18n_table()
  lang <- match.arg(lang, c("en", "tr"))
  i <- match(key, m$key)
  if (is.na(i)) stop("unknown message key: ", key, call. = FALSE)
  if (...length() == 0) m[[lang]][i] else sprintf(m[[lang]][i], ...)
}

#' Format a number with language-specific decimal mark
#'
#' @param x Numeric vector.
#' @param digits Decimal places.
#' @param lang `"en"` (point) or `"tr"` (comma).
#' @return A character vector.
#' @export
fmt_num <- function(x, digits = 2, lang = "en") {
  out <- formatC(x, digits = digits, format = "f")
  if (lang == "tr") sub(".", ",", out, fixed = TRUE) else out
}

#' Format a p-value APA style
#'
#' @param p P-value.
#' @param lang `"en"` or `"tr"`.
#' @return `"= .031"` or `"< .001"` (Turkish: decimal comma, leading zero).
#' @export
fmt_p <- function(p, lang = "en") {
  if (is.na(p)) return("NA")
  if (p < 0.001) return(if (lang == "tr") "< 0,001" else "< .001")
  s <- fmt_num(p, 3, lang)
  paste("=", if (lang == "tr") s else sub("^0", "", s))
}

#' Interpret an effect size magnitude
#'
#' @param value Effect size.
#' @param type One of `"d"`, `"r"`, `"eta2"`, `"w"`, `"f2"`.
#' @return A message key: `effect_negligible`, `effect_small`, `effect_medium`
#'   or `effect_large`.
#' @export
interpret_effect <- function(value, type = c("d", "r", "eta2", "w", "f2")) {
  type <- match.arg(type)
  cuts <- switch(type, d = c(0.2, 0.5, 0.8), r = , w = c(0.1, 0.3, 0.5),
                 eta2 = c(0.01, 0.06, 0.14), f2 = c(0.02, 0.15, 0.35))
  c("effect_negligible", "effect_small", "effect_medium", "effect_large")[
    findInterval(abs(value), cuts) + 1]
}
