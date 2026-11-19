#' Read a data file
#'
#' Reads xlsx/xls, csv, sav or dat files into a plain data frame. The file type
#' is chosen from the (case-insensitive) extension.
#'
#' @param path File path.
#' @param sheet Sheet for Excel files.
#' @param sep Field separator for csv/dat. `NULL` auto-detects (csv: `;` if the
#'   first line contains one, else `,`; dat: whitespace).
#' @param dec Decimal mark for csv/dat. `NULL` picks `,` when the separator is
#'   `;` (Turkish/European files), else `.`.
#' @param header Whether the first row holds column names.
#' @param lang `"en"` or `"tr"`.
#' @return A data frame. SPSS columns whose values all have value labels become
#'   factors; other labelled columns stay numeric.
#' @export
read_data <- function(path, sheet = 1, sep = NULL, dec = NULL, header = TRUE,
                      lang = "en") {
  ext <- tolower(tools::file_ext(path))
  # Turkish Excel saves CSV as Windows-1254; fall back when not valid UTF-8
  enc <- function() if (all(validUTF8(readLines(path, warn = FALSE)))) "UTF-8" else "CP1254"
  d <- switch(ext,
    xlsx = , xls = readxl::read_excel(path, sheet = sheet, col_names = header),
    csv = {
      first <- readLines(path, 1, warn = FALSE)
      if (length(first) == 0) stop(tr("err_empty_file", lang), call. = FALSE)
      if (is.null(sep)) sep <- if (grepl(";", first, fixed = TRUE, useBytes = TRUE)) ";" else ","
      if (is.null(dec)) dec <- if (sep == ";") "," else "."
      utils::read.csv(path, sep = sep, dec = dec, header = header,
                      fileEncoding = enc(), check.names = FALSE)
    },
    sav = {
      s <- haven::zap_formats(haven::read_sav(path))
      s[] <- lapply(s, function(x) {
        # factor only when every value is labelled; else a stray label (99 = "missing") would NA real data
        if (haven::is.labelled(x) && all(is.na(x) | x %in% attr(x, "labels"))) haven::as_factor(x, levels = "labels")
        else haven::zap_labels(x)
      })
      s
    },
    dat = utils::read.table(path, sep = if (is.null(sep)) "" else sep,
                            dec = if (!is.null(dec)) dec else if (identical(sep, ";")) "," else ".",
                            header = header, fileEncoding = enc()),
    stop(tr("err_file_type", lang, ext), call. = FALSE)
  )
  as.data.frame(d)
}
