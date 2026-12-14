# Local preview; stop the R process to close the server.
shiny::runApp(".", host = "127.0.0.1", port = 7426, launch.browser = FALSE)
