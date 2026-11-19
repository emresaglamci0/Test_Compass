#' Start the testcompass app
#'
#' Opens the step-by-step wizard (data, design, assumptions, result) in the browser.
#'
#' @param lang Starting language, `"en"` or `"tr"`; it can be changed in the app.
#' @return Called for its side effect; runs until the app is closed.
#' @export
run_app <- function(lang = "en") {
  lang <- match.arg(lang, c("en", "tr"))
  shiny::shinyOptions(testcompass.lang = lang)
  shiny::runApp(system.file("app", package = "testcompass"), launch.browser = TRUE)
}
