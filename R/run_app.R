#' Start the testcompass app
#'
#' Opens the wizard in an Edge application window on Windows, or a browser elsewhere.
#'
#' @param lang Starting language, `"en"` or `"tr"`; it can be changed in the app.
#' @param desktop Use a separate Edge application window on Windows.
#' @return Called for its side effect; runs until the app is closed.
#' @export
run_app <- function(lang = "en", desktop = .Platform$OS.type == "windows") {
  lang <- match.arg(lang, c("en", "tr"))
  shiny::shinyOptions(testcompass.lang = lang)
  launch <- TRUE
  if (desktop && .Platform$OS.type == "windows") {
    candidates <- file.path(c(Sys.getenv("ProgramFiles(x86)"), Sys.getenv("ProgramFiles")),
                            "Microsoft/Edge/Application/msedge.exe")
    edge <- candidates[file.exists(candidates)]
    if (length(edge)) launch <- function(url) system2(edge[1], paste0("--app=", shQuote(url)), wait = FALSE)
  }
  shiny::runApp(system.file("app", package = "testcompass"), launch.browser = launch)
}

# Stops the app once no session has been open for `grace` seconds (reload and
# browser hand-off reopen a session within the grace period).
idle_stopper <- function(grace = 10,
                         stop = function() if (shiny::isRunning()) shiny::stopApp(),
                         schedule = later::later) {
  n <- 0
  list(
    open = function() n <<- n + 1,
    close = function() {
      n <<- n - 1
      if (n <= 0) schedule(function() if (n <= 0) stop(), grace)
    }
  )
}
